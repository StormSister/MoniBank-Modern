//INTRUN   JOB (@ACCT@),'RUN INTEREST',
//             CLASS=@CLASS@,MSGCLASS=@MSGCLASS@,
//             MSGLEVEL=(1,1),NOTIFY=&SYSUID
//* TEMPLATE: replace all @...@ tokens before submission.
//* Not executed or certified on z/OS. Use a private test library.
//         SCHEDULE JOBGROUP=MBDAYGRP
//RUN      EXEC PGM=IKJEFT01,DYNAMNBR=20
//STEPLIB  DD DISP=SHR,DSN=@DB2EXIT@
//         DD DISP=SHR,DSN=@DB2LOAD@
//         DD DISP=SHR,DSN=@LOADLIB@
//SYSTSPRT DD SYSOUT=*
//SYSPRINT DD SYSOUT=*
//SYSUDUMP DD SYSOUT=*
//SYSTSIN  DD *
  DSN SYSTEM(@SSID@)
  RUN PROGRAM(INTBATCH) PLAN(@INTPLAN@) -
      LIB('@LOADLIB@') PARMS('@DATE@')
  END
/*
