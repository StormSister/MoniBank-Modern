//RUNSTATS JOB (@ACCT@),'COLLECT STATISTICS',
//             CLASS=@CLASS@,MSGCLASS=@MSGCLASS@,
//             MSGLEVEL=(1,1),NOTIFY=&SYSUID
//* TEMPLATE: replace all @...@ tokens before submission.
//* Not executed or certified on z/OS. Use a private test library.
//PROCS    JCLLIB ORDER=@UTILPROCS@
//UTIL     EXEC DSNUPROC,
//             SYSTEM=@SSID@,
//             LIB='@DB2LOAD@'
//SYSIN    DD *
  RUNSTATS TABLESPACE @DBNAME@.@TSNAME@
           TABLE(ALL)
           INDEX(ALL)
           SHRLEVEL CHANGE
           UPDATE ALL
/*
