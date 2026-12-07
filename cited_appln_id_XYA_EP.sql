WITH text_prep AS (
  SELECT
    a.appln_id,
    CONCAT(IFNULL(t.appln_title, ''), ' ', IFNULL(b.appln_abstract, '')) AS full_text
  FROM `grips-paper-analysis.patstat2025autumn.tls201_appln` AS a
  LEFT JOIN `grips-paper-analysis.patstat2025autumn.tls202_appln_title` AS t
    ON a.appln_id = t.appln_id
  LEFT JOIN `grips-paper-analysis.patstat2025autumn.tls203_appln_abstr` AS b
    ON a.appln_id = b.appln_id
  WHERE
    a.appln_auth = 'EP'
    AND a.earliest_filing_id = a.appln_id
),

filtered_abstracts AS (
  SELECT DISTINCT appln_id
  FROM text_prep
  WHERE
    REGEXP_CONTAINS(
      full_text,
      r'(?i)\b(rare-?earths?|lanthanoids?|lanthanides?|scandium|yttrium|lanthanum|cerium|praseodymium|neodymium|promethium|samarium|europium|gadolinium|terbium|dysprosium|holmium|erbium|thulium|ytterbium|lutetium)\b'
    )
    OR REGEXP_CONTAINS(
      full_text,
      r'\b(Sc|Y|La|Ce|Pr|Nd|Pm|Sm|Eu|Gd|Tb|Dy|Ho|Er|Tm|Yb|Lu)\b'
    )
    OR REGEXP_CONTAINS(
      full_text,
      r'(?i)\b(atomic number|element)\s*(?:is|=|:)?\s*(21|39|57|58|59|60|61|62|63|64|65|66|67|68|69|70|71)\b'
    )
),

parsed_211 AS (
  SELECT
    SAFE_CAST(TRIM(REPLACE(col_arr[SAFE_OFFSET(0)], '"', '')) AS INT64) AS pat_publn_id,
    TRIM(REPLACE(col_arr[SAFE_OFFSET(1)], '"', ''))                       AS publn_auth,
    TRIM(REPLACE(col_arr[SAFE_OFFSET(2)], '"', ''))                       AS publn_nr,
    TRIM(REPLACE(col_arr[SAFE_OFFSET(4)], '"', ''))                       AS publn_kind,
    SAFE_CAST(TRIM(REPLACE(col_arr[SAFE_OFFSET(5)], '"', '')) AS INT64) AS appln_id,
    TRIM(REPLACE(col_arr[SAFE_OFFSET(6)], '"', ''))                       AS publn_date
  FROM (
    SELECT SPLIT(string_field_0, ',') AS col_arr
    FROM `grips-paper-analysis.patstat2025autumn.tls211_pat_publn`
  )
  WHERE SAFE_CAST(TRIM(REPLACE(col_arr[SAFE_OFFSET(0)], '"', '')) AS INT64) IS NOT NULL
),

parsed_212 AS (
  SELECT
    SAFE_CAST(TRIM(REPLACE(col_arr[SAFE_OFFSET(0)], '"', '')) AS INT64) AS pat_publn_id,
    SAFE_CAST(TRIM(REPLACE(col_arr[SAFE_OFFSET(1)], '"', '')) AS INT64) AS citn_replenished,
    SAFE_CAST(TRIM(REPLACE(col_arr[SAFE_OFFSET(2)], '"', '')) AS INT64) AS citn_id,
    TRIM(REPLACE(col_arr[SAFE_OFFSET(3)], '"', ''))                       AS citn_origin,
    SAFE_CAST(TRIM(REPLACE(col_arr[SAFE_OFFSET(4)], '"', '')) AS INT64) AS cited_pat_publn_id,
    SAFE_CAST(TRIM(REPLACE(col_arr[SAFE_OFFSET(5)], '"', '')) AS INT64) AS cited_appln_id
  FROM (
    SELECT SPLIT(string_field_0, ',') AS col_arr
    FROM `grips-paper-analysis.patstat2025autumn.tls212_citation`
  )
  WHERE SAFE_CAST(TRIM(REPLACE(col_arr[SAFE_OFFSET(0)], '"', '')) AS INT64) IS NOT NULL
)

SELECT DISTINCT
  a.appln_id,
  a.appln_auth                                   AS appln_auth,
  a.appln_nr                                     AS citing_appln_nr,
  a.earliest_filing_year,
  p_citing.pat_publn_id                          AS citing_publn_id,
  p_citing.publn_auth                            AS citing_publn_auth,
  p_citing.publn_nr                              AS citing_publn_nr,
  p_citing.publn_kind                            AS citing_publn_kind,
  p_citing.publn_date                            AS citing_publn_date,
  TRIM(cat.citn_categ)                           AS citn_categ,
  cat.relevant_claim,
  c.citn_origin,
  c.cited_pat_publn_id,
  p_cited.publn_auth                             AS cited_publn_auth,
  p_cited.publn_nr                               AS cited_publn_nr,
  p_cited.publn_kind                             AS cited_publn_kind,
  p_cited.publn_date                             AS cited_publn_date,
  COALESCE(p_cited.appln_id, c.cited_appln_id)   AS cited_appln_id,
  a_cited.appln_auth                             AS cited_appln_auth,
  a_cited.appln_nr                               AS cited_appln_nr
