WITH text_prep AS (
  SELECT 
    a.appln_id,
    a.appln_auth,
    a.appln_nr,
    a.appln_filing_year,
    a.earliest_filing_id,
    a.docdb_family_id,
    -- タイトルと抄録を統合（NULL処理含む）
    CONCAT(IFNULL(t.appln_title, ''), ' ', IFNULL(b.appln_abstract, '')) AS full_text
  FROM `grips-paper-analysis.patstat2025autumn.tls201_appln` a
  LEFT JOIN `grips-paper-analysis.patstat2025autumn.tls202_appln_title` t 
    ON a.appln_id = t.appln_id
  LEFT JOIN `grips-paper-analysis.patstat2025autumn.tls203_appln_abstr` b 
    ON a.appln_id = b.appln_id
  WHERE 
    -- 最先願 (earliest_appln_id == appln_id) のみに事前フィルタリング
    a.earliest_filing_id = a.appln_id
),

filtered_appln AS (
  SELECT 
    appln_id,
    appln_auth,
    appln_nr,
    appln_filing_year,
    earliest_filing_id,
    docdb_family_id
  FROM text_prep
  WHERE 
    ----------------------------------------------------------------------
    -- 1. フルスペル名称 ＆ 総称（大文字・小文字無視: (?i)）
    ----------------------------------------------------------------------
    REGEXP_CONTAINS(full_text, r'(?i)\b(rare-?earths?|lanthanoids?|lanthanides?|scandium|yttrium|lanthanum|cerium|praseodymium|neodymium|promethium|samarium|europium|gadolinium|terbium|dysprosium|holmium|erbium|thulium|ytterbium|lutetium)\b')

    ----------------------------------------------------------------------
    -- 2. 元素記号（大文字小文字を区別）
    ----------------------------------------------------------------------
    OR REGEXP_CONTAINS(full_text, r'\b(Sc|Y|La|Ce|Pr|Nd|Pm|Sm|Eu|Gd|Tb|Dy|Ho|Er|Tm|Yb|Lu)\b')

    ----------------------------------------------------------------------
    -- 3. 原子番号表現（大文字・小文字無視: (?i)）
    ----------------------------------------------------------------------
    OR REGEXP_CONTAINS(full_text, r'(?i)\b(atomic number|element)\s*(?:is|=|:)?\s*(21|39|57|58|59|60|61|62|63|64|65|66|67|68|69|70|71)\b')
);

SELECT DISTINCT
  fa.appln_id,
  -- 個人・企業・大学等の属性情報（tls206）
  p.*      -- 名寄せ済みの標準化名称
FROM filtered_appln fa
INNER JOIN `grips-paper-analysis.patstat2025autumn.tls207_pers_appln` pa
  ON fa.appln_id = pa.appln_id
INNER JOIN `grips-paper-analysis.patstat2025autumn.tls206_person` p
  ON pa.person_id = p.person_id
;

SELECT
	a.appln_id,
	cpc.cpc_class_symbol
FROM
	tls201_appln a
JOIN tls224_appln_cpc cpc ON cpc.appln_id = a.appln_id
JOIN tls203_appln_abstr ab ON ab.appln_id = a.appln_id
WHERE ab.appln_abstract LIKE '%keywords%';


-- キーワード抽出した特許の分類記号ごとの件数
SELECT
    cpc.cpc_class_symbol,
    COUNT(DISTINCT a.appln_id) AS appln_count
FROM
    tls201_appln a
JOIN tls224_appln_cpc cpc 
    ON cpc.appln_id = a.appln_id
JOIN tls203_appln_abstr ab 
    ON ab.appln_id = a.appln_id
WHERE
    LOWER(ab.appln_abstract) LIKE '%keywords%'
GROUP BY
    cpc.cpc_class_symbol
ORDER BY
    appln_count DESC;
