-- MoniBank Modern | Db2 12 for z/OS | fresh installation only
-- Adapt the storage group and buffer pools to the target subsystem.
CREATE DATABASE MBANK
  STOGROUP SYSDEFLT
  BUFFERPOOL BP2
  INDEXBP BP3
  CCSID UNICODE;

COMMIT;
