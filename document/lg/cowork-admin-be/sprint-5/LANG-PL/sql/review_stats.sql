-- =====================================================================
-- CAC QUERY THONG KE DA DUNG TRONG findings_pl.md (chi SELECT)
-- Luu y MCP mariadb khong serialize duoc BigInt -> CAST(COUNT(*) AS CHAR)
-- ---------------------------------------------------------------------
-- BO LOC RAC dung chung (them vao WHERE cua moi query cmn_code_lang):
--   RAC = ten CODE_TYPE giong test  VA  ban goc KHONG do he thong (1000001) tao
--   AND NOT (c.FIRST_REG_USER <> '1000001'
--            AND (p.CODE_TYPE REGEXP '(?i)test|bao|nam|dev|kjy|snl|key_0|haotest|^123$|^0813'
--                 OR c.CODE_VALUE LIKE '%UNTRANSLATED%' OR c.CODE_VALUE LIKE '[TRANSLATED%'))
--   va JOIN (khong LEFT JOIN) tbl_cmn_code c de loai dong mo coi
--   (regex ten co false positive: DEVENVTP, MIGDEVICESTP, REMOTESTATUS, SNL_LABELCHECK
--    -> dieu kien FIRST_REG_USER cuu lai cac dong nay)
-- dctnr_mgmt: JOIN ko, AND TRIM(e.LABLE_NM) <> ''
-- S1/S2/S3 la thong ke THO (co rac) de biet hien trang; S4-S10 da loc.
-- =====================================================================
SET NAMES utf8mb4;

-- S1. So dong theo LANG (phat hien LANG rac: '', fr, kor, korean, vi, vie)
SELECT 'tbl_cmn_code_lang' AS tbl, LANG, CAST(COUNT(*) AS CHAR) AS cnt FROM tbl_cmn_code_lang GROUP BY LANG
UNION ALL
SELECT 'tbl_dctnr_mgmt', LANG, CAST(COUNT(*) AS CHAR) FROM tbl_dctnr_mgmt GROUP BY LANG
ORDER BY tbl, LANG;

-- S2. Lo insert pl (user + ngay)
SELECT 'cmn' AS tbl, FIRST_REG_USER, DATE_FORMAT(FIRST_REG_TIME,'%Y-%m-%d') AS d, CAST(COUNT(*) AS CHAR) AS cnt
FROM tbl_cmn_code_lang WHERE LANG='pl' GROUP BY FIRST_REG_USER, DATE_FORMAT(FIRST_REG_TIME,'%Y-%m-%d')
UNION ALL
SELECT 'dct', FIRST_REG_USER, DATE_FORMAT(FIRST_REG_TIME,'%Y-%m-%d'), CAST(COUNT(*) AS CHAR)
FROM tbl_dctnr_mgmt WHERE LANG='pl' GROUP BY FIRST_REG_USER, DATE_FORMAT(FIRST_REG_TIME,'%Y-%m-%d')
ORDER BY tbl, d;

-- S3. Coverage 2 chieu
SELECT
  CAST((SELECT COUNT(*) FROM tbl_cmn_code_lang e WHERE e.LANG='en' AND NOT EXISTS (SELECT 1 FROM tbl_cmn_code_lang p WHERE p.CODE_TYPE=e.CODE_TYPE AND p.CODE_ID=e.CODE_ID AND p.LANG='pl')) AS CHAR) AS cmn_en_without_pl,
  CAST((SELECT COUNT(*) FROM tbl_cmn_code_lang p WHERE p.LANG='pl' AND NOT EXISTS (SELECT 1 FROM tbl_cmn_code_lang e WHERE e.CODE_TYPE=p.CODE_TYPE AND e.CODE_ID=p.CODE_ID AND e.LANG='en')) AS CHAR) AS cmn_pl_without_en,
  CAST((SELECT COUNT(*) FROM tbl_cmn_code_lang p WHERE p.LANG='pl' AND NOT EXISTS (SELECT 1 FROM tbl_cmn_code c WHERE c.CODE_TYPE=p.CODE_TYPE AND c.CODE_ID=p.CODE_ID)) AS CHAR) AS cmn_pl_orphan_no_base,
  CAST((SELECT COUNT(*) FROM tbl_dctnr_mgmt e WHERE e.LANG='en' AND NOT EXISTS (SELECT 1 FROM tbl_dctnr_mgmt p WHERE p.DCTNR_CODE=e.DCTNR_CODE AND p.LANG='pl')) AS CHAR) AS dct_en_without_pl,
  CAST((SELECT COUNT(*) FROM tbl_dctnr_mgmt p WHERE p.LANG='pl' AND NOT EXISTS (SELECT 1 FROM tbl_dctnr_mgmt e WHERE e.DCTNR_CODE=p.DCTNR_CODE AND e.LANG='en')) AS CHAR) AS dct_pl_without_en;

