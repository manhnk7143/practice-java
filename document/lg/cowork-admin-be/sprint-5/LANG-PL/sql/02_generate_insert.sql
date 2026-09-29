-- =====================================================================
-- 02. SINH CAU INSERT VAO tbl_cmn_code_lang CHO LANG='pl'
-- ---------------------------------------------------------------------
-- Doi chieu cot giua 2 bang:
--
--   CO O CA HAI BANG -> PHAI insert sang tbl_cmn_code_lang:
--     CODE_TYPE, CODE_ID, CODE_VALUE, CODE_DESC,
--     OPT_CODE_ONE, OPT_CODE_TWO, OPT_CODE_THREE, OPT_CODE_FOUR,
--     OPT_CODE_FIVE, OPT_CODE_SIXE, OPT_CODE_SEVEN,
--     INFO_MODI_YN, FIRST_REG_USER/TIME, LAST_UPD_USER/TIME
--
--   DOI TEN:  tbl_cmn_code.USE_FLAG  ->  tbl_cmn_code_lang.USE_YN
--
--   CHI CO O tbl_cmn_code (KHONG insert sang lang):
--     CODE_ORDER, UPPER_CODE_TYPE, UPPER_CODE_ID, PLATFORM_CODE, DISPLAY_YN
--
--   CHI CO O tbl_cmn_code_lang:  LANG
-- =====================================================================

SET NAMES utf8mb4;


-- =====================================================================
-- CACH A (khuyen dung) - INSERT ... SELECT
-- Copy tu dong TOAN BO cot dung chung, khong the sot cot, khong can escape.
-- Text luc nay van la tieng Han -> chay tiep file 03 de update ban dich.
-- Chay ca 2 file trong CUNG 1 transaction.
-- =====================================================================

START TRANSACTION;

INSERT INTO tbl_cmn_code_lang
    (CODE_TYPE, CODE_ID, LANG,
     CODE_VALUE, CODE_DESC,
     OPT_CODE_ONE, OPT_CODE_TWO, OPT_CODE_THREE, OPT_CODE_FOUR,
     OPT_CODE_FIVE, OPT_CODE_SIXE, OPT_CODE_SEVEN,
     USE_YN, INFO_MODI_YN,
     FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME)
SELECT
     c.CODE_TYPE, c.CODE_ID, 'pl',
     c.CODE_VALUE, c.CODE_DESC,
     c.OPT_CODE_ONE, c.OPT_CODE_TWO, c.OPT_CODE_THREE, c.OPT_CODE_FOUR,
     c.OPT_CODE_FIVE, c.OPT_CODE_SIXE, c.OPT_CODE_SEVEN,
     c.USE_FLAG,            -- USE_FLAG -> USE_YN
     c.INFO_MODI_YN,
     'SYSTEM', NOW(3), 'SYSTEM', NOW(3)
FROM tbl_cmn_code c
WHERE EXISTS (                                      -- R1: da co ban dich ngon ngu khac
        SELECT 1 FROM tbl_cmn_code_lang l
         WHERE l.CODE_TYPE = c.CODE_TYPE
           AND l.CODE_ID   = c.CODE_ID)
  AND NOT EXISTS (                                  -- R2: chua co pl
        SELECT 1 FROM tbl_cmn_code_lang p
         WHERE p.CODE_TYPE = c.CODE_TYPE
           AND p.CODE_ID   = c.CODE_ID
           AND p.LANG      = 'pl');

-- >>> Chay tiep 03_update_translation_pl.sql o day, roi moi COMMIT <<<
-- COMMIT;
-- ROLLBACK;


-- =====================================================================
-- CACH B - SINH SAN CAU INSERT DAY DU (neu can file .sql tinh de review/ban giao)
-- ---------------------------------------------------------------------
-- Chay query duoi, export cot `stmt` ra file .sql, thay text KO bang ban dich PL.
-- QUOTE() tu dong escape dau nhay va tra ve NULL (khong quote) cho gia tri NULL.
-- =====================================================================

SELECT CONCAT(
  'INSERT INTO tbl_cmn_code_lang (CODE_TYPE,CODE_ID,LANG,CODE_VALUE,CODE_DESC,',
  'OPT_CODE_ONE,OPT_CODE_TWO,OPT_CODE_THREE,OPT_CODE_FOUR,OPT_CODE_FIVE,',
  'OPT_CODE_SIXE,OPT_CODE_SEVEN,USE_YN,INFO_MODI_YN,',
  'FIRST_REG_USER,FIRST_REG_TIME,LAST_UPD_USER,LAST_UPD_TIME) VALUES (',
  QUOTE(c.CODE_TYPE), ',', QUOTE(c.CODE_ID), ',''pl'',',
  QUOTE(c.CODE_VALUE), ',',          -- <<< THAY BANG BAN DICH PL
  QUOTE(c.CODE_DESC),  ',',          -- <<< THAY BANG BAN DICH PL
  QUOTE(c.OPT_CODE_ONE),   ',', QUOTE(c.OPT_CODE_TWO),   ',',
  QUOTE(c.OPT_CODE_THREE), ',', QUOTE(c.OPT_CODE_FOUR),  ',',
  QUOTE(c.OPT_CODE_FIVE),  ',', QUOTE(c.OPT_CODE_SIXE),  ',',
  QUOTE(c.OPT_CODE_SEVEN), ',',
  QUOTE(c.USE_FLAG), ',', QUOTE(c.INFO_MODI_YN), ',',
  '''SYSTEM'',NOW(3),''SYSTEM'',NOW(3))',
  ' ON DUPLICATE KEY UPDATE CODE_VALUE=VALUES(CODE_VALUE),',
  'CODE_DESC=VALUES(CODE_DESC),LAST_UPD_USER=''SYSTEM'',LAST_UPD_TIME=NOW(3);'
) AS stmt
FROM tbl_cmn_code c
WHERE EXISTS (
        SELECT 1 FROM tbl_cmn_code_lang l
         WHERE l.CODE_TYPE = c.CODE_TYPE AND l.CODE_ID = c.CODE_ID)
  AND NOT EXISTS (
        SELECT 1 FROM tbl_cmn_code_lang p
         WHERE p.CODE_TYPE = c.CODE_TYPE AND p.CODE_ID = c.CODE_ID
           AND p.LANG = 'pl')
ORDER BY c.CODE_TYPE, c.CODE_ORDER, c.CODE_ID;
