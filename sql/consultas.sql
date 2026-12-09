-- =====================================================================
-- Projeto Final, 3ª VA | Grupo 1 | Dengue em Goiás
-- Consultas SQL sobre dados/projeto.db (SQLite)
-- Arquivo gerado pelo notebook notebooks/02_etl_sql.ipynb: edite as consultas lá.
-- =====================================================================

-- ---------------------------------------------------------------------
-- Esquema: tabelas (criadas antes da carga com df.to_sql) e visões
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS dim_municipio (
    geocode               INTEGER PRIMARY KEY,         -- código IBGE do município (7 dígitos)
    municipio             TEXT    NOT NULL,
    mesorregiao           TEXT,
    regiao_intermediaria  TEXT,
    regiao_imediata       TEXT,
    populacao_2022        INTEGER NOT NULL CHECK (populacao_2022 > 0),   -- Censo 2022, tabela 4714
    esg_total             INTEGER,                     -- moradores por tipo de esgotamento (tabela 9397)
    esg_rede              INTEGER,
    esg_fossa_septica     INTEGER,
    esg_fossa_rudimentar  INTEGER,
    esg_vala              INTEGER,
    esg_rio_lago          INTEGER,
    esg_outra_forma       INTEGER,
    esg_sem_banheiro      INTEGER,
    agua_total            INTEGER,                     -- moradores por abastecimento de água (tabela 6909)
    agua_rede_geral       INTEGER,
    pct_esgoto_rede       REAL CHECK (pct_esgoto_rede BETWEEN 0 AND 100),
    pct_esgoto_adequado   REAL CHECK (pct_esgoto_adequado BETWEEN 0 AND 100),
    pct_esgoto_precario   REAL CHECK (pct_esgoto_precario BETWEEN 0 AND 100),
    pct_agua_rede         REAL CHECK (pct_agua_rede BETWEEN 0 AND 100),
    latitude              REAL,                        -- centroide (só municípios do recorte)
    longitude             REAL,
    no_recorte            INTEGER NOT NULL CHECK (no_recorte IN (0, 1))  -- 1 = 100 mil habitantes ou mais
);

CREATE TABLE IF NOT EXISTS dengue_semanal (
    geocode           INTEGER NOT NULL REFERENCES dim_municipio (geocode),
    se                INTEGER NOT NULL,                -- semana epidemiológica AAAASS
    ano               INTEGER NOT NULL,
    semana            INTEGER NOT NULL CHECK (semana BETWEEN 1 AND 53),
    data_ini_se       TEXT    NOT NULL,                -- domingo de início da SE (AAAA-MM-DD)
    casos             INTEGER NOT NULL CHECK (casos >= 0),   -- casos notificados
    casos_est         REAL,                            -- casos estimados pelo InfoDengue (nowcasting)
    casos_est_min     INTEGER,
    casos_est_max     INTEGER,
    p_inc100k         REAL,                            -- incidência estimada por 100 mil (população do InfoDengue)
    rt                REAL,                            -- número de reprodução
    p_rt1             REAL,                            -- probabilidade de Rt > 1
    nivel             INTEGER CHECK (nivel BETWEEN 1 AND 4),  -- alerta: 1 verde, 2 amarelo, 3 laranja, 4 vermelho
    nivel_inc         INTEGER,
    receptivo         INTEGER,
    transmissao       INTEGER,
    pop_infodengue    INTEGER,
    casprov           INTEGER,
    notif_accum_year  INTEGER,
    tempmin           REAL,                            -- clima da estação usada pelo InfoDengue
    tempmed           REAL,
    tempmax           REAL,
    umidmin           REAL,
    umidmed           REAL,
    umidmax           REAL,
    clima_imputado    INTEGER NOT NULL CHECK (clima_imputado IN (0, 1)),
    versao_modelo     TEXT,
    PRIMARY KEY (geocode, se)
);

CREATE TABLE IF NOT EXISTS clima_semanal (
    geocode        INTEGER NOT NULL REFERENCES dim_municipio (geocode),
    se             INTEGER NOT NULL,
    inicio_semana  TEXT    NOT NULL,                   -- domingo de início da SE (AAAA-MM-DD)
    dias_com_dado  INTEGER NOT NULL CHECK (dias_com_dado BETWEEN 0 AND 7),
    chuva_mm       REAL    CHECK (chuva_mm >= 0),      -- chuva somada na semana (Open-Meteo)
    dias_chuvosos  INTEGER CHECK (dias_chuvosos BETWEEN 0 AND 7),   -- dias com 1 mm ou mais
    horas_chuva    REAL,
    temp_media_c   REAL,
    temp_max_c     REAL,
    temp_min_c     REAL,
    PRIMARY KEY (geocode, se)
);