FROM filtered_abstracts AS fa
INNER JOIN `grips-paper-analysis.patstat2025autumn.tls201_appln` AS a
  ON fa.appln_id = a.appln_id
INNER JOIN parsed_211 AS p_citing
  ON a.appln_id = p_citing.appln_id
INNER JOIN parsed_212 AS c
  ON p_citing.pat_publn_id = c.pat_publn_id
INNER JOIN `grips-paper-analysis.patstat2025autumn.tls215_citn_categ` AS cat
  ON c.pat_publn_id = cat.pat_publn_id
 AND c.citn_replenished = cat.citn_replenished
 AND c.citn_id = cat.citn_id
LEFT JOIN parsed_211 AS p_cited
  ON c.cited_pat_publn_id = p_cited.pat_publn_id
LEFT JOIN `grips-paper-analysis.patstat2025autumn.tls201_appln` AS a_cited
  ON COALESCE(p_cited.appln_id, c.cited_appln_id) = a_cited.appln_id
WHERE a.appln_auth = 'EP'
  AND c.cited_pat_publn_id > 0
  AND TRIM(cat.citn_categ) IN ('X', 'Y', 'A')
--ORDER a.appln_id DESC;



---------------------------------------------------------抄録の抽出-----------------------------------------
WITH parsed_211 AS (
  SELECT
    SAFE_CAST(TRIM(REPLACE(col_arr[SAFE_OFFSET(0)], '"', '')) AS INT64) AS pat_publn_id,
    TRIM(REPLACE(col_arr[SAFE_OFFSET(1)], '"', ''))                       AS publn_auth,
    TRIM(REPLACE(col_arr[SAFE_OFFSET(2)], '"', ''))                       AS publn_nr,
    TRIM(REPLACE(col_arr[SAFE_OFFSET(4)], '"', ''))                       AS publn_kind,
    SAFE_CAST(TRIM(REPLACE(col_arr[SAFE_OFFSET(5)], '"', '')) AS INT64) AS appln_id,
    TRIM(REPLACE(col_arr[SAFE_OFFSET(6)], '"', ''))                       AS publn_date
  FROM (
    SELECT SPLIT(string_field_0, ',') AS col_arr
    FROM `grips-paper-analysis.patstat2025autumn.tls211_pat_publn`
  )
  WHERE SAFE_CAST(TRIM(REPLACE(col_arr[SAFE_OFFSET(0)], '"', '')) AS INT64) IS NOT NULL
),

parsed_212 AS (
  SELECT
    SAFE_CAST(TRIM(REPLACE(col_arr[SAFE_OFFSET(0)], '"', '')) AS INT64) AS pat_publn_id,
    SAFE_CAST(TRIM(REPLACE(col_arr[SAFE_OFFSET(1)], '"', '')) AS INT64) AS citn_id,
    SAFE_CAST(TRIM(REPLACE(col_arr[SAFE_OFFSET(2)], '"', '')) AS INT64) AS citn_replenished,
    TRIM(REPLACE(col_arr[SAFE_OFFSET(3)], '"', ''))                       AS citn_origin,
    SAFE_CAST(TRIM(REPLACE(col_arr[SAFE_OFFSET(4)], '"', '')) AS INT64) AS cited_pat_publn_id,
    SAFE_CAST(TRIM(REPLACE(col_arr[SAFE_OFFSET(5)], '"', '')) AS INT64) AS cited_appln_id
  FROM (
    SELECT SPLIT(string_field_0, ',') AS col_arr
    FROM `grips-paper-analysis.patstat2025autumn.tls212_citation`
  )
  WHERE SAFE_CAST(TRIM(REPLACE(col_arr[SAFE_OFFSET(0)], '"', '')) AS INT64) IS NOT NULL
)

SELECT
  TRIM(cat.citn_categ) AS citn_categ,
  COUNT(*) AS cnt
FROM parsed_212 AS c
INNER JOIN `grips-paper-analysis.patstat2025autumn.tls215_citn_categ` AS cat
  ON c.pat_publn_id = cat.pat_publn_id
 AND c.citn_replenished = cat.citn_replenished
 AND c.citn_id = cat.citn_id
WHERE c.cited_pat_publn_id > 0
  AND TRIM(cat.citn_categ) IN ('X', 'Y', 'A')
GROUP BY citn_categ;
