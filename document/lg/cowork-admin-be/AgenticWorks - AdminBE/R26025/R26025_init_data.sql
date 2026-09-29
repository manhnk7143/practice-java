-- ============================================================================
-- R26025 - GPU Virtualization Setting - Initial Common Code Data
-- ============================================================================
-- Source: DAP MLDL Wiki "[New] Added GPU virtualization settings feature"
-- Author: (generated for AWX porting)
-- ----------------------------------------------------------------------------
-- Column order in tbl_cmn_code:
--   CODE_TYPE, CODE_ID, CODE_VALUE, CODE_ORDER, CODE_DESC,
--   UPPER_CODE_TYPE, UPPER_CODE_ID,
--   opt_code_one, opt_code_two, opt_code_three, opt_code_four,
--   opt_code_five, opt_code_six, opt_code_seven,
--   USE_FLAG, INFO_MODLYN, DISPLAY_YN, PLATFORM_CODE,
--   FIRST_REG_USER, FIRST_REG_TIME, LAST_UPD_USER, LAST_UPD_TIME
-- ============================================================================


-- ----------------------------------------------------------------------------
-- 1. PROFILE_TYPE_CD (GPUPROFILETP)
-- ----------------------------------------------------------------------------
INSERT INTO `tbl_cmn_code` VALUES ('GPUPROFILETP', 'MIG', 'MIG', 1, 'MIG', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('GPUPROFILETP', 'TS', 'Time-Slicing', 2, 'Time-Slicing', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('GPUPROFILETP', 'ZZ', 'GPU Profile Type', 0, 'GPU Profile Type', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());


-- ----------------------------------------------------------------------------
-- 2. GPU_PRODUCT_CD (GPUPRODUCT)
--    opt_code_one = GPU Memory (GB)
-- ----------------------------------------------------------------------------
INSERT INTO `tbl_cmn_code` VALUES ('GPUPRODUCT', 'GPUPRODUCT001', 'A100_40GB', 1, 'A100_40GB', NULL, NULL, '40', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('GPUPRODUCT', 'GPUPRODUCT002', 'A100_80GB', 2, 'A100_80GB', NULL, NULL, '80', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('GPUPRODUCT', 'GPUPRODUCT003', 'A800_40GB', 3, 'A800_40GB', NULL, NULL, '40', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('GPUPRODUCT', 'GPUPRODUCT004', 'A800_80GB', 4, 'A800_80GB', NULL, NULL, '80', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('GPUPRODUCT', 'GPUPRODUCT005', 'A30_24GB', 5, 'A30_24GB', NULL, NULL, '24', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('GPUPRODUCT', 'GPUPRODUCT006', 'H200_141GB', 6, 'H200_141GB', NULL, NULL, '141', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('GPUPRODUCT', 'GPUPRODUCT007', 'H100_80GB', 7, 'H100_80GB', NULL, NULL, '80', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('GPUPRODUCT', 'GPUPRODUCT008', 'H100_94GB', 8, 'H100_94GB', NULL, NULL, '94', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('GPUPRODUCT', 'GPUPRODUCT009', 'H100_96GB', 9, 'H100_96GB', NULL, NULL, '96', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('GPUPRODUCT', 'GPUPRODUCT010', 'B200_180GB', 10, 'B200_180GB', NULL, NULL, '180', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('GPUPRODUCT', 'ZZ', 'GPU Product Type', 0, 'GPU Product Type', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());


-- ----------------------------------------------------------------------------
-- 3. MIG_DEVICES_TYPE_CD (MIGDEVICESTP)
-- ----------------------------------------------------------------------------
INSERT INTO `tbl_cmn_code` VALUES ('MIGDEVICESTP', 'ALL', 'Batch settings for all GPUs', 1, 'Batch settings for all GPUs', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGDEVICESTP', 'INDIVIDUAL', 'Individual GPU Device Settings', 2, 'Individual GPU Device Settings', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGDEVICESTP', 'ZZ', 'MIG Device setting unit', 0, 'MIG Device setting unit', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());


-- ----------------------------------------------------------------------------
-- 4. TS_MIG_STRATEGY_CD (TSMIGSTR)
--    Note: only NONE is used by UI; SINGLE/MIXED kept for schema completeness
-- ----------------------------------------------------------------------------
INSERT INTO `tbl_cmn_code` VALUES ('TSMIGSTR', 'NONE', 'none', 1, 'none', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('TSMIGSTR', 'SINGLE', 'single', 2, 'single', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('TSMIGSTR', 'MIXED', 'mixed', 3, 'mixed', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('TSMIGSTR', 'ZZ', 'Time-Slicing MIG Strategy', 0, 'Time-Slicing MIG Strategy', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());


-- ----------------------------------------------------------------------------
-- 5. MIG_PROFILE_CD (MIGPROFILE)
--    UPPER_CODE_TYPE = GPUPRODUCT, UPPER_CODE_ID = GPUPRODUCTxxx (per product)
--    opt_code_one   = MAX MIG Devices (max count per slice type)
-- ----------------------------------------------------------------------------

-- 5.1. A100_40GB (GPUPRODUCT001)
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00101', '1g.5gb', 101, '1g.5gb', 'GPUPRODUCT', 'GPUPRODUCT001', '7', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00102', '1g.10gb', 102, '1g.10gb', 'GPUPRODUCT', 'GPUPRODUCT001', '4', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00103', '2g.10gb', 103, '2g.10gb', 'GPUPRODUCT', 'GPUPRODUCT001', '3', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00104', '3g.20gb', 104, '3g.20gb', 'GPUPRODUCT', 'GPUPRODUCT001', '2', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00105', '4g.20gb', 105, '4g.20gb', 'GPUPRODUCT', 'GPUPRODUCT001', '1', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00106', '7g.40gb', 106, '7g.40gb', 'GPUPRODUCT', 'GPUPRODUCT001', '1', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());

-- 5.2. A100_80GB (GPUPRODUCT002)
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00201', '1g.10gb', 201, '1g.10gb', 'GPUPRODUCT', 'GPUPRODUCT002', '7', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00202', '1g.20gb', 202, '1g.20gb', 'GPUPRODUCT', 'GPUPRODUCT002', '4', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00203', '2g.20gb', 203, '2g.20gb', 'GPUPRODUCT', 'GPUPRODUCT002', '3', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00204', '3g.40gb', 204, '3g.40gb', 'GPUPRODUCT', 'GPUPRODUCT002', '2', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00205', '4g.40gb', 205, '4g.40gb', 'GPUPRODUCT', 'GPUPRODUCT002', '1', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00206', '7g.80gb', 206, '7g.80gb', 'GPUPRODUCT', 'GPUPRODUCT002', '1', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());

-- 5.3. A800_40GB (GPUPRODUCT003)
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00301', '1g.5gb', 301, '1g.5gb', 'GPUPRODUCT', 'GPUPRODUCT003', '7', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00302', '1g.10gb', 302, '1g.10gb', 'GPUPRODUCT', 'GPUPRODUCT003', '4', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00303', '2g.10gb', 303, '2g.10gb', 'GPUPRODUCT', 'GPUPRODUCT003', '3', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00304', '3g.20gb', 304, '3g.20gb', 'GPUPRODUCT', 'GPUPRODUCT003', '2', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00305', '4g.20gb', 305, '4g.20gb', 'GPUPRODUCT', 'GPUPRODUCT003', '1', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00306', '7g.40gb', 306, '7g.40gb', 'GPUPRODUCT', 'GPUPRODUCT003', '1', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());

-- 5.4. A800_80GB (GPUPRODUCT004)
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00401', '1g.10gb', 401, '1g.10gb', 'GPUPRODUCT', 'GPUPRODUCT004', '7', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00402', '1g.20gb', 402, '1g.20gb', 'GPUPRODUCT', 'GPUPRODUCT004', '4', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00403', '2g.20gb', 403, '2g.20gb', 'GPUPRODUCT', 'GPUPRODUCT004', '3', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00404', '3g.40gb', 404, '3g.40gb', 'GPUPRODUCT', 'GPUPRODUCT004', '2', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00405', '4g.40gb', 405, '4g.40gb', 'GPUPRODUCT', 'GPUPRODUCT004', '1', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00406', '7g.80gb', 406, '7g.80gb', 'GPUPRODUCT', 'GPUPRODUCT004', '1', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());

-- 5.5. A30_24GB (GPUPRODUCT005)
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00501', '1g.6gb', 501, '1g.6gb', 'GPUPRODUCT', 'GPUPRODUCT005', '4', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00502', '2g.12gb', 502, '2g.12gb', 'GPUPRODUCT', 'GPUPRODUCT005', '2', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00503', '4g.24gb', 503, '4g.24gb', 'GPUPRODUCT', 'GPUPRODUCT005', '1', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());

-- 5.6. H200_141GB (GPUPRODUCT006)
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00601', '1g.18gb', 601, '1g.18gb', 'GPUPRODUCT', 'GPUPRODUCT006', '7', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00602', '1g.35gb', 602, '1g.35gb', 'GPUPRODUCT', 'GPUPRODUCT006', '4', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00603', '2g.35gb', 603, '2g.35gb', 'GPUPRODUCT', 'GPUPRODUCT006', '3', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00604', '3g.71gb', 604, '3g.71gb', 'GPUPRODUCT', 'GPUPRODUCT006', '2', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00605', '4g.71gb', 605, '4g.71gb', 'GPUPRODUCT', 'GPUPRODUCT006', '1', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00606', '7g.141gb', 606, '7g.141gb', 'GPUPRODUCT', 'GPUPRODUCT006', '1', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());

-- 5.7. H100_80GB (GPUPRODUCT007)
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00701', '1g.10gb', 701, '1g.10gb', 'GPUPRODUCT', 'GPUPRODUCT007', '7', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00702', '1g.20gb', 702, '1g.20gb', 'GPUPRODUCT', 'GPUPRODUCT007', '4', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00703', '2g.20gb', 703, '2g.20gb', 'GPUPRODUCT', 'GPUPRODUCT007', '3', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00704', '3g.40gb', 704, '3g.40gb', 'GPUPRODUCT', 'GPUPRODUCT007', '2', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00705', '4g.40gb', 705, '4g.40gb', 'GPUPRODUCT', 'GPUPRODUCT007', '1', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00706', '7g.80gb', 706, '7g.80gb', 'GPUPRODUCT', 'GPUPRODUCT007', '1', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());

-- 5.8. H100_94GB (GPUPRODUCT008)
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00801', '1g.12gb', 801, '1g.12gb', 'GPUPRODUCT', 'GPUPRODUCT008', '7', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00802', '1g.24gb', 802, '1g.24gb', 'GPUPRODUCT', 'GPUPRODUCT008', '4', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00803', '2g.24gb', 803, '2g.24gb', 'GPUPRODUCT', 'GPUPRODUCT008', '3', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00804', '3g.47gb', 804, '3g.47gb', 'GPUPRODUCT', 'GPUPRODUCT008', '2', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00805', '4g.47gb', 805, '4g.47gb', 'GPUPRODUCT', 'GPUPRODUCT008', '1', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00806', '7g.94gb', 806, '7g.94gb', 'GPUPRODUCT', 'GPUPRODUCT008', '1', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());

-- 5.9. H100_96GB (GPUPRODUCT009) — source only defines 3 slice profiles
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00901', '1g.12gb', 901, '1g.12gb', 'GPUPRODUCT', 'GPUPRODUCT009', '7', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00902', '1g.24gb', 902, '1g.24gb', 'GPUPRODUCT', 'GPUPRODUCT009', '4', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE00903', '2g.24gb', 903, '2g.24gb', 'GPUPRODUCT', 'GPUPRODUCT009', '3', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());

-- 5.10. B200_180GB (GPUPRODUCT010)
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE01001', '1g.23gb', 1001, '1g.23gb', 'GPUPRODUCT', 'GPUPRODUCT010', '7', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE01002', '1g.45gb', 1002, '1g.45gb', 'GPUPRODUCT', 'GPUPRODUCT010', '4', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE01003', '2g.45gb', 1003, '2g.45gb', 'GPUPRODUCT', 'GPUPRODUCT010', '3', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE01004', '3g.90gb', 1004, '3g.90gb', 'GPUPRODUCT', 'GPUPRODUCT010', '2', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE01005', '4g.90gb', 1005, '4g.90gb', 'GPUPRODUCT', 'GPUPRODUCT010', '1', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'MIGPROFILE01006', '7g.180gb', 1006, '7g.180gb', 'GPUPRODUCT', 'GPUPRODUCT010', '1', NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());

-- 5.11. MIGPROFILE header (ZZ)
INSERT INTO `tbl_cmn_code` VALUES ('MIGPROFILE', 'ZZ', 'MIG Profile Name', 0, 'MIG Profile Name', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'Y', 'Y', 'Y', 'ALL', '1000001', NOW(), '1000001', NOW());


-- ============================================================================
-- 6. tbl_cmn_code_lang — Multilingual labels (KO + EN)
--    Follows the CODE_TYPE + CODE_ID + LANG_CD pattern
-- ----------------------------------------------------------------------------
-- NOTE: LANG_CD column name assumed as `LANG_CD` — verify with AWX schema
--       (source doc shows 'in' which appears to be an English abbreviation)
-- ============================================================================

-- 6.1. GPUPROFILETP
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPROFILETP', 'MIG', 'en', 'MIG', 'MIG', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPROFILETP', 'MIG', 'ko', 'MIG', 'MIG', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPROFILETP', 'TS', 'en', 'Time-Slicing', 'Time-Slicing', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPROFILETP', 'TS', 'ko', 'Time-Slicing', 'Time-Slicing', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPROFILETP', 'ZZ', 'en', 'GPU Profile Type', 'GPU Profile Type', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPROFILETP', 'ZZ', 'ko', 'GPU 프로필 유형', 'GPU 프로필 유형', '1000001', NOW(), '1000001', NOW());

-- 6.2. GPUPRODUCT (GPU model names left as-is across languages)
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT001', 'en', 'A100_40GB', 'A100_40GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT001', 'ko', 'A100_40GB', 'A100_40GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT002', 'en', 'A100_80GB', 'A100_80GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT002', 'ko', 'A100_80GB', 'A100_80GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT003', 'en', 'A800_40GB', 'A800_40GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT003', 'ko', 'A800_40GB', 'A800_40GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT004', 'en', 'A800_80GB', 'A800_80GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT004', 'ko', 'A800_80GB', 'A800_80GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT005', 'en', 'A30_24GB', 'A30_24GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT005', 'ko', 'A30_24GB', 'A30_24GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT006', 'en', 'H200_141GB', 'H200_141GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT006', 'ko', 'H200_141GB', 'H200_141GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT007', 'en', 'H100_80GB', 'H100_80GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT007', 'ko', 'H100_80GB', 'H100_80GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT008', 'en', 'H100_94GB', 'H100_94GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT008', 'ko', 'H100_94GB', 'H100_94GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT009', 'en', 'H100_96GB', 'H100_96GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT009', 'ko', 'H100_96GB', 'H100_96GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT010', 'en', 'B200_180GB', 'B200_180GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'GPUPRODUCT010', 'ko', 'B200_180GB', 'B200_180GB', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'ZZ', 'en', 'GPU Product Type', 'GPU Product Type', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('GPUPRODUCT', 'ZZ', 'ko', 'GPU 제품 유형', 'GPU 제품 유형', '1000001', NOW(), '1000001', NOW());

-- 6.3. MIGDEVICESTP
INSERT INTO `tbl_cmn_code_lang` VALUES ('MIGDEVICESTP', 'ALL', 'en', 'Global GPU Settings', 'Global GPU Settings', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('MIGDEVICESTP', 'ALL', 'ko', '전체 GPU 설정', '전체 GPU 설정', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('MIGDEVICESTP', 'INDIVIDUAL', 'en', 'Individual GPU Settings', 'Individual GPU Settings', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('MIGDEVICESTP', 'INDIVIDUAL', 'ko', '개별 GPU 설정', '개별 GPU 설정', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('MIGDEVICESTP', 'ZZ', 'en', 'MIG Device Settings', 'MIG Device Settings', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('MIGDEVICESTP', 'ZZ', 'ko', 'MIG 디바이스 설정', 'MIG 디바이스 설정', '1000001', NOW(), '1000001', NOW());

-- 6.4. TSMIGSTR
INSERT INTO `tbl_cmn_code_lang` VALUES ('TSMIGSTR', 'NONE', 'en', 'none', 'none', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('TSMIGSTR', 'NONE', 'ko', 'none', 'none', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('TSMIGSTR', 'SINGLE', 'en', 'single', 'single', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('TSMIGSTR', 'SINGLE', 'ko', 'single', 'single', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('TSMIGSTR', 'MIXED', 'en', 'mixed', 'mixed', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('TSMIGSTR', 'MIXED', 'ko', 'mixed', 'mixed', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('TSMIGSTR', 'ZZ', 'en', 'Time-Slicing MIG Strategy', 'Time-Slicing MIG Strategy', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('TSMIGSTR', 'ZZ', 'ko', 'Time-Slicing MIG 전략', 'Time-Slicing MIG 전략', '1000001', NOW(), '1000001', NOW());

-- 6.5. MIGPROFILE header only (slice names like "1g.5gb" are technical labels — kept unchanged across languages; add per-code lang if UI requires)
INSERT INTO `tbl_cmn_code_lang` VALUES ('MIGPROFILE', 'ZZ', 'en', 'MIG Profile Name', 'MIG Profile Name', '1000001', NOW(), '1000001', NOW());
INSERT INTO `tbl_cmn_code_lang` VALUES ('MIGPROFILE', 'ZZ', 'ko', 'MIG 프로필 이름', 'MIG 프로필 이름', '1000001', NOW(), '1000001', NOW());


-- ============================================================================
-- End of R26025 initial data
-- Total rows: tbl_cmn_code = 76, tbl_cmn_code_lang = 50 (adjust if per-slice
-- MIGPROFILE lang rows are needed)
-- ============================================================================
