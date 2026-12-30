//ADDPKG   JOB (MBANK),'BIND ADD PACKAGE',                              00010000
//             CLASS=A,                                                 00020000
//             MSGCLASS=A,                                              00030000
//             MSGLEVEL=(1,1)                                           00040000
//BIND     EXEC PGM=IKJEFT01,DYNAMNBR=20                                00050000
//STEPLIB  DD DISP=SHR,DSN=DSNC10.DBCG.SDSNEXIT                         00060000
//         DD DISP=SHR,DSN=DSNC10.SDSNLOAD                              00070000
//DBRMLIB  DD DISP=SHR,DSN=MBANK.DBRMLIB.DATA                           00080000
//SYSTSPRT DD SYSOUT=*                                                  00090000
//SYSPRINT DD SYSOUT=*                                                  00100000
//SYSUDUMP DD SYSOUT=*                                                  00110000
//SYSTSIN  DD *                                                         00120000
  DSN SYSTEM(DBCG)                                                      00130000
  BIND PACKAGE(MBANKCOL) -                                              00140000
       MEMBER(ADDCUSTC) -                                               00150000
       LIBRARY('MBANK.DBRMLIB.DATA') -                                  00160000
       ACTION(ADD) -                                                    00170002
       ISOLATION(CS) -                                                  00180000
       ENCODING(1047)                                                   00190000
  END                                                                   00200000
/*                                                                      00210000
