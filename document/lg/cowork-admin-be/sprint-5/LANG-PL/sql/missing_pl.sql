-- =====================================================================
-- LIET KE BAN GHI THIEU pl (da loai rac) - de review truoc khi va
-- =====================================================================
SET NAMES utf8mb4;

-- M1. tbl_cmn_code_lang: co en + co ban goc, chua co pl
SELECT e.CODE_TYPE, e.CODE_ID,
       c.CODE_VALUE AS value_ko, c.CODE_DESC AS desc_ko,
       e.CODE_VALUE AS value_en, e.CODE_DESC AS desc_en,
       (SELECT GROUP_CONCAT(x.LANG ORDER BY x.LANG)
          FROM tbl_cmn_code_lang x
         WHERE x.CODE_TYPE=e.CODE_TYPE AND x.CODE_ID=e.CODE_ID) AS langs,
       c.USE_FLAG,
       DATE_FORMAT(c.FIRST_REG_TIME,'%Y-%m-%d') AS base_reg
FROM tbl_cmn_code_lang e
JOIN tbl_cmn_code c ON c.CODE_TYPE=e.CODE_TYPE AND c.CODE_ID=e.CODE_ID
WHERE e.LANG='en'
  AND NOT (c.FIRST_REG_USER <> '1000001'                                   -- rac = ten giong test VA khong phai he thong
           AND (e.CODE_TYPE REGEXP '(?i)test|bao|nam|dev|kjy|snl|key_0|haotest|^123$|^0813'
                OR c.CODE_VALUE LIKE '%UNTRANSLATED%' OR c.CODE_VALUE LIKE '[TRANSLATED%'))
  AND NOT EXISTS (SELECT 1 FROM tbl_cmn_code_lang p
                   WHERE p.CODE_TYPE=e.CODE_TYPE AND p.CODE_ID=e.CODE_ID AND p.LANG='pl')
ORDER BY e.CODE_TYPE, c.CODE_ORDER, e.CODE_ID;

-- M2. tbl_dctnr_mgmt: co en + co ko, en khong rong, chua co pl
SELECT e.DCTNR_CODE,
       k.LABLE_NM AS label_ko,
       e.LABLE_NM AS label_en,
       (SELECT GROUP_CONCAT(x.LANG ORDER BY x.LANG)
          FROM tbl_dctnr_mgmt x WHERE x.DCTNR_CODE=e.DCTNR_CODE) AS langs,
       DATE_FORMAT(e.FIRST_REG_TIME,'%Y-%m-%d') AS en_reg
FROM tbl_dctnr_mgmt e
JOIN tbl_dctnr_mgmt k ON k.DCTNR_CODE=e.DCTNR_CODE AND k.LANG='ko'
WHERE e.LANG='en' AND TRIM(e.LABLE_NM) <> ''
  AND NOT EXISTS (SELECT 1 FROM tbl_dctnr_mgmt p
                   WHERE p.DCTNR_CODE=e.DCTNR_CODE AND p.LANG='pl')
ORDER BY e.DCTNR_CODE;


-- =====================================================================
-- M3. XAC MINH LAI "RAC": FIRST_REG_USER = '1000001' la he thong insert -> KHONG phai rac
--     Chi coi la rac khi: ten CODE_TYPE giong test  VA  ban goc do user khac tao
-- =====================================================================
-- M3a. 8 dong toi de nghi bo o missing_pl_review.md - ai tao ban goc?
SELECT c.CODE_TYPE, c.CODE_ID, c.CODE_VALUE AS value_ko,
       c.FIRST_REG_USER AS base_reg_user, DATE_FORMAT(c.FIRST_REG_TIME,'%Y-%m-%d') AS base_reg,
       e.FIRST_REG_USER AS en_reg_user,
       (SELECT GROUP_CONCAT(x.LANG ORDER BY x.LANG) FROM tbl_cmn_code_lang x
         WHERE x.CODE_TYPE=c.CODE_TYPE AND x.CODE_ID=c.CODE_ID) AS langs