CREATE VIEW IF NOT EXISTS vw_semana_municipio AS
SELECT d.geocode, m.municipio, m.regiao_intermediaria,
       d.se, d.ano, d.semana, d.data_ini_se,
       d.casos, ROUND(d.casos * 100000.0 / m.populacao_2022, 2) AS incidencia_100k,
       d.rt, d.nivel,
       c.chuva_mm, c.dias_chuvosos, c.temp_media_c, c.temp_max_c, c.temp_min_c,
       m.populacao_2022, m.pct_esgoto_adequado, m.pct_esgoto_precario, m.pct_agua_rede
FROM dengue_semanal AS d
JOIN clima_semanal  AS c ON c.geocode = d.geocode AND c.se = d.se
JOIN dim_municipio  AS m ON m.geocode = d.geocode;

CREATE VIEW IF NOT EXISTS vw_eda_semanal AS
WITH base AS (
    SELECT d.geocode, m.municipio, m.regiao_intermediaria,
           d.se, d.ano, d.semana, d.data_ini_se,
           CAST(strftime('%m', date(d.data_ini_se, '+3 days')) AS INTEGER) AS mes,
           d.casos,
           d.casos * 100000.0 / m.populacao_2022                           AS incidencia_100k,
           d.nivel, d.rt,
           c.chuva_mm, c.dias_chuvosos, c.temp_media_c, c.temp_max_c, c.temp_min_c,
           m.populacao_2022, m.pct_esgoto_precario, m.pct_esgoto_adequado, m.pct_agua_rede
    FROM dengue_semanal AS d
    JOIN clima_semanal  AS c ON c.geocode = d.geocode AND c.se = d.se
    JOIN dim_municipio  AS m ON m.geocode = d.geocode
)
SELECT *,
       CASE
           WHEN pct_esgoto_precario < 15 THEN 'bom'
           WHEN pct_esgoto_precario < 30 THEN 'intermediário'
           ELSE 'ruim'
       END                          AS faixa_saneamento,
       SUM(chuva_mm)     OVER w4    AS chuva_4sem_mm,
       AVG(temp_media_c) OVER w4    AS temp_4sem_c,
       COUNT(*)          OVER w4    AS semanas_na_janela
FROM base
WINDOW w4 AS (PARTITION BY geocode ORDER BY se ROWS BETWEEN 3 PRECEDING AND CURRENT ROW);


-- ---------------------------------------------------------------------
-- q1_qualidade_dados
-- ---------------------------------------------------------------------
-- Q1. Qualidade dos dados: há nulos, semanas duplicadas ou chaves sem par entre as tabelas?
-- Esperado: 0 em todas as linhas, menos na última (municípios fora do recorte não têm casos baixados).

-- Nulos nas colunas principais das tabelas fato
SELECT 'nulos' AS tipo, 'dengue_semanal' AS tabela, 'casos, data_ini_se ou nivel nulos' AS verificacao,
       COUNT(*) AS ocorrencias
FROM dengue_semanal
WHERE casos IS NULL OR data_ini_se IS NULL OR nivel IS NULL
UNION ALL
SELECT 'nulos', 'clima_semanal', 'chuva ou temperatura nulas', COUNT(*)
FROM clima_semanal
WHERE chuva_mm IS NULL OR temp_media_c IS NULL
UNION ALL
SELECT 'nulos', 'clima_semanal', 'semanas com menos de 7 dias de clima', COUNT(*)
FROM clima_semanal
WHERE dias_com_dado < 7

-- Duplicidades na chave (geocode, se)
UNION ALL
SELECT 'duplicidade', 'dengue_semanal', 'pares (geocode, se) repetidos', COUNT(*)
FROM (SELECT geocode, se FROM dengue_semanal GROUP BY geocode, se HAVING COUNT(*) > 1)
UNION ALL
SELECT 'duplicidade', 'clima_semanal', 'pares (geocode, se) repetidos', COUNT(*)
FROM (SELECT geocode, se FROM clima_semanal GROUP BY geocode, se HAVING COUNT(*) > 1)