-- S4. Thieu pl THAT trong cmn_code_lang (da loai test data)
SELECT e.CODE_TYPE, e.CODE_ID, c.CODE_VALUE AS value_ko, e.CODE_VALUE AS value_en,
       (SELECT GROUP_CONCAT(x.LANG ORDER BY x.LANG) FROM tbl_cmn_code_lang x WHERE x.CODE_TYPE=e.CODE_TYPE AND x.CODE_ID=e.CODE_ID) AS langs
FROM tbl_cmn_code_lang e
JOIN tbl_cmn_code c ON c.CODE_TYPE=e.CODE_TYPE AND c.CODE_ID=e.CODE_ID
WHERE e.LANG='en'
  AND NOT EXISTS (SELECT 1 FROM tbl_cmn_code_lang p WHERE p.CODE_TYPE=e.CODE_TYPE AND p.CODE_ID=e.CODE_ID AND p.LANG='pl')
  AND EXISTS (SELECT 1 FROM tbl_cmn_code_lang x WHERE x.CODE_TYPE=e.CODE_TYPE AND x.CODE_ID=e.CODE_ID AND x.LANG IN ('ja','de'))
  AND c.CODE_VALUE NOT LIKE '%UNTRANSLATED%'
  AND NOT (c.FIRST_REG_USER <> '1000001' AND e.CODE_TYPE REGEXP '(?i)test|bao|nam|dev|kjy|snl|key_0|haotest|^123$|^0813')
ORDER BY e.CODE_TYPE, e.CODE_ID;

-- S5. Chat luong cmn_code_lang pl (tong hop)
SELECT
  CAST(SUM(p.CODE_VALUE = e.CODE_VALUE) AS CHAR) AS value_eq_en,
  CAST(SUM(p.CODE_VALUE = e.CODE_VALUE AND c.CODE_VALUE REGEXP '[가-힣]') AS CHAR) AS value_eq_en_but_ko_is_korean,
  CAST(SUM(p.CODE_VALUE = d.CODE_VALUE AND p.CODE_VALUE <> e.CODE_VALUE) AS CHAR) AS value_eq_de,
  CAST(SUM(IFNULL(p.CODE_DESC,'') = IFNULL(d.CODE_DESC,'') AND IFNULL(p.CODE_DESC,'') <> '' AND IFNULL(p.CODE_DESC,'') <> IFNULL(e.CODE_DESC,'')) AS CHAR) AS desc_eq_de,
  CAST(SUM(LOWER(CONCAT(' ',p.CODE_VALUE,' ')) REGEXP '[[:space:]](the|of|and|is|are|not|with|for|to|this|that|from|has|been|will|was)[[:space:][:punct:]]') AS CHAR) AS value_mixed,
  CAST(SUM(LOWER(CONCAT(' ',IFNULL(p.CODE_DESC,''),' ')) REGEXP '[[:space:]](the|of|and|is|are|not|with|for|to|this|that|from|has|been|will|was)[[:space:][:punct:]]') AS CHAR) AS desc_mixed,
  CAST(SUM(p.CODE_VALUE IS NULL OR TRIM(p.CODE_VALUE)='') AS CHAR) AS value_empty,
  CAST(COUNT(*) AS CHAR) AS total
