WITH pat_publn AS (
  SELECT
    SAFE_CAST(TRIM(SPLIT(string_field_0, ',')[SAFE_OFFSET(0)], '"') AS INT64) AS pat_publn_id,
    SAFE_CAST(TRIM(SPLIT(string_field_0, ',')[SAFE_OFFSET(5)], '"') AS INT64) AS appln_id
  FROM `grips-paper-analysis.patstat2025autumn.tls211_pat_publn`
  WHERE string_field_0 IS NOT NULL
),

citation AS (
  SELECT
    SAFE_CAST(TRIM(SPLIT(string_field_0, ',')[SAFE_OFFSET(0)], '"') AS INT64) AS pat_publn_id,
    SAFE_CAST(TRIM(SPLIT(string_field_0, ',')[SAFE_OFFSET(4)], '"') AS INT64) AS cited_pat_publn_id
  FROM `grips-paper-analysis.patstat2025autumn.tls212_citation`
  WHERE string_field_0 IS NOT NULL
),

matched_applns AS (
  SELECT DISTINCT
    a.appln_id,
    a.docdb_family_id,
    a.earliest_filing_id,
    a.earliest_filing_date,
    a.earliest_filing_year,
    a.appln_filing_year
  FROM `grips-paper-analysis.patstat2025autumn.tls201_appln` a
  LEFT JOIN `grips-paper-analysis.patstat2025autumn.tls202_appln_title` t
    ON a.appln_id = t.appln_id
  LEFT JOIN `grips-paper-analysis.patstat2025autumn.tls203_appln_abstr` b
    ON a.appln_id = b.appln_id
  WHERE
    a.earliest_filing_id = a.appln_id
    AND a.earliest_filing_year = a.appln_filing_year
    AND a.earliest_filing_date IS NOT NULL
    AND EXTRACT(YEAR FROM a.earliest_filing_date) != 9999
    AND REGEXP_CONTAINS(
      b.appln_abstract,
      r'(?i)\b(rare-?earths?|lanthanoids?|lanthanides?|scandium|yttrium|lanthanum|cerium|praseodymium|neodymium|promethium|samarium|europium|gadolinium|terbium|dysprosium|holmium|erbium|thulium|ytterbium|lutetium)\b'
    )
),

target_applns AS (
  SELECT
    appln_id,
    docdb_family_id,
    earliest_filing_id,
    earliest_filing_date
  FROM (
    SELECT
      *,
      ROW_NUMBER() OVER (PARTITION BY docdb_family_id ORDER BY appln_id) AS rn
    FROM matched_applns
    WHERE docdb_family_id IS NOT NULL
  )
  WHERE rn = 1
),

cited_publns AS (
  SELECT
    ta.appln_id AS cited_appln_id,
    ta.docdb_family_id AS cited_docdb_family_id,
    ta.earliest_filing_date,
    p.pat_publn_id AS cited_pat_publn_id
  FROM target_applns ta
  INNER JOIN pat_publn p
    ON ta.appln_id = p.appln_id
  WHERE p.pat_publn_id IS NOT NULL
),

forward_citations_5yr AS (
  SELECT DISTINCT
    cp.cited_appln_id,
    citing_a.docdb_family_id AS citing_docdb_family_id
  FROM cited_publns cp
  INNER JOIN citation c
    ON cp.cited_pat_publn_id = c.cited_pat_publn_id
  INNER JOIN pat_publn citing_p
    ON c.pat_publn_id = citing_p.pat_publn_id
  INNER JOIN `grips-paper-analysis.patstat2025autumn.tls201_appln` citing_a
    ON citing_p.appln_id = citing_a.appln_id
  WHERE
    c.cited_pat_publn_id > 0
    AND citing_a.docdb_family_id IS NOT NULL
    AND citing_a.docdb_family_id != cp.cited_docdb_family_id
    AND cp.earliest_filing_date IS NOT NULL
    AND EXTRACT(YEAR FROM cp.earliest_filing_date) != 9999
    AND cp.earliest_filing_date <= DATE '9994-12-31'
    AND citing_a.appln_filing_date >= cp.earliest_filing_date
    AND citing_a.appln_filing_date <= DATE_ADD(cp.earliest_filing_date, INTERVAL 5 YEAR)
)

SELECT
  ta.appln_id,
  COUNT(fc.citing_docdb_family_id) AS fwd_cit_5yr
FROM target_applns ta
INNER JOIN forward_citations_5yr fc
  ON ta.appln_id = fc.cited_appln_id
GROUP BY
  ta.appln_id
HAVING
  fwd_cit_5yr > 0
ORDER BY
  fwd_cit_5yr DESC,
  ta.appln_id;