-- Chaves sem par: casos x clima, nas duas direções
UNION ALL
SELECT 'chave sem par', 'dengue_semanal', 'semanas de casos sem clima', COUNT(*)
FROM dengue_semanal AS d
LEFT JOIN clima_semanal AS c ON c.geocode = d.geocode AND c.se = d.se
WHERE c.geocode IS NULL
UNION ALL
SELECT 'chave sem par', 'clima_semanal', 'semanas de clima sem casos', COUNT(*)
FROM clima_semanal AS c
LEFT JOIN dengue_semanal AS d ON d.geocode = c.geocode AND d.se = c.se
WHERE d.geocode IS NULL

-- Chaves sem par: tabelas fato x dimensão
UNION ALL
SELECT 'chave sem par', 'dengue_semanal', 'municípios sem cadastro na dimensão', COUNT(DISTINCT d.geocode)
FROM dengue_semanal AS d
LEFT JOIN dim_municipio AS m ON m.geocode = d.geocode
WHERE m.geocode IS NULL
UNION ALL
SELECT 'chave sem par', 'dim_municipio', 'municípios do recorte sem semanas de dengue', COUNT(*)
FROM dim_municipio AS m
WHERE m.no_recorte = 1
  AND NOT EXISTS (SELECT 1 FROM dengue_semanal AS d WHERE d.geocode = m.geocode)
UNION ALL
SELECT 'chave sem par', 'dim_municipio', 'municípios fora do recorte sem semanas de dengue (esperado: 231)', COUNT(*)
FROM dim_municipio AS m
WHERE m.no_recorte = 0
  AND NOT EXISTS (SELECT 1 FROM dengue_semanal AS d WHERE d.geocode = m.geocode);


-- ---------------------------------------------------------------------
-- q2_casos_por_ano
-- ---------------------------------------------------------------------
-- Q2. Quantos casos de dengue o recorte teve em cada ano, e qual foi a incidência por 100 mil habitantes?
-- O ano é o da semana epidemiológica (a SE 202001 começa em 29/12/2019).
-- A população é a do Censo 2022, somada para os 15 municípios do recorte.
SELECT d.ano,
       SUM(d.casos) AS casos,
       ROUND(SUM(d.casos) * 100000.0
             / (SELECT SUM(populacao_2022) FROM dim_municipio WHERE no_recorte = 1), 1) AS incidencia_100k,
       SUM(CASE WHEN d.nivel = 4 THEN 1 ELSE 0 END) AS semanas_alerta_vermelho  -- soma de todos os municípios
FROM dengue_semanal AS d
GROUP BY d.ano
ORDER BY d.ano;


-- ---------------------------------------------------------------------
-- q3_incidencia_municipio_ano
-- ---------------------------------------------------------------------
-- Q3. Qual foi a incidência de dengue (casos por 100 mil habitantes) de cada município em cada ano?
-- Os anos viram colunas com agregação condicional; a última coluna é a média anual de 2020 a 2025.
SELECT m.municipio,
       m.populacao_2022,
       ROUND(SUM(CASE WHEN d.ano = 2020 THEN d.casos END) * 100000.0 / m.populacao_2022, 0) AS inc_2020,
       ROUND(SUM(CASE WHEN d.ano = 2021 THEN d.casos END) * 100000.0 / m.populacao_2022, 0) AS inc_2021,
       ROUND(SUM(CASE WHEN d.ano = 2022 THEN d.casos END) * 100000.0 / m.populacao_2022, 0) AS inc_2022,
       ROUND(SUM(CASE WHEN d.ano = 2023 THEN d.casos END) * 100000.0 / m.populacao_2022, 0) AS inc_2023,
       ROUND(SUM(CASE WHEN d.ano = 2024 THEN d.casos END) * 100000.0 / m.populacao_2022, 0) AS inc_2024,
       ROUND(SUM(CASE WHEN d.ano = 2025 THEN d.casos END) * 100000.0 / m.populacao_2022, 0) AS inc_2025,
       ROUND(SUM(d.casos) * 100000.0 / m.populacao_2022 / COUNT(DISTINCT d.ano), 0) AS inc_media_anual
FROM dengue_semanal AS d
JOIN dim_municipio  AS m ON m.geocode = d.geocode
GROUP BY m.geocode, m.municipio, m.populacao_2022
ORDER BY inc_media_anual DESC;


