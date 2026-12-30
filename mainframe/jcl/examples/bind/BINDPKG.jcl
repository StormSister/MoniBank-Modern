//BINDPKG  JOB (@ACCT@),'BIND PACKAGE',
//             CLASS=@CLASS@,MSGCLASS=@MSGCLASS@,
//             MSGLEVEL=(1,1),NOTIFY=&SYSUID
//* TEMPLATE: replace all @...@ tokens before submission.
//* Not executed or certified on z/OS. Use a private test library.
//BIND     EXEC PGM=IKJEFT01,DYNAMNBR=20
//STEPLIB  DD DISP=SHR,DSN=@DB2EXIT@
//         DD DISP=SHR,DSN=@DB2LOAD@
//DBRMLIB  DD DISP=SHR,DSN=@DBRM@
//SYSTSPRT DD SYSOUT=*
//SYSPRINT DD SYSOUT=*
//SYSUDUMP DD SYSOUT=*
//SYSTSIN  DD *
  DSN SYSTEM(@SSID@)
  BIND PACKAGE(@COLL@) -
       MEMBER(@MEM@) -
       LIBRARY('@DBRM@') -
       ACTION(ADD) -
       ISOLATION(CS) -
       VALIDATE(BIND) -
       ENCODING(@CCSID@)
  END
/*
