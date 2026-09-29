-- =====================================================================
-- EXPORT DE DOI CHIEU BAN DICH pl  (DA LOAI DU LIEU RAC)
-- Chuan = cac key co ban ghi en. Lay ban goc tieng Han + ban pl hien co.
-- ---------------------------------------------------------------------
-- DINH NGHIA RAC (skip, khong truy van):
--   tbl_cmn_code_lang:
--     - CODE_TYPE test cua dev: test|bao|nam|dev|kjy|snl|key_0|haotest|123|0813
--     - ban goc CODE_VALUE la [UNTRANSLATED] / [TRANSLATED...]
--     - khong co dong goc trong tbl_cmn_code (mo coi)
--     - LANG ngoai ko/en/ja/de/pl
--   tbl_dctnr_mgmt:
--     - LANG ngoai ko/en/ja/de/pl (kor, korean, vi, vie)
--     - LABLE_NM rong
--     - khong co ca ko lan en
-- =====================================================================
SET NAMES utf8mb4;


-- ---------------------------------------------------------------------
-- EXPORT 1: export_cmn_code.csv
-- ---------------------------------------------------------------------
SELECT
    e.CODE_TYPE,
    e.CODE_ID,
    c.CODE_VALUE     AS value_ko,          -- ban goc (nguon dich)
    c.CODE_DESC      AS desc_ko,
    e.CODE_VALUE     AS value_en,          -- tham chieu de hieu nghia
    e.CODE_DESC      AS desc_en,
    p.CODE_VALUE     AS value_pl,          -- NULL = MISSING
    p.CODE_DESC      AS desc_pl,
    c.OPT_CODE_ONE   AS opt1_ko, p.OPT_CODE_ONE   AS opt1_pl,
    c.OPT_CODE_TWO   AS opt2_ko, p.OPT_CODE_TWO   AS opt2_pl,
    c.OPT_CODE_THREE AS opt3_ko, p.OPT_CODE_THREE AS opt3_pl,
    c.OPT_CODE_FOUR  AS opt4_ko, p.OPT_CODE_FOUR  AS opt4_pl,
    c.OPT_CODE_FIVE  AS opt5_ko, p.OPT_CODE_FIVE  AS opt5_pl,
    c.OPT_CODE_SIXE  AS opt6_ko, p.OPT_CODE_SIXE  AS opt6_pl,
    c.OPT_CODE_SEVEN AS opt7_ko, p.OPT_CODE_SEVEN AS opt7_pl
FROM tbl_cmn_code_lang e
JOIN tbl_cmn_code c                                          -- phai co dong goc
       ON c.CODE_TYPE = e.CODE_TYPE AND c.CODE_ID = e.CODE_ID
LEFT JOIN tbl_cmn_code_lang p
       ON p.CODE_TYPE = e.CODE_TYPE AND p.CODE_ID = e.CODE_ID AND p.LANG = 'pl'
WHERE e.LANG = 'en'
  -- loai rac
  AND NOT (c.FIRST_REG_USER <> '1000001'                                   -- rac = ten giong test VA khong phai he thong
           AND (e.CODE_TYPE REGEXP '(?i)test|bao|nam|dev|kjy|snl|key_0|haotest|^123$|^0813'
                OR c.CODE_VALUE LIKE '%UNTRANSLATED%' OR c.CODE_VALUE LIKE '[TRANSLATED%'))
ORDER BY e.CODE_TYPE, c.CODE_ORDER, e.CODE_ID;


-- ---------------------------------------------------------------------
-- EXPORT 2: export_dctnr.csv
-- ---------------------------------------------------------------------
SELECT
    e.DCTNR_CODE,
    k.LABLE_NM AS label_ko,                -- ban goc (nguon dich)
    e.LABLE_NM AS label_en,                -- tham chieu de hieu nghia
    p.LABLE_NM AS label_pl                 -- NULL = MISSING
FROM tbl_dctnr_mgmt e
JOIN tbl_dctnr_mgmt k      ON k.DCTNR_CODE = e.DCTNR_CODE AND k.LANG = 'ko'   -- phai co ko
LEFT JOIN tbl_dctnr_mgmt p ON p.DCTNR_CODE = e.DCTNR_CODE AND p.LANG = 'pl'
WHERE e.LANG = 'en'
  AND TRIM(e.LABLE_NM) <> ''                                                 -- loai rong
ORDER BY e.DCTNR_CODE;


-- ---------------------------------------------------------------------
-- COUNT: so pl phai = so en (sau khi loai rac)
-- ---------------------------------------------------------------------
SELECT 'tbl_cmn_code_lang' AS tbl, l.LANG, CAST(COUNT(*) AS CHAR) AS cnt
FROM tbl_cmn_code_lang l
JOIN tbl_cmn_code c ON c.CODE_TYPE = l.CODE_TYPE AND c.CODE_ID = l.CODE_ID
WHERE l.LANG IN ('en', 'pl')
  AND NOT (c.FIRST_REG_USER <> '1000001'
           AND (l.CODE_TYPE REGEXP '(?i)test|bao|nam|dev|kjy|snl|key_0|haotest|^123$|^0813'
                OR c.CODE_VALUE LIKE '%UNTRANSLATED%' OR c.CODE_VALUE LIKE '[TRANSLATED%'))
GROUP BY l.LANG
UNION ALL
SELECT 'tbl_dctnr_mgmt', l.LANG, CAST(COUNT(*) AS CHAR)
FROM tbl_dctnr_mgmt l
JOIN tbl_dctnr_mgmt k ON k.DCTNR_CODE = l.DCTNR_CODE AND k.LANG = 'ko'
WHERE l.LANG IN ('en', 'pl') AND TRIM(l.LABLE_NM) <> ''
GROUP BY l.LANG;