-- ---------------------------------------------------------------------
-- q4_join_casos_clima_saneamento
-- ---------------------------------------------------------------------
-- Q4. (JOIN entre 3 tabelas) Para cada município: quanta dengue, quanta chuva, que temperatura
-- e que saneamento? Municípios com mais dengue têm mais chuva, mais calor ou pior saneamento?
-- dengue_semanal x clima_semanal: chave composta (geocode, se), uma semana com a mesma semana.
-- dengue_semanal x dim_municipio: chave geocode, muitas semanas para um município.
SELECT m.municipio,
       m.regiao_intermediaria,
       ROUND(SUM(d.casos) * 100000.0 / m.populacao_2022 / COUNT(DISTINCT d.ano), 0) AS inc_media_anual,
       ROUND(SUM(c.chuva_mm) / COUNT(DISTINCT d.ano), 0)                         AS chuva_media_anual_mm,
       ROUND(AVG(c.temp_media_c), 1)                                             AS temp_media_c,
       m.pct_esgoto_adequado,
       m.pct_esgoto_precario,
       m.pct_agua_rede
FROM dengue_semanal AS d
JOIN clima_semanal  AS c ON c.geocode = d.geocode AND c.se = d.se
JOIN dim_municipio  AS m ON m.geocode = d.geocode
GROUP BY m.geocode, m.municipio, m.regiao_intermediaria, m.populacao_2022,
         m.pct_esgoto_adequado, m.pct_esgoto_precario, m.pct_agua_rede
ORDER BY inc_media_anual DESC;


-- ---------------------------------------------------------------------
-- q5_sazonalidade_mensal
-- ---------------------------------------------------------------------
-- Q5. Em que meses a dengue se concentra, e como a chuva e a temperatura se comportam nesses meses?
-- O mês vem da data de início da SE. Os valores são médias por semana e por município, de 2020 a 2025.
SELECT CAST(strftime('%m', d.data_ini_se) AS INTEGER)            AS mes,
       COUNT(*)                                                  AS semanas,
       ROUND(AVG(d.casos * 100000.0 / m.populacao_2022), 1)      AS inc_media_semanal_100k,
       ROUND(AVG(c.chuva_mm), 1)                                 AS chuva_media_semanal_mm,
       ROUND(AVG(c.temp_media_c), 1)                             AS temp_media_c,
       ROUND(AVG(CASE WHEN d.nivel >= 3 THEN 100.0 ELSE 0 END), 0) AS pct_semanas_alerta_laranja_ou_vermelho
FROM dengue_semanal AS d
JOIN clima_semanal  AS c ON c.geocode = d.geocode AND c.se = d.se
JOIN dim_municipio  AS m ON m.geocode = d.geocode
GROUP BY mes
ORDER BY mes;


-- ---------------------------------------------------------------------
-- q6_chuva_4_semanas_antes
-- ---------------------------------------------------------------------
-- Q6. Semanas que vêm depois de um mês mais chuvoso têm mais dengue?
-- Para cada semana, soma a chuva das 4 semanas anteriores (no mesmo município) e divide as semanas
-- em quartis dessa chuva. Depois compara a incidência média de cada quartil.
WITH semanas AS (
    SELECT d.geocode,
           d.se,
           d.casos * 100000.0 / m.populacao_2022 AS incidencia_100k,
           SUM(c.chuva_mm) OVER janela_4_antes  AS chuva_4_semanas_antes,
           COUNT(c.chuva_mm) OVER janela_4_antes AS semanas_na_janela
    FROM dengue_semanal AS d
    JOIN clima_semanal  AS c ON c.geocode = d.geocode AND c.se = d.se
    JOIN dim_municipio  AS m ON m.geocode = d.geocode
    WINDOW janela_4_antes AS (PARTITION BY d.geocode ORDER BY d.se ROWS BETWEEN 4 PRECEDING AND 1 PRECEDING)
),
quartis AS (
    SELECT *, NTILE(4) OVER (ORDER BY chuva_4_semanas_antes) AS quartil_chuva
    FROM semanas
    WHERE semanas_na_janela = 4          -- descarta as 4 primeiras semanas de cada município
)
SELECT quartil_chuva,
       COUNT(*)                              AS semanas,
       ROUND(MIN(chuva_4_semanas_antes), 0)  AS chuva_min_mm,
       ROUND(MAX(chuva_4_semanas_antes), 0)  AS chuva_max_mm,
       ROUND(AVG(incidencia_100k), 1)        AS inc_media_semanal_100k
