# Dengue em Goiás: chuva, calor e saneamento

Projeto Final da 3ª VA de Data Science, do curso de Engenharia de Software da UniEVANGÉLICA. Grupo 1, Turma B.

**🎥 Vídeo do pitch:** https://youtu.be/-DS7V-lJ9Cc

**Pergunta-guia:** chuva, calor e saneamento ajudam a explicar onde e quando a dengue explode em Goiás?

**Big Idea:** a dengue nos maiores municípios de Goiás tem hora marcada: o pico chega em março e abril, de 9 a 12 semanas depois das chuvas de dezembro a fevereiro, em cidades com bom ou mau saneamento. Por isso a prevenção precisa começar em dezembro, junto com a chuva, e em todos os municípios ao mesmo tempo.

O projeto retoma o trabalho de limpeza de dados ([`notebooks/00_limpeza_anapolis.ipynb`](notebooks/00_limpeza_anapolis.ipynb)), que analisou os casos de dengue em Anápolis com dados do InfoDengue. Agora o estudo cobre os 15 municípios goianos com 100 mil habitantes ou mais (59% da população do estado), de 2020 a 2025, e junta os casos semanais de dengue com a chuva e a temperatura de cada semana e com o saneamento de cada município, segundo o Censo 2022.

## Integrantes

| Nome | Matrícula |
|---|---|
| Ana Clara Rodrigues Pires | 2311991 |
| Jéssica Beatriz de Sousa Cordeiro | 2310777 |
| Leilane Rafaela Silva Portes | 2310478 |
| Nicolle Xavier Nunes | 2312319 |
| Samuel Custódio de Carvalho Rodrigues | 2312079 |

## Entregas

| Entrega | Arquivo |
|---|---|
| Vídeo do pitch (5 a 7 minutos) | link no topo desta página e em [`docs/pitch_video.md`](docs/pitch_video.md) |
| Slides do pitch | [`docs/pitch_slides.pdf`](docs/pitch_slides.pdf) |
| Resumo executivo (uma página) | [`docs/resumo_executivo.pdf`](docs/resumo_executivo.pdf) |
| Dicionário de dados e diagrama do pipeline | [`docs/dicionario_dados.md`](docs/dicionario_dados.md) e [`docs/diagrama_pipeline.png`](docs/diagrama_pipeline.png) |
| Integração e ETL em Python | [`notebooks/01_extracao_integracao.ipynb`](notebooks/01_extracao_integracao.ipynb) |
| Banco SQLite, consultas e VIEW final | [`notebooks/02_etl_sql.ipynb`](notebooks/02_etl_sql.ipynb), [`sql/consultas.sql`](sql/consultas.sql) e [`dados/projeto.db`](dados/projeto.db) |
| EDA, gráficos, antes e depois e painel final | [`notebooks/03_eda_visualizacao.ipynb`](notebooks/03_eda_visualizacao.ipynb) e [`figuras/`](figuras/) |

## Principais resultados

| Hipótese | Resultado | Status |
|---|---|---|
| H1 · O pico da dengue vem entre março e maio, depois da chuva | 73% dos picos anuais caíram entre março e maio; a chuva se concentra de dezembro a fevereiro | confirmada |
| H2 · A dengue acompanha a chuva de semanas antes | correlação de 0,49 com 9 a 12 semanas de defasagem, contra 0,18 na mesma semana | confirmada |
| H3 · Chuva acima do normal traz mais dengue | correlação de 0,01 depois de tirar o efeito da estação | refutada |
| H4 · Calor acima do normal traz mais dengue | correlação de 0,20 com 8 semanas de defasagem | confirmada, mas fraca |
| H5 · Pior saneamento, mais dengue | correlação de −0,23 entre esgoto precário e incidência | refutada |

![Painel final](figuras/painel_final.png)

## Fontes de dados

Todos os dados são reais e públicos.

