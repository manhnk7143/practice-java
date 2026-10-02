-- R26038: tbl_notice_comp_rel (Notice <-> Company), following the requirement ERD.

-- 1. Create table (with primary key)
CREATE TABLE `tbl_notice_comp_rel` (
  `NOTICE_ID` varchar(64)  NOT NULL COMMENT 'Notice ID',
  `COMP_CD`   varchar(128) NOT NULL COMMENT 'Company code (tbl_cmn_code.CODE_ID, CODE_TYPE=COMP)',
  PRIMARY KEY (`NOTICE_ID`, `COMP_CD`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='Notice company mapping';

-- 2. Index (find notices by company)
CREATE INDEX `IDX_NOTICE_COMP_REL_COMP_CD` ON `tbl_notice_comp_rel` (`COMP_CD`);

-- 3. Foreign key (per ERD)
ALTER TABLE `tbl_notice_comp_rel`
  ADD CONSTRAINT `FK_NOTICE_COMP_REL_NOTICE`
  FOREIGN KEY (`NOTICE_ID`) REFERENCES `tbl_notice_mgmt` (`NOTICE_ID`);