FROM tbl_cmn_code c
JOIN tbl_cmn_code_lang e ON e.CODE_TYPE=c.CODE_TYPE AND e.CODE_ID=c.CODE_ID AND e.LANG='en'
WHERE (c.CODE_TYPE, c.CODE_ID) IN (('AERHISTTYPE','nam1'),('awx.check.label','bao-test'),
       ('awx.node.gpu','v2'),('awx.node.gpu','ZZ'),('awx.nodelabel.type','valueA'),
       ('awx.nodelabel.type','valueB'),('awx.nodelabel.type','ZZ'),('QRTZJOPGRP','DEVTEST'))
ORDER BY c.CODE_TYPE, c.CODE_ID;

-- M3b. Toan bo nhom bi bo loc "rac" - phan bo theo nguoi tao ban goc
SELECT c.FIRST_REG_USER AS base_reg_user, CAST(COUNT(*) AS CHAR) AS cnt,
       SUBSTRING(GROUP_CONCAT(DISTINCT c.CODE_TYPE ORDER BY c.CODE_TYPE SEPARATOR ', '), 1, 400) AS code_types
FROM tbl_cmn_code c
JOIN tbl_cmn_code_lang e ON e.CODE_TYPE=c.CODE_TYPE AND e.CODE_ID=c.CODE_ID AND e.LANG='en'
WHERE c.CODE_TYPE REGEXP '(?i)test|bao|nam|dev|kjy|snl|key_0|haotest|^123$|^0813'
   OR c.CODE_VALUE LIKE '%UNTRANSLATED%' OR c.CODE_VALUE LIKE '[TRANSLATED%'
GROUP BY c.FIRST_REG_USER
ORDER BY COUNT(*) DESC;

-- M3c. Ten giong test NHUNG do 1000001 tao -> KHONG phai rac, dua lai vao pham vi
SELECT c.CODE_TYPE, c.CODE_ID, c.CODE_VALUE AS value_ko, e.CODE_VALUE AS value_en,
       DATE_FORMAT(c.FIRST_REG_TIME,'%Y-%m-%d') AS base_reg,
       (SELECT COUNT(*) FROM tbl_cmn_code_lang p
         WHERE p.CODE_TYPE=c.CODE_TYPE AND p.CODE_ID=c.CODE_ID AND p.LANG='pl') AS has_pl
FROM tbl_cmn_code c
JOIN tbl_cmn_code_lang e ON e.CODE_TYPE=c.CODE_TYPE AND e.CODE_ID=c.CODE_ID AND e.LANG='en'
WHERE c.FIRST_REG_USER = '1000001'
  AND (c.CODE_TYPE REGEXP '(?i)test|bao|nam|dev|kjy|snl|key_0|haotest|^123$|^0813'
       OR c.CODE_VALUE LIKE '%UNTRANSLATED%' OR c.CODE_VALUE LIKE '[TRANSLATED%')
ORDER BY c.CODE_TYPE, c.CODE_ID;


-- =====================================================================
-- M4. LENH INSERT VA CAC BAN GHI THIEU pl
-- ---------------------------------------------------------------------
-- - FIRST_REG_USER / LAST_UPD_USER = '1000001' (he thong), *_TIME = NOW()
-- - Chi insert dong CHUA CO (NOT EXISTS) -> chay lai nhieu lan an toan
-- - tbl_cmn_code_lang: INSERT ... SELECT tu tbl_cmn_code de copy DU cac cot chung
--     CODE_TYPE, CODE_ID, OPT_CODE_ONE..SEVEN, INFO_MODI_YN, USE_YN <- USE_FLAG
--   chi CODE_VALUE / CODE_DESC la ban dich pl
-- - Ban dich review tai: ../missing_pl_review.md
-- - Sau khi COMMIT: RESTART APP (tbl_dctnr_mgmt duoc preload cache boi
--   DapDatabaseMessageSource)
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- ---------------------------------------------------------------------
-- M4.1  tbl_cmn_code_lang  (33 dong)
-- ---------------------------------------------------------------------
INSERT INTO tbl_cmn_code_lang
    (CODE_TYPE, CODE_ID, LANG, CODE_VALUE, CODE_DESC,
     OPT_CODE_ONE, OPT_CODE_TWO, OPT_CODE_THREE, OPT_CODE_FOUR,
     OPT_CODE_FIVE, OPT_CODE_SIXE, OPT_CODE_SEVEN,
     USE_YN, INFO_MODI_YN,
     FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME)
