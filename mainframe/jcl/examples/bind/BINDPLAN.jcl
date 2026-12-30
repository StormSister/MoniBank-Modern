//BINDPLAN JOB (@ACCT@),'BIND PLAN',
//             CLASS=@CLASS@,MSGCLASS=@MSGCLASS@,
//             MSGLEVEL=(1,1),NOTIFY=&SYSUID
//* TEMPLATE: replace all @...@ tokens before submission.
//* Not executed or certified on z/OS. Use a private test library.
//BIND     EXEC PGM=IKJEFT01,DYNAMNBR=20
//STEPLIB  DD DISP=SHR,DSN=@DB2EXIT@
//         DD DISP=SHR,DSN=@DB2LOAD@
//SYSTSPRT DD SYSOUT=*
//SYSPRINT DD SYSOUT=*
//SYSUDUMP DD SYSOUT=*
//SYSTSIN  DD *
  DSN SYSTEM(@SSID@)
  BIND PLAN(@PLAN@) -
       PKLIST(@COLL@.@MEM@) -
       ACTION(ADD) -
       ISOLATION(CS)
  END
/*
