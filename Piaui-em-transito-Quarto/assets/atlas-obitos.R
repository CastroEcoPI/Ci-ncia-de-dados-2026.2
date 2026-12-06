# Execute este arquivo a partir da raiz do projeto.
# Em Windows e macOS, instale uma vez: install.packages("pdftools")
dir.create("cache", showWarnings = FALSE)
dir.create("assets", showWarnings = FALSE)
url_atlas <- paste0("https://repositorio.ipea.gov.br/server/api/core/bitstreams/",
                    "12f49ebe-cb2f-4f86-bf95-c563bc29f920/content")
arquivo <- "cache/atlas_violencia_2025.pdf"
if (!file.exists(arquivo)) {
  temporario <- tempfile(tmpdir = "cache")
  download.file(url_atlas, temporario, mode = "wb")
  stopifnot(rawToChar(readBin(temporario, "raw", 4)) == "%PDF")
  stopifnot(file.rename(temporario, arquivo))
}

# A tabela 13.3 ocupa a página 167 do PDF oficial.
if (nzchar(Sys.which("pdftotext"))) {
  linhas <- system2("pdftotext", c("-layout", "-f", "167", "-l", "167", arquivo, "-"),
                    stdout = TRUE)
} else {
  pagina <- pdftools::pdf_text(arquivo)[167]
  linhas <- strsplit(pagina, "\n", fixed = TRUE)[[1]]
}
stopifnot(any(grepl("TABELA 13.3", linhas, fixed = TRUE)))
anos <- 2013:2023
linha_pi <- grep("^\\s*Piauí\\s+", linhas, value = TRUE)
stopifnot(length(linha_pi) == 1)
campos <- strsplit(trimws(linha_pi), "[[:space:]]+")[[1]]
# A primeira coluna é a UF. As onze seguintes são contagens anuais.
serie <- data.frame(ano = anos, obitos = as.integer(campos[2:12]))
stopifnot(!anyNA(serie), all(serie$obitos >= 0))
print(serie)
write.csv(serie, "assets/obitos-piaui.csv", row.names = FALSE)
svg("assets/obitos-piaui.svg", width = 8, height = 3.4, pointsize = 11)
par(mar = c(3.8, 4.3, 0.8, 0.8))
plot(serie$ano, serie$obitos, type = "o", pch = 16, lwd = 2,
     col = "#124f88", xlab = "Ano", ylab = "Óbitos", xaxt = "n", ylim = c(0, 800))
axis(1, at = anos, labels = anos)
points(2022, serie$obitos[serie$ano == 2022], pch = 19, col = "#d9482f", cex = 1.6)
invisible(dev.off())