SELECT c.CODE_TYPE, c.CODE_ID, 'pl', t.value_pl, t.desc_pl,
       c.OPT_CODE_ONE, c.OPT_CODE_TWO, c.OPT_CODE_THREE, c.OPT_CODE_FOUR,
       c.OPT_CODE_FIVE, c.OPT_CODE_SIXE, c.OPT_CODE_SEVEN,
       c.USE_FLAG, c.INFO_MODI_YN,
       '1000001', NOW(), '1000001', NOW()
FROM (
    SELECT 'ANLYTP'                      AS code_type, 'ZZ'            AS code_id, 'M_Typ analizy'                    AS value_pl, 'M_Typ analizy'                                    AS desc_pl UNION ALL
    SELECT 'ATFT_CODE',                                'ZZ',                       'Typ ATFT',                                    NULL                                                       UNION ALL
    SELECT 'ATFT_CODE',                                'AGENT_GATEWAY',            'Brama MCP',                                   NULL                                                       UNION ALL
    SELECT 'AWXBIZCD',                                 'CA',                       'Wspólny Admin',                               'Kod biznesowy AWX – Wspólny Admin'                        UNION ALL
    SELECT 'AWXBIZCD',                                 'AD',                       'Studio Admin',                                'Kod biznesowy AWX – Studio Admin'                         UNION ALL
    SELECT 'AWXBIZCD',                                 'HB',                       'Hub',                                         'Kod biznesowy AWX – Hub'                                  UNION ALL
    SELECT 'COMP',                                     'DAP',                      'CNS_DAP',                                     NULL                                                       UNION ALL
    SELECT 'dap.node.gpu',                             'ZZ',                       'Dostępność GPU',                              NULL                                                       UNION ALL
    SELECT 'dap.node.gpu',                             'true',                     'Dostępne',                             NULL                                                       UNION ALL
    SELECT 'dap.node.gpu',                             'false',                    'Niedostępne',                         NULL                                                       UNION ALL
    SELECT 'DATAMODALTP',                              '01',                       'Obraz',                                       'Modalność – Obraz'                                        UNION ALL
    SELECT 'DTSVLDTRSN',                               '01',                       'Brak obrazu',                                 'Brak obrazu referencyjnego'                               UNION ALL
    SELECT 'DTSVLDTRSN',                               '02',                       'Plik zerowy',                                 'Plik o rozmiarze 0 bajtów'                                UNION ALL
    SELECT 'DTSVLDTRSN',                               '03',                       'Niezgodność formatu',                         'Niezgodność formatu obrazu'                               UNION ALL
    SELECT 'DTSVLDTRSN',                               '04',                       'Błąd sprawdzania',                            'Błąd systemu podczas sprawdzania'                         UNION ALL
    SELECT 'DTSVLDTTASK',                              '00',                       'W trakcie',                                   'Walidacja w toku'                                         UNION ALL
    SELECT 'DTSVLDTTASK',                              '01',                       'Zaliczono',                                   'Walidacja zakończona pomyślnie'                           UNION ALL
    SELECT 'DTSVLDTTASK',                              '02',                       'Niezaliczono',                                'Walidacja nie powiodła się'                               UNION ALL
    SELECT 'DTSVLDTTASK',                              '03',                       'Błąd',                                        'Błąd zadania walidacji'                                   UNION ALL
    SELECT 'EVENT_ACTION',                             'KEYREQCANCEL',             'Anulowanie żądania klucza',                   'Anulowanie żądania klucza'                                UNION ALL
    SELECT 'GATEWAY_TYPE',                             'ZZ',                       'Typ bramy',                                   NULL                                                       UNION ALL
    SELECT 'GATEWAY_TYPE',                             'LLM',                      'Brama LLM',                                   NULL                                                       UNION ALL
    SELECT 'GATEWAY_TYPE',                             'MCP',                      'Brama MCP',                                   NULL                                                       UNION ALL
    SELECT 'PODPHASE',                                 'ZZ',                       'Faza',                                        'Faza'                                                     UNION ALL
    SELECT 'R_MCP_IDENTITY_HEADER_LEVEL',              'ZZ',                       'Poziom nagłówka tożsamości',                  'Poziom nagłówka tożsamości'                               UNION ALL
    SELECT 'R_MCP_IDENTITY_HEADER_LEVEL',              'OFF',                      'Wył.',                                        'Bez przekazywania tożsamości użytkownika'                 UNION ALL
    SELECT 'R_MCP_IDENTITY_HEADER_LEVEL',              'OPTIONAL',                 'Opcjonalne',                                  'Przekazywanie adresu e-mail, grup, user_id i ról'         UNION ALL
    SELECT 'R_MCP_IDENTITY_HEADER_LEVEL',              'REQUIRED',                 'Wymagane',                                    'Przekazywanie adresu e-mail i grup'                       UNION ALL
    SELECT 'SNL_LABELCHECK',                           'ZZ',                       'Test sprawdzania etykiet (0715)',             'test'                                                     UNION ALL
    SELECT 'SNL_LABELCHECK',                           'TRUE',                     'true check',                                  NULL                                                       UNION ALL
    SELECT 'SUBCATEGORY',                              'BASE_MODEL',               'Model bazowy',                                'Model bazowy'                                             UNION ALL
    SELECT 'SUBCATEGORY',                              'GATEWAY_MAP',              'Mapa bram',                                   'Mapa bram'                                                UNION ALL
    SELECT 'SUBCATEGORY',                              'USER_VOLUME',              'Wolumin użytkownika',                         'Wolumin użytkownika'
) t
JOIN tbl_cmn_code c ON c.CODE_TYPE = t.code_type AND c.CODE_ID = t.code_id
WHERE NOT EXISTS (
    SELECT 1 FROM tbl_cmn_code_lang p
     WHERE p.CODE_TYPE = c.CODE_TYPE AND p.CODE_ID = c.CODE_ID AND p.LANG = 'pl');

