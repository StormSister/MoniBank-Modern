//INTRUN   JOB (ACCT),'RUN INTEREST',CLASS=A,MSGCLASS=X,                00010001
//             NOTIFY=&SYSUID                                           00020001
//         SCHEDULE JOBGROUP=MBDAYGRP                                   00030001
//RUN      EXEC PGM=IKJEFT01,DYNAMNBR=20                                00040001
//STEPLIB  DD DISP=SHR,DSN=DSNC10.SDSNLOAD                              00050001
//         DD DISP=SHR,DSN=MBANK.RUNLIB.LOAD                            00060001
//SYSTSPRT DD SYSOUT=*                                                  00070001
//SYSPRINT DD SYSOUT=*                                                  00080001
//SYSUDUMP DD SYSOUT=*                                                  00090001
//SYSTSIN  DD *                                                         00100001
 DSN SYSTEM(DBCG)                                                       00110001
 RUN PROGRAM(INTBATCH) PLAN(INTBATCH) -                                 00120001
     LIB('MBANK.RUNLIB.LOAD') PARMS('@DATE@')                           00130001
 END                                                                    00140001
/*                                                                      00150001
