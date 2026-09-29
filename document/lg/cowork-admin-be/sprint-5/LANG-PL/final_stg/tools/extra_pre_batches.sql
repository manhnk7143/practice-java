-- Nguồn: Confluence 'Polish Language Application' (page 1639956330, v4) — khối tbl_v3_menu_mgmt_lang.
-- Các lệnh này đã chạy trên dev 01/09 & 14/09, TRƯỚC 16 lô trong ../fix nên không nằm trong lô nào; tool áp dụng như 'lô 0'.
# API Uwierzytelnianie Key (Deprecated) -> Klucz uwierz. API (Deprecated)
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Klucz uwierz. API (Deprecated)', MENU_DESC = 'Klucz uwierz. API (Deprecated)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE MENU_ID = 'MN030702' AND LANG = 'pl';

# Zewnętrzne API Uwierzytelnianie Key -> Zewn. klucz uwierz. API
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Zewn. klucz uwierz. API', MENU_DESC = 'Zewn. klucz uwierz. API', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE MENU_ID = 'MN030706' AND LANG = 'pl';

# Zugriffsverlauf personenbezogener Informationen -> Zugriffshistorie pers. Daten
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Zugriffshistorie pers. Daten', MENU_DESC = 'Zugriffshistorie pers. Daten', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE MENU_ID = 'MN030902' AND LANG = 'de';

# Ausführungsverlauf des Quartz-Jobs -> Quartz-Job-Verlauf
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Quartz-Job-Verlauf', MENU_DESC = 'Quartz-Job-Verlauf', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE MENU_ID = 'MN030908' AND LANG = 'de';

UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Ogłoszenie', MENU_DESC = 'Ogłoszenie' WHERE MENU_ID = 'MN030401' AND LANG = 'pl';
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Klaster/System', MENU_DESC = 'Klaster/System' WHERE MENU_ID = 'MN030600' AND LANG = 'pl';
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Klaster DB', MENU_DESC = 'Klaster DB' WHERE MENU_ID = 'MN030604' AND LANG = 'pl';
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Konfiguracja systemu', MENU_DESC = 'Konfiguracja systemu' WHERE MENU_ID = 'MN030602' AND LANG = 'pl';
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Rzeczywiste wykorzystanie zasobów', MENU_DESC = 'Rzeczywiste wykorzystanie zasobów' WHERE MENU_ID = 'MN030308' AND LANG = 'pl';
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Uprawnienia', MENU_DESC = 'Uprawnienia' WHERE MENU_ID = 'MN030700' AND LANG = 'pl';
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Uprawnienia', MENU_DESC = 'Uprawnienia' WHERE MENU_ID = 'MN030701' AND LANG = 'pl';
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Historia użycia zbioru danych', MENU_DESC = 'Historia użycia zbioru danych' WHERE MENU_ID = 'MN030905' AND LANG = 'pl';
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Historia wykonywania zadań Quartz', MENU_DESC = 'Historia wykonywania zadań Quartz' WHERE MENU_ID = 'MN030908' AND LANG = 'pl';
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Słownik', MENU_DESC = 'Słownik' WHERE MENU_ID = 'MN030804' AND LANG = 'pl';
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Klaster', MENU_DESC = 'Klaster' WHERE MENU_ID = 'MN030601' AND LANG = 'pl';
UPDATE tbl_v3_menu_mgmt_lang SET MENU_NM = 'Faktyczne użycie zasobów', MENU_DESC = 'Faktyczne użycie zasobów' WHERE MENU_ID = 'MN030308' AND LANG = 'pl';