-- ---------------------------------------------------------------------
-- M4.2  tbl_dctnr_mgmt  (22 dong; 8 dong awx.builder.multimodal.* da co
--        nguoi insert 14/09 13:02 -> NOT EXISTS tu bo qua, thuc te insert 14)
-- ---------------------------------------------------------------------
INSERT INTO tbl_dctnr_mgmt
    (DCTNR_CODE, LANG, LABLE_NM, FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME)
SELECT t.dctnr_code, 'pl', t.label_pl, '1000001', NOW(), '1000001', NOW()
FROM (
    SELECT 'awx.builder.multimodal.asset.duplicated.name'        AS dctnr_code, 'Ta nazwa pliku jest już używana.' AS label_pl UNION ALL
    SELECT 'awx.builder.multimodal.asset.file.required',                        'Plik jest wymagany.' UNION ALL
    SELECT 'awx.builder.multimodal.asset.frameimage.required',                  'Podczas rejestrowania wideo obraz klatki (frame image) jest wymagany.' UNION ALL
    SELECT 'awx.builder.multimodal.asset.in.use',                               'Nie można usunąć pliku używanego w prompcie.' UNION ALL
    SELECT 'awx.builder.multimodal.asset.not.found',                            'Nie znaleziono pliku.' UNION ALL
    SELECT 'awx.builder.multimodal.asset.required.parameter',                   'Brak wymaganej wartości.' UNION ALL
    SELECT 'awx.builder.multimodal.asset.unsupported.format',                   'Nieobsługiwany format pliku. (jpg, png, mp4, mov, mp3)' UNION ALL
    SELECT 'awx.builder.multimodal.file.exceed.max.size',                       'Plik nie może przekraczać 5 MB.' UNION ALL
    SELECT 'awx.builder.multimodal.file.not.found',                             'Nie znaleziono przesłanego pliku.' UNION ALL
    SELECT 'awx.builder.multimodal.file.type.mismatch',                         'Plik można zastąpić tylko plikiem tego samego typu.' UNION ALL
    SELECT 'awx.hub.agentcatalog.error.card.invalid',                           'Karta agenta jest niedostępna lub nieprawidłowa.' UNION ALL
    SELECT 'awx.hub.agentcatalog.error.endpoint.alreadyRegistered',             'Ten endpoint jest już zarejestrowany w katalogu.' UNION ALL
    SELECT 'awx.hub.agentcatalog.error.endpoint.cluster.mismatch',              'Endpoint należy do innego klastra/projektu niż katalog.' UNION ALL
    SELECT 'awx.hub.agentcatalog.error.name.exists',                            'Katalog o tej nazwie już istnieje.' UNION ALL
    SELECT 'awx.hub.agentcatalog.error.notfound',                               'Nie znaleziono katalogu agentów.' UNION ALL
    SELECT 'awx.hub.agentcatalog.error.phase.invalid',                          'Operacja jest niedozwolona w bieżącym stanie katalogu/rejestracji.' UNION ALL
    SELECT 'configdesc.system.default.language',                                'Domyślny język systemu dla kraju instalacji. Tylko do odczytu.' UNION ALL
    SELECT 'err.theme.oneThemeMustBeEnabled',                                   'Co najmniej jeden motyw musi być włączony.' UNION ALL
    SELECT 'msg.dataset.cancel.deploy.partial',                                 'Anulowanie wdrożenia zakończone. Niektórych zasobów nie można było anulować z powodu braku uprawnień.' UNION ALL
    SELECT 'msg.dataset.delete.partial',                                        'Usuwanie zakończone. Niektórych zasobów nie można było usunąć z powodu braku uprawnień.' UNION ALL
    SELECT 'msg.dataset.deploy.partial',                                        'Wdrożenie zakończone pomyślnie. Niektórych zasobów nie można było wdrożyć z powodu braku uprawnień.' UNION ALL
    SELECT 'msg.dataset.operation.partial',                                     'Operacja zakończona. Niektórych zasobów nie można było przetworzyć z powodu braku uprawnień.'
) t
WHERE EXISTS (SELECT 1 FROM tbl_dctnr_mgmt e WHERE e.DCTNR_CODE = t.dctnr_code AND e.LANG = 'en')
  AND NOT EXISTS (
    SELECT 1 FROM tbl_dctnr_mgmt p
     WHERE p.DCTNR_CODE = t.dctnr_code AND p.LANG = 'pl');

-- ---------------------------------------------------------------------
-- M4.3  Kiem tra truoc khi COMMIT  (dry-run 14/09 13:05: cmn = 33, dct = 14)
-- ---------------------------------------------------------------------
SELECT 'cmn' AS tbl, COUNT(*) AS inserted
  FROM tbl_cmn_code_lang WHERE LANG='pl' AND FIRST_REG_USER='1000001' AND FIRST_REG_TIME >= NOW() - INTERVAL 5 MINUTE
UNION ALL
SELECT 'dct', COUNT(*)
  FROM tbl_dctnr_mgmt WHERE LANG='pl' AND FIRST_REG_USER='1000001' AND FIRST_REG_TIME >= NOW() - INTERVAL 5 MINUTE;

-- COMMIT;
-- ROLLBACK;