FROM tbl_cmn_code_lang p
JOIN tbl_cmn_code_lang e ON e.CODE_TYPE=p.CODE_TYPE AND e.CODE_ID=p.CODE_ID AND e.LANG='en'
JOIN tbl_cmn_code c ON c.CODE_TYPE=p.CODE_TYPE AND c.CODE_ID=p.CODE_ID
LEFT JOIN tbl_cmn_code_lang d ON d.CODE_TYPE=p.CODE_TYPE AND d.CODE_ID=p.CODE_ID AND d.LANG='de'
WHERE p.LANG='pl'
  AND NOT (c.FIRST_REG_USER <> '1000001'                                   -- rac = ten giong test VA khong phai he thong
           AND (p.CODE_TYPE REGEXP '(?i)test|bao|nam|dev|kjy|snl|key_0|haotest|^123$|^0813'
                OR c.CODE_VALUE LIKE '%UNTRANSLATED%' OR c.CODE_VALUE LIKE '[TRANSLATED%'));

-- S6. 769 dong "goc Han, pl = copy en" theo CODE_TYPE
SELECT p.CODE_TYPE, CAST(COUNT(*) AS CHAR) AS cnt,
       SUBSTRING(GROUP_CONCAT(CONCAT(c.CODE_VALUE,' → ',p.CODE_VALUE) ORDER BY p.CODE_ID SEPARATOR ' | '), 1, 300) AS samples
FROM tbl_cmn_code_lang p
JOIN tbl_cmn_code_lang e ON e.CODE_TYPE=p.CODE_TYPE AND e.CODE_ID=p.CODE_ID AND e.LANG='en'
JOIN tbl_cmn_code c ON c.CODE_TYPE=p.CODE_TYPE AND c.CODE_ID=p.CODE_ID
WHERE p.LANG='pl' AND p.CODE_VALUE = e.CODE_VALUE AND c.CODE_VALUE REGEXP '[가-힣]'
  AND NOT (c.FIRST_REG_USER <> '1000001' AND p.CODE_TYPE REGEXP '(?i)test|bao|nam|dev|kjy|snl|key_0|haotest|^123$|^0813')
GROUP BY p.CODE_TYPE ORDER BY COUNT(*) DESC;

-- S7. Nua Anh nua Ba Lan trong cmn_code_lang
SELECT p.CODE_TYPE, p.CODE_ID, c.CODE_VALUE AS ko, e.CODE_VALUE AS en, p.CODE_VALUE AS pl
FROM tbl_cmn_code_lang p
JOIN tbl_cmn_code_lang e ON e.CODE_TYPE=p.CODE_TYPE AND e.CODE_ID=p.CODE_ID AND e.LANG='en'
JOIN tbl_cmn_code c ON c.CODE_TYPE=p.CODE_TYPE AND c.CODE_ID=p.CODE_ID
WHERE p.LANG='pl' AND p.CODE_VALUE <> e.CODE_VALUE
  AND NOT (c.FIRST_REG_USER <> '1000001'                                   -- rac = ten giong test VA khong phai he thong
           AND (p.CODE_TYPE REGEXP '(?i)test|bao|nam|dev|kjy|snl|key_0|haotest|^123$|^0813'
                OR c.CODE_VALUE LIKE '%UNTRANSLATED%' OR c.CODE_VALUE LIKE '[TRANSLATED%'))
  AND LOWER(CONCAT(' ',p.CODE_VALUE,' ')) REGEXP '[[:space:]](the|of|and|is|are|not|with|for|to|this|that|from|has|been|will|was)[[:space:][:punct:]]'
ORDER BY p.CODE_TYPE, p.CODE_ID;

