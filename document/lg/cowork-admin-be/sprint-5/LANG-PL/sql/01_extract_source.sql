-- =====================================================================
-- 01. LIET KE CAC BAN GHI CAN DICH SANG TIENG BA LAN (pl)
-- ---------------------------------------------------------------------
-- Dieu kien loc:
--   R1: (CODE_TYPE, CODE_ID) da co it nhat 1 ban dich o tbl_cmn_code_lang
--       (LANG bat ky) -> day la text hien thi, can dich
--   R2: chua ton tai ban ghi LANG='pl' -> chay lai nhieu lan van an toan
--
-- LUU Y THU TU: chay file nay TRUOC khi insert 'pl' vao tbl_cmn_code,
-- de dong (LANG,'pl') khong bi cuon vao nguon dich.
--
-- Export ket qua ra CSV (UTF-8) roi gui lai de sinh cau INSERT.
-- =====================================================================

SET NAMES utf8mb4;
SET SESSION group_concat_max_len = 4096;

SELECT
    c.CODE_TYPE,
    c.CODE_ID,
    -- ---- cot CAN DICH (ban goc tieng Han) ----
    c.CODE_VALUE                                   AS code_value_ko,
    c.CODE_DESC                                    AS code_desc_ko,
    -- ---- cac cot OPT co o CA HAI bang -> phai insert sang lang ----
    c.OPT_CODE_ONE,
    c.OPT_CODE_TWO,
    c.OPT_CODE_THREE,
    c.OPT_CODE_FOUR,
    c.OPT_CODE_FIVE,
    c.OPT_CODE_SIXE,
    c.OPT_CODE_SEVEN,
    -- ---- cot dieu khien ----
    c.USE_FLAG,
    c.INFO_MODI_YN,
    -- ---- tham chieu khi dich: ban en/ja/de dang co ----
    en.CODE_VALUE                                  AS code_value_en,
    en.CODE_DESC                                   AS code_desc_en,
    en.OPT_CODE_ONE                                AS opt_one_en,
    en.OPT_CODE_TWO                                AS opt_two_en,
    en.USE_YN                                      AS use_yn_en,
    (SELECT GROUP_CONCAT(x.LANG ORDER BY x.LANG)
       FROM tbl_cmn_code_lang x
      WHERE x.CODE_TYPE = c.CODE_TYPE
        AND x.CODE_ID   = c.CODE_ID)               AS existing_langs
FROM tbl_cmn_code c
LEFT JOIN tbl_cmn_code_lang en
       ON en.CODE_TYPE = c.CODE_TYPE
      AND en.CODE_ID   = c.CODE_ID
      AND en.LANG      = 'en'
WHERE EXISTS (                                      -- R1
        SELECT 1 FROM tbl_cmn_code_lang l
         WHERE l.CODE_TYPE = c.CODE_TYPE
           AND l.CODE_ID   = c.CODE_ID)
  AND NOT EXISTS (                                  -- R2
        SELECT 1 FROM tbl_cmn_code_lang p
         WHERE p.CODE_TYPE = c.CODE_TYPE
           AND p.CODE_ID   = c.CODE_ID
           AND p.LANG      = 'pl')
ORDER BY c.CODE_TYPE, c.CODE_ORDER, c.CODE_ID;


-- =====================================================================
-- 01b. DEM SO LUONG (chay truoc de biet quy mo)
-- =====================================================================
SELECT COUNT(*) AS rows_to_translate
FROM tbl_cmn_code c
WHERE EXISTS (SELECT 1 FROM tbl_cmn_code_lang l
               WHERE l.CODE_TYPE = c.CODE_TYPE AND l.CODE_ID = c.CODE_ID)
  AND NOT EXISTS (SELECT 1 FROM tbl_cmn_code_lang p
                   WHERE p.CODE_TYPE = c.CODE_TYPE AND p.CODE_ID = c.CODE_ID
                     AND p.LANG = 'pl');


