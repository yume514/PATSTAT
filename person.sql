WITH text_prep AS (
  SELECT 
    t206.*,
    pa.*,
    ab.appln_abstract
  FROM
    `grips-paper-analysis.patstat2025autumn.tls206_person` AS t206
  JOIN
    `grips-paper-analysis.patstat2025autumn.tls207_pers_appln` AS pa
    ON pa.person_id = t206.person_id
  JOIN
    `grips-paper-analysis.patstat2025autumn.tls203_appln_abstr` AS ab
    ON pa.appln_id = ab.appln_id
)

SELECT 
  *
FROM text_prep
WHERE 
  ----------------------------------------------------------------------
  -- 1. フルスペル名称 ＆ 総称（大文字・小文字無視: (?i)）
  ----------------------------------------------------------------------
  REGEXP_CONTAINS(appln_abstract, r'(?i)\b(rare-?earths?|lanthanoids?|lanthanides?|scandium|yttrium|lanthanum|cerium|praseodymium|neodymium|promethium|samarium|europium|gadolinium|terbium|dysprosium|holmium|erbium|thulium|ytterbium|lutetium)\b');
;


SELECT 
  t206.person_id, 
  t206.psn_name, 
  person_address, 
  person_ctry_code, 
  applt_seq_nr, 
  invt_seq_nr 
FROM tls206_person AS t206
JOIN tls207_pers_appln pa ON pa.person_id = t206.person_id
WHERE t206.psn_name LIKE '%coumpany_name%';

-- 圧縮版
SELECT DISTINCT 
	t206.person_id, t206.psn_name, person_address, person_ctry_code 
from tls206_person as t206
JOIN tls207_pers_appln pa ON pa.person_id = t206.person_id
where t206.psn_name like '%company_name%';
