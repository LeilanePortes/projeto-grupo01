# Dengue em Goiás: chuva, calor e saneamento

Projeto Final da 3ª VA de Data Science, do curso de Engenharia de Software da UniEVANGÉLICA. Grupo 1, Turma B.

**Pergunta-guia:** chuva, calor e saneamento ajudam a explicar onde e quando a dengue explode em Goiás?

O projeto retoma o trabalho de limpeza de dados ([`notebooks/00_limpeza_anapolis.ipynb`](notebooks/00_limpeza_anapolis.ipynb)), que analisou os casos de dengue em Anápolis com dados do InfoDengue. Agora o estudo cobre os municípios goianos com 100 mil habitantes ou mais e junta os casos semanais de dengue com a chuva e a temperatura de cada semana e com o saneamento de cada município, segundo o Censo 2022.

## Integrantes

| Nome | Matrícula |
|---|---|
| Ana clara Rodrigues Pires | 2311991 |
| Jéssica Beatriz de Sousa Cordeiro | 2310777 |
| Leilane Rafaela Silva Portes | 2310478 |
| Nicolle Xavier Nunes | 2312319 |
| Samuel Custódio de Carvalho Rodrigues | 2312079 |

## Fontes de dados

| Fonte | Publicador | Link | Formato | Data da coleta | Uso no projeto |
|---|---|---|---|---|---|
| InfoDengue, endpoint `alertcity` (**fonte principal**) | Fiocruz e FGV | [documentação](https://info.dengue.mat.br/services/api/doc) · [API](https://info.dengue.mat.br/api/alertcity) | API → CSV | 03/12/2026 | Casos semanais de dengue, Rt, nível de alerta, temperatura e umidade, de 2020 a 2025 |
| SIDRA, Censo 2022, tabela 4714 | IBGE | [tabela 4714](https://sidra.ibge.gov.br/tabela/4714) · [API](https://apisidra.ibge.gov.br) | API → JSON | 03/12/2026 | População residente por município e recorte do estudo |
| SIDRA, Censo 2022, tabela 9397 | IBGE | [tabela 9397](https://sidra.ibge.gov.br/tabela/9397) | API → JSON | 03/12/2026 | Moradores por tipo de esgotamento sanitário |
| SIDRA, Censo 2022, tabela 6909 | IBGE | [tabela 6909](https://sidra.ibge.gov.br/tabela/6909) | API → JSON | 03/12/2026 | Moradores por forma de abastecimento de água |
| Open-Meteo Historical Weather API | Open-Meteo (reanálise ERA5, Copernicus) | [documentação](https://open-meteo.com/en/docs/historical-weather-api) | API → JSON | 03/12/2026 | Chuva e temperatura diárias, agregadas por semana epidemiológica |
| API de Localidades e API de Malhas | IBGE | [Localidades](https://servicodados.ibge.gov.br/api/docs/localidades) · [Malhas](https://servicodados.ibge.gov.br/api/docs/malhas?versao=3) | API → JSON | 03/12/2026 | Municípios e regiões de Goiás e o centroide de cada município, usado nas coordenadas do Open-Meteo |

A URL exata e a data de cada arquivo baixado ficam em [`dados/brutos/registro_coleta.csv`](dados/brutos/registro_coleta.csv). A seção 5.4 do notebook 01 resume essas datas por fonte.

**Chave de junção:** código IBGE do município (`geocode`) + semana epidemiológica (`SE`). O clima diário é agregado por semana (de domingo a sábado) antes da junção.

## Estrutura

```
projeto-grupo01/
├── README.md
├── requirements.txt
├── dados/
│   ├── brutos/          # respostas das APIs, como vieram, e registro_coleta.csv
│   ├── tratados/        # tabelas limpas e integradas
│   └── projeto.db       # banco SQLite (CP2)
├── notebooks/
│   ├── 00_limpeza_anapolis.ipynb      # trabalho anterior (ponto de partida)
│   ├── 01_extracao_integracao.ipynb
│   ├── 02_etl_sql.ipynb
│   └── 03_eda_visualizacao.ipynb
├── sql/
│   └── consultas.sql
├── figuras/
└── docs/
    ├── dicionario_dados.md
    ├── pitch_slides.pdf
    └── resumo_executivo.pdf
```

## Como rodar

**No Google Colab (como o grupo trabalha):**

1. Clone o repositório no seu Google Drive com o notebook auxiliar `colab_github.ipynb`. O repositório fica em `Meu Drive/projeto-grupo01`.
2. No Drive, abra `projeto-grupo01/notebooks/01_extracao_integracao.ipynb` com o Colab e execute tudo (Ambiente de execução → Executar tudo). O notebook monta o Drive e grava os arquivos dentro do repositório.
   Depois, faça o mesmo com `02_etl_sql.ipynb`, que lê `dados/tratados/`, cria o banco `dados/projeto.db` e gera `sql/consultas.sql`.
3. Volte ao notebook auxiliar para enviar as mudanças ao GitHub (commit e push).

**Localmente (Jupyter):**

```bash
pip install -r requirements.txt
cd notebooks
jupyter notebook 01_extracao_integracao.ipynb   # Kernel → Restart & Run All
jupyter notebook 02_etl_sql.ipynb               # depois do 01: cria dados/projeto.db e sql/consultas.sql
```

As respostas das APIs ficam salvas em `dados/brutos/`, então o notebook roda do início ao fim sem acessar a internet. Para refazer a coleta, use `ATUALIZAR_DADOS = True` na célula de configuração. A primeira coleta do Open-Meteo leva cerca de 5 minutos por causa do limite de uso gratuito da API.

## Andamento

| Etapa | Entregável | Situação |
|---|---|---|
| Trabalho de limpeza (Anápolis) | `notebooks/00_limpeza_anapolis.ipynb` | entregue em 16/10/2026 |
| CP1: fontes e primeiro merge validado | `notebooks/01_extracao_integracao.ipynb` | entregue |
| CP2: banco SQLite e consultas | `notebooks/02_etl_sql.ipynb`, `sql/consultas.sql`, `dados/projeto.db` | entregue |
| CP3: perguntas, hipóteses e painel | `notebooks/02_etl_sql.ipynb` (9 consultas, VIEW final e conferência com Pandas), `notebooks/03_eda_visualizacao.ipynb` (versão parcial), `figuras/` | entregue |
| Entrega final | resumo executivo, slides e vídeo do pitch | a fazer |

**Vídeo do pitch:** _link a incluir na entrega final_
