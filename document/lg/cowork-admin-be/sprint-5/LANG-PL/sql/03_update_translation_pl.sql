-- =====================================================================
-- 03. BAN DICH KO -> PL
-- ---------------------------------------------------------------------
-- TRANG THAI: CHUA CO DU LIEU. File nay se duoc sinh day du sau khi co
-- ket qua export cua 01_extract_source.sql.
--
-- Chay NGAY SAU 02_generate_insert.sql (cach A), trong cung transaction.
-- Luc do cac dong LANG='pl' da ton tai voi text tieng Han, file nay chi
-- ghi de phan text da dich. Moi cot khac (OPT_CODE_*, USE_YN,
-- INFO_MODI_YN...) da duoc copy dung o buoc 02, khong dong toi nua.
-- =====================================================================

SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- DINH DANG MOI DONG (1 dong / 1 common code)
-- ---------------------------------------------------------------------
-- UPDATE tbl_cmn_code_lang
--    SET CODE_VALUE    = '<ban dich PL>',
--        CODE_DESC     = '<ban dich PL>',
--        LAST_UPD_USER = 'SYSTEM',
--        LAST_UPD_TIME = NOW(3)
--  WHERE CODE_TYPE = '<TYPE>' AND CODE_ID = '<ID>' AND LANG = 'pl';
--
-- Neu ket qua 01c cho thay OPT_CODE_* la text hien thi (khac nhau giua
-- ko va en) thi bo sung them vao SET:
--        OPT_CODE_ONE = '<ban dich PL>', ...
-- ---------------------------------------------------------------------


-- =====================================================================
-- VI DU DINH DANG (khong phai du lieu that - chi minh hoa)
-- =====================================================================
-- UPDATE tbl_cmn_code_lang
--    SET CODE_VALUE = 'Status użycia', CODE_DESC = NULL,
--        LAST_UPD_USER = 'SYSTEM', LAST_UPD_TIME = NOW(3)
--  WHERE CODE_TYPE = 'USEYN' AND CODE_ID = 'ZZ' AND LANG = 'pl';


-- =====================================================================
-- NHOM CODE_TYPE='LANG' - DUNG DUNG ENDONYM DUOI DAY,
-- KHONG dich nghia den tu 한국어 / 영어 / 일본어 / 독일어
-- =====================================================================
UPDATE tbl_cmn_code_lang SET CODE_VALUE='koreański', LAST_UPD_USER='SYSTEM', LAST_UPD_TIME=NOW(3)
 WHERE CODE_TYPE='LANG' AND CODE_ID='ko' AND LANG='pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE='angielski', LAST_UPD_USER='SYSTEM', LAST_UPD_TIME=NOW(3)
 WHERE CODE_TYPE='LANG' AND CODE_ID='en' AND LANG='pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE='japoński',  LAST_UPD_USER='SYSTEM', LAST_UPD_TIME=NOW(3)
 WHERE CODE_TYPE='LANG' AND CODE_ID='ja' AND LANG='pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE='niemiecki', LAST_UPD_USER='SYSTEM', LAST_UPD_TIME=NOW(3)
 WHERE CODE_TYPE='LANG' AND CODE_ID='de' AND LANG='pl';


-- =====================================================================
-- <<< PHAN CHINH: cac cau UPDATE con lai se duoc sinh o day >>>
-- =====================================================================
