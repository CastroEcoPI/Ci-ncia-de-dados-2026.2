# Execute na raiz do projeto, no Positron ou RStudio.
# install.packages(c("readr", "readxl", "dplyr", "jsonlite", "stringi", "MASS", "numDeriv", "ggplot2"))
library(dplyr)
library(ggplot2)
dir.create("cache", showWarnings = FALSE)
baixar <- function(url, arquivo) {
  destino <- file.path("cache", arquivo)
  if (!file.exists(destino)) {
    temporario <- tempfile(tmpdir = "cache")
    download.file(url, temporario, mode = "wb")
    stopifnot(file.rename(temporario, destino))
  }
  destino
}
# 1. Baixar os registros por pessoa e a frota de dezembro.
prf_url <- "https://drive.usercontent.google.com/download?id=1sd8YIqIHapYaxQeaa-6yeWMdVLTl6hgD&export=download&confirm=t"
sen_url <- paste0("https://www.gov.br/transportes/pt-br/assuntos/transito/",
  "arquivos-senatran/estatisticas/renavam/2022/dezembro/",
  "frota_munic_modelo_dezembro_2022.xls/@@download/file")
zip_prf <- baixar(prf_url, "prf.zip")
csv_prf <- unzip(zip_prf, files = "acidentes2022.csv", exdir = "cache")
prf <- readr::read_delim(csv_prf, delim = ";", locale = readr::locale(encoding = "Latin1"),
  col_types = readr::cols(.default = readr::col_character()))
frota <- readxl::read_excel(baixar(sen_url, "frota.xls"), skip = 2)

# 2. Consultar a população e o rendimento médio no SIDRA.
sidra <- function(consulta, arquivo) {
  bruto <- jsonlite::fromJSON(baixar(paste0("https://apisidra.ibge.gov.br/values/", consulta), arquivo))
  bruto[-1, ] |> transmute(id = D1C, valor = as.numeric(V))
}
pop <- sidra("t/4714/n6/in%20n3%2022/v/93/p/2022", "pop.json") |> rename(populacao = valor)
renda <- sidra("t/10295/n6/in%20n3%2022/v/13431/p/2022/c2/6794/c86/95251/c58/95253",
  "renda.json") |> rename(renda_pc = valor)
chave <- function(x) gsub("[^A-Z0-9]", "", toupper(stringi::stri_trans_general(x, "Latin-ASCII")))
grade <- readr::read_csv("assets/grade.csv", col_types = "ccdd")
municipios <- grade |> mutate(nome = chave(municipio)) |>
  left_join(pop, by = "id") |> left_join(renda, by = "id") |>
  left_join(frota |> filter(UF == "PI") |>
    transmute(nome = chave(MUNICIPIO), motos = as.numeric(MOTOCICLETA)), by = "nome") |>
  mutate(motos_mil = 1000 * motos / populacao)
stopifnot(nrow(municipios) == 224, !anyDuplicated(municipios$id))

# 3. Selecionar um registro por condutor e definir a escala de gravidade.
niveis <- c("Ileso", "Lesões Leves", "Lesões Graves", "Óbito")
selecionados <- prf |> filter(uf == "PI", tipo_envolvido == "Condutor", tipo_veiculo == "Motocicleta") |>
  distinct(id, pesid, .keep_all = TRUE)
dados <- selecionados |> transmute(nome = chave(municipio), idade = as.numeric(idade),
  gravidade = ordered(estado_fisico, levels = niveis)) |>
  left_join(municipios, by = "nome") |>
  filter(between(idade, 1, 110), !is.na(gravidade), !is.na(motos_mil), !is.na(renda_pc)) |>
  mutate(decadas = idade / 10, renda_100 = renda_pc / 100, frota_10 = motos_mil / 10)
print(c(selecionados = nrow(selecionados), analisados = nrow(dados)))
modelo <- MASS::polr(gravidade ~ decadas + renda_100 + frota_10, data = dados, Hess = TRUE)

# 4. Tabela de razões de chances, com IC de 95% agrupado por município.
X <- as.matrix(dados[c("decadas", "renda_100", "frota_10")])
y <- as.integer(dados$gravidade)
theta <- c(coef(modelo), modelo$zeta)
log_individual <- function(t) {
  eta <- drop(X %*% t[1:3])
  F <- cbind(0, sapply(t[4:6], function(limite) plogis(limite - eta)), 1)
  log(pmax(F[cbind(seq_along(y), y+1)] - F[cbind(seq_along(y), y)], 1e-15))
}
scores <- rowsum(numDeriv::jacobian(log_individual, theta), dados$id)
H_inv <- solve(numDeriv::hessian(function(t) -sum(log_individual(t)), theta))
N <- length(y); G <- nrow(scores)
V <- H_inv %*% crossprod(scores) %*% H_inv * G/(G-1) * (N-1)/(N-length(theta))
b <- coef(modelo); ep <- sqrt(diag(V))[1:3]
tabela <- data.frame(variavel = names(b), RC = exp(b),
  inferior = exp(b - 1.96*ep), superior = exp(b + 1.96*ep))
print(tabela)

# 5. Probabilidades por idade e por município para o mesmo perfil etário.
resumo <- dados |> group_by(id) |> summarise(n = n(), k = sum(as.integer(gravidade) >= 3))
prever <- function(idade_ref, renda, frota) {
  novos <- data.frame(decadas = idade_ref / 10, renda_100 = renda / 100, frota_10 = frota / 10)
  p <- predict(modelo, newdata = novos, type = "probs")
  rowSums(p[, c("Lesões Graves", "Óbito"), drop = FALSE])
}
curva <- data.frame(idade = seq(min(dados$idade), max(dados$idade)))
curva$p <- prever(curva$idade, median(dados$renda_pc), median(dados$motos_mil))
print(ggplot(curva, aes(idade, p)) + geom_line(linewidth = 1, colour = "#006c64") +
  scale_y_continuous(labels = scales::label_percent()) +
  labs(x = "Idade do condutor (anos)", y = "Probabilidade de lesão grave ou óbito") + theme_minimal())
mapa <- municipios |> left_join(resumo, by = "id") |> mutate(n = coalesce(n, 0L), k = coalesce(k, 0L))
mapa$p_35 <- NA_real_
i <- mapa$n > 0
mapa$p_35[i] <- prever(35, mapa$renda_pc[i], mapa$motos_mil[i])
# A interface usa o mesmo logit para atualizar as cores conforme a idade selecionada.
exportar <- list(cities = mapa |> transmute(id, name = municipio, x, y, n, k, income = renda_pc, motos = motos_mil),
  b = unname(b), cut = unname(modelo$zeta), se = unname(ep), total = nrow(selecionados),
  n = N, mun = G, ages = range(dados$idade), median = median(dados$idade),
  freq = as.integer(table(dados$gravidade)))
jsonlite::write_json(exportar, "assets/resultados.json", auto_unbox = TRUE, na = "null", digits = 12)
