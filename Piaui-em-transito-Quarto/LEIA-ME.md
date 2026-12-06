# Piauí em trânsito

## Abrir o blog

Extraia todo o ZIP. Abra previa/index.html no navegador para consultar a cópia de leitura da edição de 2022. O mapa, as abas e o artigo funcionam com os arquivos da pasta. Os links para as fontes e para o projeto original exigem internet.

## Editar e renderizar no RStudio

Instale R (4.1 ou superior), RStudio e Quarto CLI. Abra Piaui-em-transito.Rproj. No console do R, instale uma vez:

```r
install.packages(c("knitr", "rmarkdown", "jsonlite"))
```

No Terminal do RStudio, execute `quarto preview` para ver as mudanças enquanto edita. Use `quarto render` para gerar o site completo em dist/. Para hospedar o blog como site estático, publique o conteúdo de dist/, mantendo a estrutura das pastas.

## Organização do tutorial

_quarto.yml define o menu e a saída. index.qmd contém a capa, as abas e a listagem automática. sobre.qmd reúne as referências. Cada artigo fica em posts/ e pode combinar Markdown e blocos de R. Para acrescentar um artigo, crie posts/nome-do-artigo/index.qmd com um cabeçalho como o abaixo e escreva o texto após o segundo delimitador.

```yaml
---
title: "Título do artigo"
description: "Resumo em uma frase."
date: 2026-12-05
categories: [Econometria]
---
```

## Recalcular a análise

A renderização padrão lê os resultados incluídos na edição original. Para reestimar o logit e extrair a série histórica das bases externas, execute na raiz, no console R:

```r
install.packages(c("readr", "readxl", "dplyr", "jsonlite", "stringi", "MASS",
                   "numDeriv", "ggplot2", "scales", "pdftools"))
source("assets/analise.R", encoding = "UTF-8")
source("assets/atlas-obitos.R", encoding = "UTF-8")
```

Esses scripts exigem acesso às fontes e reutilizam os arquivos de cache/. Renderize novamente após executá-los. A tabela do artigo e as visualizações municipais leem resultados.json. Ao mudar a amostra ou o período, revise também os números citados no texto e nas abas. A pasta previa/ é uma cópia estática para leitura imediata. As alterações do projeto aparecem em dist/.

Site de origem: https://piaui-em-transito-economia-2022.castrosousaalexandra.chatgpt.site/

Modelo de blog: https://github.com/Economianoquarto/R-para-economia/tree/main/08_quarto/03_blog
