-- MoniBank Modern | Db2 12 for z/OS | fresh installation only
-- Read-only. Existing objects indicate a collision: STOP and investigate.
SELECT NAME, ENCODING_SCHEME, STGROUP, BPOOL, INDEXBP
FROM SYSIBM.SYSDATABASE
WHERE NAME = 'MBANK';

SELECT NAME, TYPE, DBNAME, TSNAME
FROM SYSIBM.SYSTABLES
WHERE CREATOR = 'MBANK';

SELECT NAME, SEQTYPE
FROM SYSIBM.SYSSEQUENCES
WHERE SCHEMA = 'MBANK';

SELECT NAME
FROM SYSIBM.SYSSTOGROUP
WHERE NAME IN ('SYSDEFLT', 'DSN8G120');

-- Confirm BP2 and BP3 are active 4 KB buffer pools using
-- the authorized Db2 command interface. See README.md.
