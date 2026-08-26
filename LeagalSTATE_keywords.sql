
WITH text_prep AS (
  SELECT 
    a.appln_id,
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

filtered_abstracts AS (
  SELECT DISTINCT appln_id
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
),

filtered_legal_codes AS (
    -- 必要なイベントカテゴリーのみ絞り込む
    SELECT 
        string_field_0 AS auth_code,
        string_field_1 AS legal_event_code,
        string_field_2 AS event_description,
        string_field_5 AS event_category
    FROM `grips-paper-analysis.patstat2025autumn.tls803_legal_event_code`
    WHERE string_field_5 = 'IP RIGHT GRANT' -- 'IP RIGHT CESSATION' など変更可能
)

SELECT
    le.*,
    lc.auth_code,
    lc.legal_event_code,
    lc.event_description,
    lc.event_category
FROM filtered_abstracts ab
LEFT JOIN `grips-paper-analysis.patstat2025autumn.tls231_inpadoc_legal_event` le
    ON ab.appln_id = le.appln_id
INNER JOIN filtered_legal_codes lc
    ON le.event_auth = lc.auth_code
    AND le.event_code = lc.legal_event_code;


--------------------------------------------------------------
SELECT
	*
FROM(
	SELECT
    	appln_id,
        docdb_family_id,
        inpadoc_family_id,
        docdb_family_size
	FROM	tls201_appln
)	a
JOIN(
	SELECT
    	appln_id,
    	event_id,
        event_auth,
        event_code,
        event_effective_date,
        event_filing_date
	FROM tls231_inpadoc_legal_event
) le ON le.appln_id = a.appln_id
JOIN(
	SELECT
    	event_code,
        event_category_code,
        event_category_title,
        event_descr,
        event_descr_orig
    FROM tls803_legal_event_code
) lec ON lec.event_code = le.event_code
JOIN tls203_appln_abstr ab ON ab.appln_id = a.appln_id
WHERE ab.appln_abstract LIKE '%SLAM%';