-- =====================================================================
-- 01c. CHECK: cac cot OPT_CODE_* co phai text can dich khong?
-- ---------------------------------------------------------------------
-- So sanh gia tri OPT_CODE_ONE giua ban goc (ko) va ban en:
--   - Neu GIONG NHAU o hau het dong  -> OPT la gia tri cau hinh, COPY nguyen trang
--   - Neu KHAC NHAU                  -> OPT la text hien thi, PHAI DICH
-- =====================================================================
SELECT
    SUM(c.OPT_CODE_ONE   <=> en.OPT_CODE_ONE)   AS opt1_giong_nhau,
    SUM(NOT (c.OPT_CODE_ONE   <=> en.OPT_CODE_ONE))   AS opt1_khac_nhau,
    SUM(c.OPT_CODE_TWO   <=> en.OPT_CODE_TWO)   AS opt2_giong_nhau,
    SUM(NOT (c.OPT_CODE_TWO   <=> en.OPT_CODE_TWO))   AS opt2_khac_nhau,
    SUM(c.OPT_CODE_THREE <=> en.OPT_CODE_THREE) AS opt3_giong_nhau,
    SUM(NOT (c.OPT_CODE_THREE <=> en.OPT_CODE_THREE)) AS opt3_khac_nhau,
    SUM(c.OPT_CODE_FOUR  <=> en.OPT_CODE_FOUR)  AS opt4_giong_nhau,
    SUM(NOT (c.OPT_CODE_FOUR  <=> en.OPT_CODE_FOUR))  AS opt4_khac_nhau,
    SUM(c.OPT_CODE_FIVE  <=> en.OPT_CODE_FIVE)  AS opt5_giong_nhau,
    SUM(NOT (c.OPT_CODE_FIVE  <=> en.OPT_CODE_FIVE))  AS opt5_khac_nhau,
    SUM(c.OPT_CODE_SIXE  <=> en.OPT_CODE_SIXE)  AS opt6_giong_nhau,
    SUM(NOT (c.OPT_CODE_SIXE  <=> en.OPT_CODE_SIXE))  AS opt6_khac_nhau,
    SUM(c.OPT_CODE_SEVEN <=> en.OPT_CODE_SEVEN) AS opt7_giong_nhau,
    SUM(NOT (c.OPT_CODE_SEVEN <=> en.OPT_CODE_SEVEN)) AS opt7_khac_nhau
FROM tbl_cmn_code c
JOIN tbl_cmn_code_lang en
  ON en.CODE_TYPE = c.CODE_TYPE AND en.CODE_ID = c.CODE_ID AND en.LANG = 'en';

-- Xem cu the cac dong co OPT chua tieng Han (chac chan la text can dich)
SELECT c.CODE_TYPE, c.CODE_ID,
       c.OPT_CODE_ONE, c.OPT_CODE_TWO, c.OPT_CODE_THREE, c.OPT_CODE_FOUR,
       c.OPT_CODE_FIVE, c.OPT_CODE_SIXE, c.OPT_CODE_SEVEN
FROM tbl_cmn_code c
WHERE CONCAT_WS('|', c.OPT_CODE_ONE, c.OPT_CODE_TWO, c.OPT_CODE_THREE,
                     c.OPT_CODE_FOUR, c.OPT_CODE_FIVE, c.OPT_CODE_SIXE,
                     c.OPT_CODE_SEVEN) REGEXP '[가-힣ㄱ-ㅎㅏ-ㅣ]';


-- =====================================================================
-- 01d. Danh sach ngon ngu dang co (de sinh du cap ten hien thi)
-- =====================================================================
SELECT CODE_ID, CODE_VALUE, CODE_ORDER, USE_FLAG
FROM tbl_cmn_code
WHERE CODE_TYPE = 'LANG'
ORDER BY CODE_ORDER;
