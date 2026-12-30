//COPYTS   JOB (@ACCT@),'FULL IMAGE COPY',
//             CLASS=@CLASS@,MSGCLASS=@MSGCLASS@,
//             MSGLEVEL=(1,1),NOTIFY=&SYSUID
//* TEMPLATE: replace all @...@ tokens before submission.
//* Not executed or certified on z/OS. Use a private test library.
//PROCS    JCLLIB ORDER=@UTILPROCS@
//UTIL     EXEC DSNUPROC,
//             SYSTEM=@SSID@,
//             LIB='@DB2LOAD@'
//SYSCOPY  DD DSN=@COPYDSN@,DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,SPACE=(CYL,(10,10),RLSE)
//SYSIN    DD *
  COPY TABLESPACE @DBNAME@.@TSNAME@
       FULL YES
       SHRLEVEL REFERENCE
       COPYDDN(SYSCOPY)
/*
