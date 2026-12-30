//SETCSTB  JOB (MBANK),'BIND SETCUSTC',                                 00010000
//             CLASS=A,                                                 00020000
//             MSGCLASS=A,                                              00030000
//             MSGLEVEL=(1,1)                                           00040000
//*                                                                     00050000
//BIND     EXEC PGM=IKJEFT01,DYNAMNBR=20                                00060000
//STEPLIB  DD DISP=SHR,DSN=DSNC10.DBCG.SDSNEXIT                         00070000
//         DD DISP=SHR,DSN=DSNC10.SDSNLOAD                              00080000
//DBRMLIB  DD DISP=SHR,DSN=MBANK.DBRMLIB.DATA                           00090000
//SYSTSPRT DD SYSOUT=*                                                  00100000
//SYSPRINT DD SYSOUT=*                                                  00110000
//SYSUDUMP DD SYSOUT=*                                                  00120000
//SYSTSIN  DD *                                                         00130000
  DSN SYSTEM(DBCG)                                                      00140000
  BIND PLAN(SETCUSTC) -                                                 00150000
       MEMBER(SETCUSTC) -                                               00160000
       LIBRARY('MBANK.DBRMLIB.DATA') -                                  00170000
       ACTION(ADD) -                                                    00180000
       ISOLATION(CS) -                                                  00190000
       ENCODING(1047)                                                   00200000
  END                                                                   00210000
/*                                                                      00220000
