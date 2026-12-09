# Dicionário de dados

Projeto Final de Data Science · Grupo 1 · Dengue em Goiás

## Diagrama do fluxo do pipeline

![Pipeline do projeto](diagrama_pipeline.png)

1. **Extração:** as quatro fontes são lidas por API e salvas como vieram em `dados/brutos/`. O arquivo `dados/brutos/registro_coleta.csv` guarda a URL e a data de cada arquivo.
2. **Transformação e integração** (`notebooks/01_extracao_integracao.ipynb`): limpeza de cada fonte, harmonização da chave (código IBGE do município + semana epidemiológica) e junções validadas. As tabelas tratadas saem em `dados/tratados/`.
3. **Carga e SQL** (`notebooks/02_etl_sql.ipynb`): as tabelas tratadas vão para o banco `dados/projeto.db`, com chaves e regras de validação, 9 consultas e a VIEW final `vw_eda_semanal`.
4. **Análise e visualização** (`notebooks/03_eda_visualizacao.ipynb`): a EDA lê a VIEW final e gera os gráficos em `figuras/`.
5. **Comunicação:** resumo executivo, slides e vídeo do pitch.

## Tabela final: VIEW `vw_eda_semanal`

É a tabela que alimenta a EDA e os gráficos. Cada linha é **um município em uma semana epidemiológica**: 15 municípios × 314 semanas = **4.710 linhas**, de 2020 a 2025. A chave é `geocode` + `se`.

| Coluna | Tipo | Origem | Descrição |
|---|---|---|---|
| `geocode` | inteiro | IBGE (código do município); acrescentado ao InfoDengue na leitura | Código IBGE do município, com 7 dígitos. Chave de todas as junções |
| `municipio` | texto | IBGE Localidades | Nome do município |
| `regiao_intermediaria` | texto | IBGE Localidades | Região geográfica intermediária do IBGE (Goiânia, Itumbiara, Luziânia - Águas Lindas de Goiás ou Rio Verde) |
| `se` | inteiro | InfoDengue | Semana epidemiológica no formato AAAASS (ex.: 202415). Chave junto com `geocode` |
| `ano` | inteiro | calculado de `se` | Ano epidemiológico (4 primeiros dígitos de `se`) |
| `semana` | inteiro | calculado de `se` | Número da semana no ano epidemiológico, de 1 a 53 |
| `data_ini_se` | texto (AAAA-MM-DD) | InfoDengue | Domingo em que a semana epidemiológica começa |
| `mes` | inteiro | calculado na VIEW | Mês da quarta-feira da semana (`strftime` sobre `data_ini_se` + 3 dias), de 1 a 12 |
| `casos` | inteiro | InfoDengue | Casos de dengue notificados na semana |
| `incidencia_100k` | real | calculado na VIEW | Casos na semana por 100 mil habitantes: `casos` × 100.000 ÷ `populacao_2022` |
| `nivel` | inteiro | InfoDengue | Nível de alerta do InfoDengue: 1 verde, 2 amarelo, 3 laranja, 4 vermelho |
| `rt` | real | InfoDengue | Número reprodutivo estimado: acima de 1 indica transmissão em crescimento |
| `chuva_mm` | real | Open-Meteo, somado por semana | Chuva total da semana, em milímetros |
| `dias_chuvosos` | inteiro | Open-Meteo, contado por semana | Dias da semana com 1 mm de chuva ou mais |
| `temp_media_c` | real | Open-Meteo, média por semana | Temperatura média da semana em °C (média diária = máxima e mínima divididas por 2) |
| `temp_max_c` | real | Open-Meteo | Maior temperatura máxima diária da semana, em °C |
| `temp_min_c` | real | Open-Meteo | Menor temperatura mínima diária da semana, em °C |
| `populacao_2022` | inteiro | IBGE SIDRA, tabela 4714 | População residente no Censo 2022 |
| `pct_esgoto_precario` | real | calculado da tabela SIDRA 9397 | % de moradores com fossa rudimentar, vala, rio ou lago, outra forma ou sem banheiro |
| `pct_esgoto_adequado` | real | calculado da tabela SIDRA 9397 | % de moradores com rede geral, rede pluvial ou fossa séptica |
| `pct_agua_rede` | real | calculado da tabela SIDRA 6909 | % de moradores abastecidos pela rede geral de água |
| `faixa_saneamento` | texto | calculado na VIEW (`CASE WHEN`) | `bom` (esgoto precário abaixo de 15%), `intermediário` (15% a 30%) ou `ruim` (30% ou mais) |
| `chuva_4sem_mm` | real | calculado na VIEW (janela) | Chuva somada nas últimas 4 semanas do município, incluindo a atual |
| `temp_4sem_c` | real | calculado na VIEW (janela) | Temperatura média das últimas 4 semanas do município |
| `semanas_na_janela` | inteiro | calculado na VIEW (janela) | Quantas semanas entraram na janela: é menor que 4 só nas 3 primeiras semanas de cada município |