| Fonte | Publicador | Link | Formato | Data da coleta | Uso no projeto |
|---|---|---|---|---|---|
| InfoDengue, endpoint `alertcity` (**fonte principal**) | Fiocruz e FGV | [documentação](https://info.dengue.mat.br/services/api/doc) · [API](https://info.dengue.mat.br/api/alertcity) | API → CSV | 03/12/2026 | Casos semanais de dengue, Rt, nível de alerta, temperatura e umidade, de 2020 a 2025 |
| SIDRA, Censo 2022, tabela 4714 | IBGE | [tabela 4714](https://sidra.ibge.gov.br/tabela/4714) · [API](https://apisidra.ibge.gov.br) | API → JSON | 03/12/2026 | População residente por município e recorte do estudo |
| SIDRA, Censo 2022, tabela 9397 | IBGE | [tabela 9397](https://sidra.ibge.gov.br/tabela/9397) | API → JSON | 03/12/2026 | Moradores por tipo de esgotamento sanitário |
| SIDRA, Censo 2022, tabela 6909 | IBGE | [tabela 6909](https://sidra.ibge.gov.br/tabela/6909) | API → JSON | 03/12/2026 | Moradores por forma de abastecimento de água |
| Open-Meteo Historical Weather API | Open-Meteo (reanálise ERA5, Copernicus) | [documentação](https://open-meteo.com/en/docs/historical-weather-api) | API → JSON | 03/12/2026 | Chuva e temperatura diárias, agregadas por semana epidemiológica |
| API de Localidades e API de Malhas | IBGE | [Localidades](https://servicodados.ibge.gov.br/api/docs/localidades) · [Malhas](https://servicodados.ibge.gov.br/api/docs/malhas?versao=3) | API → JSON | 03/12/2026 | Municípios e regiões de Goiás e o centroide de cada município, usado nas coordenadas do Open-Meteo |

A URL exata e a data de cada arquivo baixado ficam em [`dados/brutos/registro_coleta.csv`](dados/brutos/registro_coleta.csv).

**Chave de junção:** código IBGE do município (`geocode`) + semana epidemiológica (`SE`). O clima diário é agregado por semana (de domingo a sábado) antes da junção.

## Pipeline

![Diagrama do pipeline](docs/diagrama_pipeline.png)

## Estrutura

```
projeto-grupo01/
├── README.md
├── requirements.txt
├── dados/
│   ├── brutos/          # respostas das APIs, como vieram, e registro_coleta.csv
│   ├── tratados/        # tabelas limpas e integradas (CSV)
│   └── projeto.db       # banco SQLite
├── notebooks/
│   ├── 00_limpeza_anapolis.ipynb      # trabalho anterior (ponto de partida)
│   ├── 01_extracao_integracao.ipynb
│   ├── 02_etl_sql.ipynb
│   └── 03_eda_visualizacao.ipynb
├── sql/
│   └── consultas.sql
├── figuras/             # gráficos em PNG (figuras/slides/ tem as versões usadas nos slides)
└── docs/
    ├── dicionario_dados.md
    ├── diagrama_pipeline.png
    ├── pitch_slides.pdf
    ├── pitch_video.md
    └── resumo_executivo.pdf
```

## Como rodar

Os notebooks rodam na ordem **01 → 02 → 03**. As respostas das APIs já estão salvas em `dados/brutos/`, então tudo roda sem acessar a internet. Para refazer a coleta, use `ATUALIZAR_DADOS = True` na célula de configuração do notebook 01 (a primeira coleta do Open-Meteo leva cerca de 5 minutos por causa do limite de uso gratuito da API).

**No Google Colab:**

1. Baixe o repositório (**Code → Download ZIP**), extraia e suba a pasta para o seu Google Drive com o nome `projeto-grupo01`, direto em **Meu Drive**.
2. No Drive, abra cada notebook da pasta `notebooks` com o Colab, na ordem 01, 02 e 03, e use **Ambiente de execução → Executar tudo**. Cada notebook monta o Drive e grava os resultados dentro da pasta do projeto.

**Localmente (Jupyter):**

```bash
pip install -r requirements.txt
cd notebooks
jupyter notebook   # abra 01, 02 e 03, nessa ordem, e use Kernel → Restart & Run All em cada um
```

| Notebook | Lê | Gera |
|---|---|---|
| 01 | `dados/brutos/` (ou as APIs) | `dados/tratados/*.csv` |
| 02 | `dados/tratados/*.csv` | `dados/projeto.db` e `sql/consultas.sql` |
| 03 | `dados/projeto.db` (VIEW `vw_eda_semanal`) | `figuras/*.png` |

## Andamento

| Etapa | Entregável | Situação |
|---|---|---|
| Trabalho de limpeza (Anápolis) | `notebooks/00_limpeza_anapolis.ipynb` | entregue em 16/10/2026 |
| CP1: fontes e primeiro merge validado | `notebooks/01_extracao_integracao.ipynb` | entregue |
| CP2: banco SQLite e consultas | `notebooks/02_etl_sql.ipynb`, `sql/consultas.sql`, `dados/projeto.db` | entregue |
| CP3: perguntas, hipóteses e painel | `notebooks/03_eda_visualizacao.ipynb`, `figuras/` | entregue |
| Entrega final | notebooks concluídos, documentação, resumo executivo, slides e vídeo do pitch | entregue |
