//DAYUSD   JOB (MBANK),'DAILY REPORT USD',                              00010000
//             CLASS=A,                                                 00020000
//             MSGCLASS=A,                                              00030000
//             MSGLEVEL=(1,1)                                           00040000
//         SCHEDULE JOBGROUP=MBDAYGRP                                   00050000
//RUN      EXEC PGM=IKJEFT01,DYNAMNBR=20                                00060000
//STEPLIB  DD DISP=SHR,DSN=DSNC10.DBCG.SDSNEXIT                         00070000
//         DD DISP=SHR,DSN=DSNC10.SDSNLOAD                              00080000
//         DD DISP=SHR,DSN=MBANK.RUNLIB.LOAD                            00090000
//SYSTSPRT DD SYSOUT=*                                                  00100000
//SYSPRINT DD SYSOUT=*                                                  00110000
//SYSUDUMP DD SYSOUT=*                                                  00120000
//SYSTSIN  DD *                                                         00130000
 DSN SYSTEM(DBCG)                                                       00140000
 RUN PROGRAM(DAYRPT) PLAN(DAYRPT) -                                     00150000
     LIB('MBANK.RUNLIB.LOAD') PARMS('@DATE@USD')                        00160000
 END                                                                    00170000
/*                                                                      00180000