-- S8. Chat luong dctnr_mgmt pl (tong hop)
SELECT
  CAST(COUNT(*) AS CHAR) AS total_pl,
  CAST(SUM(e.DCTNR_CODE IS NULL) AS CHAR) AS no_en,
  CAST(SUM(p.LABLE_NM = e.LABLE_NM) AS CHAR) AS pl_eq_en,
  CAST(SUM(LOWER(CONCAT(' ',p.LABLE_NM,' ')) REGEXP '[[:space:]](the|of|and|is|are|not|with|for|to|this|that|from|has|been|will|was|please|you|your|be|it|an|a)[[:space:][:punct:]]') AS CHAR) AS mixed,
  CAST(SUM(p.LABLE_NM NOT REGEXP '[ąćęłńóśźżĄĆĘŁŃÓŚŹŻ]' AND CHAR_LENGTH(p.LABLE_NM) > 15) AS CHAR) AS long_no_pl_diacritics,
  CAST(SUM(TRIM(p.LABLE_NM) = '') AS CHAR) AS empty,
  CAST(SUM(REPLACE(p.LABLE_NM,'''''','') LIKE '%''%') AS CHAR) AS lone_apostrophe,
  CAST(SUM(p.LABLE_NM REGEXP '\\{[^0-9}]') AS CHAR) AS brace_not_numeric,
  CAST(SUM((CHAR_LENGTH(p.LABLE_NM)-CHAR_LENGTH(REPLACE(p.LABLE_NM,'{','')))<>(CHAR_LENGTH(p.LABLE_NM)-CHAR_LENGTH(REPLACE(p.LABLE_NM,'}','')))) AS CHAR) AS brace_unbalanced,
  CAST(SUM(e.DCTNR_CODE IS NOT NULL AND (
       (e.LABLE_NM LIKE '%{0}%') <> (p.LABLE_NM LIKE '%{0}%') OR (e.LABLE_NM LIKE '%{1}%') <> (p.LABLE_NM LIKE '%{1}%')
    OR (e.LABLE_NM LIKE '%{2}%') <> (p.LABLE_NM LIKE '%{2}%') OR (e.LABLE_NM LIKE '%{3}%') <> (p.LABLE_NM LIKE '%{3}%'))) AS CHAR) AS placeholder_mismatch,
  CAST(SUM(p.LABLE_NM = 'Tłumaczenie') AS CHAR) AS ai_artifact
FROM tbl_dctnr_mgmt p
JOIN tbl_dctnr_mgmt e ON e.DCTNR_CODE=p.DCTNR_CODE AND e.LANG='en'
JOIN tbl_dctnr_mgmt k ON k.DCTNR_CODE=p.DCTNR_CODE AND k.LANG='ko'
WHERE p.LANG='pl' AND TRIM(e.LABLE_NM) <> '';

-- S9. dctnr_mgmt chat luong theo prefix
SELECT SUBSTRING_INDEX(p.DCTNR_CODE,'.',2) AS prefix,
  CAST(COUNT(*) AS CHAR) AS total,
  CAST(SUM(p.LABLE_NM = e.LABLE_NM) AS CHAR) AS eq_en,
  CAST(SUM(p.LABLE_NM <> e.LABLE_NM AND LOWER(CONCAT(' ',p.LABLE_NM,' ')) REGEXP '[[:space:]](the|of|and|is|are|not|with|for|to|this|that|from|has|been|will|was|please|you|your|be|it|an|a)[[:space:][:punct:]]') AS CHAR) AS mixed
FROM tbl_dctnr_mgmt p
JOIN tbl_dctnr_mgmt e ON e.DCTNR_CODE=p.DCTNR_CODE AND e.LANG='en'
JOIN tbl_dctnr_mgmt k ON k.DCTNR_CODE=p.DCTNR_CODE AND k.LANG='ko'
WHERE p.LANG='pl' AND TRIM(e.LABLE_NM) <> ''
GROUP BY SUBSTRING_INDEX(p.DCTNR_CODE,'.',2)
HAVING COUNT(*) >= 10 ORDER BY COUNT(*) DESC;

-- S10. Ma tran ten ngon ngu
SELECT c.CODE_ID AS lang_code, c.CODE_VALUE AS name_ko,
       MAX(CASE WHEN l.LANG='en' THEN l.CODE_VALUE END) AS name_en,
       MAX(CASE WHEN l.LANG='ja' THEN l.CODE_VALUE END) AS name_ja,
       MAX(CASE WHEN l.LANG='de' THEN l.CODE_VALUE END) AS name_de,
       MAX(CASE WHEN l.LANG='pl' THEN l.CODE_VALUE END) AS name_pl
FROM tbl_cmn_code c
LEFT JOIN tbl_cmn_code_lang l ON l.CODE_TYPE=c.CODE_TYPE AND l.CODE_ID=c.CODE_ID
WHERE c.CODE_TYPE='LANG'
GROUP BY c.CODE_ID, c.CODE_VALUE, c.CODE_ORDER ORDER BY c.CODE_ORDER;
