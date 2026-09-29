-- Rollback cluster property ENV_SYSAUTH_INFER (R26034 / SVBPP049-2954)
-- Ly do: khong can rang buoc Header Key theo cluster property nua, remove hoan toan.
-- Chay tren tung DB tuong ung (vd: awx_portal). Kiem tra lai row bi anh huong truoc khi chay o production.

-- 1. Xoa gia tri property da set cho tung cluster
DELETE FROM tae_cluster_property
WHERE INFO_ITEM_TYPE = 'ENV_SYSAUTH_INFER';

-- 2. Xoa common code (dropdown/definition cua property trong man Cluster Properties)
DELETE FROM tbl_cmn_code
WHERE CODE_TYPE = 'CLSPRTKEY'
  AND CODE_ID = 'ENV_SYSAUTH_INFER';

-- 3. Xoa message/dictionary text cua error code awx.admin.authTypeNotAllowed (moi ngon ngu)
DELETE FROM tbl_dctnr_mgmt
WHERE DCTNR_CODE = 'awx.admin.authTypeNotAllowed';