FROM quartis
GROUP BY quartil_chuva
ORDER BY quartil_chuva;


-- ---------------------------------------------------------------------
-- q7_alerta_por_faixa_saneamento
-- ---------------------------------------------------------------------
-- Q7. Quais municípios passaram 10 semanas ou mais em alerta laranja ou vermelho num mesmo ano,
-- e em que faixa de saneamento eles estão?
-- CASE WHEN: cria a faixa de saneamento a partir do % de moradores com esgoto precário (Censo 2022).
-- HAVING: mantém só os grupos (município, ano) com 10+ semanas de alerta alto, depois da contagem.
SELECT m.municipio,
       CASE
           WHEN m.pct_esgoto_precario < 15 THEN '1. bom (menos de 15% precário)'
           WHEN m.pct_esgoto_precario < 30 THEN '2. intermediário (15% a 30%)'
           ELSE '3. ruim (30% ou mais)'
       END                                            AS faixa_saneamento,
       d.ano,
       SUM(CASE WHEN d.nivel >= 3 THEN 1 ELSE 0 END)  AS semanas_alerta_alto,
       SUM(d.casos)                                   AS casos
FROM dengue_semanal AS d
JOIN dim_municipio  AS m ON m.geocode = d.geocode
GROUP BY m.municipio, faixa_saneamento, d.ano
HAVING semanas_alerta_alto >= 10
ORDER BY d.ano, semanas_alerta_alto DESC;


-- ---------------------------------------------------------------------
-- q8_ranking_anual_incidencia
-- ---------------------------------------------------------------------
-- Q8. Em cada ano, quais foram os 3 municípios com maior incidência (casos por 100 mil habitantes)
-- e quanto a incidência de cada um variou em relação ao ano anterior?
-- CTE anual: incidência por município e ano. RANK: posição no ano. LAG: valor do ano anterior.
WITH anual AS (
    SELECT d.geocode, m.municipio, d.ano,
           SUM(d.casos) * 100000.0 / m.populacao_2022 AS incidencia_100k
    FROM dengue_semanal AS d
    JOIN dim_municipio  AS m ON m.geocode = d.geocode
    GROUP BY d.geocode, m.municipio, d.ano, m.populacao_2022
),
ranqueado AS (
    SELECT *,
           RANK() OVER (PARTITION BY ano ORDER BY incidencia_100k DESC)  AS posicao,
           LAG(incidencia_100k) OVER (PARTITION BY geocode ORDER BY ano) AS incidencia_ano_anterior
    FROM anual
)
SELECT ano,
       posicao,
       municipio,
       ROUND(incidencia_100k, 0)                                    AS incidencia_100k,
       ROUND(incidencia_ano_anterior, 0)                            AS incidencia_ano_anterior,
       ROUND((incidencia_100k / incidencia_ano_anterior - 1) * 100) AS variacao_pct
FROM ranqueado
WHERE posicao <= 3
ORDER BY ano, posicao;


-- ---------------------------------------------------------------------
-- q9_incidencia_por_regiao
-- ---------------------------------------------------------------------
-- Q9. Qual foi a incidência de dengue em cada região intermediária de Goiás, por ano epidemiológico?
-- Texto: TRIM e REPLACE padronizam o nome da região para exibição.
-- Data: strftime('%Y', data_ini_se) dá o ano civil do início da semana; conta quantas semanas
-- começam num ano civil diferente do ano epidemiológico.
SELECT REPLACE(TRIM(m.regiao_intermediaria), ' - ', ' / ')               AS regiao,
       d.ano                                                             AS ano_epidemiologico,
       COUNT(DISTINCT d.geocode)                                         AS municipios,
       SUM(d.casos)                                                      AS casos,
       ROUND(SUM(d.casos) * 100000.0
             / (SELECT SUM(m2.populacao_2022) FROM dim_municipio AS m2
                WHERE m2.regiao_intermediaria = m.regiao_intermediaria AND m2.no_recorte = 1), 0)
                                                                         AS incidencia_100k,
       SUM(CASE WHEN CAST(strftime('%Y', d.data_ini_se) AS INTEGER) <> d.ano THEN 1 ELSE 0 END)
                                                                         AS semanas_com_ano_civil_diferente
FROM dengue_semanal AS d
JOIN dim_municipio  AS m ON m.geocode = d.geocode
GROUP BY m.regiao_intermediaria, d.ano
ORDER BY regiao, ano_epidemiologico;
