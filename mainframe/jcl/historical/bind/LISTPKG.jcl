//LISTPK JOB (MBANK),CLASS=A,MSGCLASS=A                                 00010003
//BIND    EXEC PGM=IKJEFT01,DYNAMNBR=20                                 00020001
//STEPLIB DD DISP=SHR,DSN=DSNC10.DBCG.SDSNEXIT                          00030004
//        DD DISP=SHR,DSN=DSNC10.SDSNLOAD                               00040001
//DBRMLIB DD DISP=SHR,DSN=MBANK.DBRMLIB.DATA                            00050001
//SYSTSPRT DD SYSOUT=*                                                  00060001
//SYSPRINT DD SYSOUT=*                                                  00070001
//SYSUDUMP DD SYSOUT=*                                                  00080001
//SYSTSIN  DD *                                                         00090001
  DSN SYSTEM(DBCG)                                                      00100001
  BIND PACKAGE(MBANKCOL) -                                              00110001
       MEMBER(GETDAYRP) -                                               00120030
       LIBRARY('MBANK.DBRMLIB.DATA') -                                  00130001
       ACTION(REPLACE) -                                                00140029
       ISOLATION(CS) -                                                  00150001
       ENCODING(1047)                                                   00160001
  END                                                                   00170001
/*                                                                      00180001