## Tabelas do banco `dados/projeto.db`

### `dengue_semanal` (fato, 4.710 linhas, chave `geocode` + `se`)

Casos de dengue do InfoDengue, já com a limpeza do trabalho anterior: 4 colunas 100% vazias removidas, datas convertidas e clima interpolado por município.

| Coluna | Tipo | Descrição |
|---|---|---|
| `geocode`, `se`, `ano`, `semana`, `data_ini_se` | inteiro / texto | Município e semana epidemiológica (ver tabela final) |
| `casos` | inteiro | Casos notificados na semana |
| `casos_est`, `casos_est_min`, `casos_est_max` | real / inteiro | Casos estimados pelo modelo do InfoDengue e seu intervalo |
| `p_inc100k` | real | Incidência estimada pelo InfoDengue, por 100 mil habitantes |
| `rt`, `p_rt1` | real | Número reprodutivo e probabilidade de ele estar acima de 1 |
| `nivel`, `nivel_inc` | inteiro | Nível de alerta (1 a 4) e nível de incidência |
| `receptivo`, `transmissao` | inteiro | Indicadores do InfoDengue de clima favorável ao mosquito e de transmissão sustentada |
| `pop_infodengue` | inteiro | População usada pelo InfoDengue (estimativa anual) |
| `casprov` | inteiro | Casos prováveis, sem definição na documentação da API (não usado nas análises) |
| `notif_accum_year` | inteiro | Notificações acumuladas no ano |
| `tempmin`, `tempmed`, `tempmax`, `umidmin`, `umidmed`, `umidmax` | real | Temperatura (°C) e umidade (%) da estação meteorológica usada pelo InfoDengue |
| `clima_imputado` | inteiro (0 ou 1) | 1 nas semanas em que o clima do InfoDengue foi preenchido por interpolação |
| `versao_modelo` | texto | Data da versão do modelo do InfoDengue que calculou a semana |

### `clima_semanal` (fato, 4.710 linhas, chave `geocode` + `se`)

Clima diário do Open-Meteo agregado por semana epidemiológica (domingo a sábado).

| Coluna | Tipo | Descrição |
|---|---|---|
| `geocode`, `se` | inteiro | Município e semana epidemiológica |
| `inicio_semana` | texto (AAAA-MM-DD) | Domingo de início da semana, calculado a partir da data de cada dia |
| `dias_com_dado` | inteiro | Dias da semana com dado de chuva (7 em todas as semanas) |
| `chuva_mm`, `dias_chuvosos`, `horas_chuva` | real / inteiro / real | Chuva total (mm), dias com 1 mm ou mais e horas com chuva na semana |
| `temp_media_c`, `temp_max_c`, `temp_min_c` | real | Temperatura média, máxima e mínima da semana, em °C |

### `dim_municipio` (dimensão, 246 linhas, chave `geocode`)

Todos os municípios de Goiás, com os dados do IBGE. Só os 15 do recorte (`no_recorte = 1`) têm casos e clima.

| Coluna | Tipo | Descrição |
|---|---|---|
| `geocode`, `municipio` | inteiro / texto | Código IBGE e nome do município |
| `mesorregiao`, `regiao_intermediaria`, `regiao_imediata` | texto | Divisões regionais do IBGE |
| `populacao_2022` | inteiro | População residente no Censo 2022 (SIDRA 4714) |
| `esg_total`, `esg_rede`, `esg_fossa_septica`, `esg_fossa_rudimentar`, `esg_vala`, `esg_rio_lago`, `esg_outra_forma`, `esg_sem_banheiro` | inteiro | Moradores por tipo de esgotamento sanitário (SIDRA 9397) |
| `agua_total`, `agua_rede_geral` | inteiro | Moradores no total e abastecidos pela rede geral de água (SIDRA 6909) |
| `pct_esgoto_rede`, `pct_esgoto_adequado`, `pct_esgoto_precario`, `pct_agua_rede` | real | Percentuais calculados a partir das contagens acima |
| `latitude`, `longitude` | real | Centroide do município (API de Malhas do IBGE), só para os 15 do recorte |
| `no_recorte` | inteiro (0 ou 1) | 1 para os 15 municípios com 100 mil habitantes ou mais |

## Outros arquivos

| Arquivo | Conteúdo |
|---|---|
| `dados/tratados/base_integrada.csv` | Junção de `dengue_semanal`, `clima_semanal` e `dim_municipio` feita em Pandas no notebook 01, com as mesmas 4.710 linhas |
| `dados/brutos/registro_coleta.csv` | Fonte, arquivo, URL, formato e data de coleta de cada arquivo bruto |
| `sql/consultas.sql` | Criação das tabelas e das duas VIEWs e as 9 consultas comentadas |
