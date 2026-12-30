//MBREST   JOB (MBANK),'BIND DB2 REST',                                 00010000
//             CLASS=A,MSGCLASS=A,                                      00020000
//             MSGLEVEL=(1,1)                                           00030000
//*                                                                     00040000
//BIND     EXEC PGM=IKJEFT01,DYNAMNBR=20                                00050000
//STEPLIB  DD DISP=SHR,DSN=DSNC10.DBCG.SDSNEXIT                         00060000
//         DD DISP=SHR,DSN=DSNC10.SDSNLOAD                              00070000
//DSNSTMT  DD DISP=SHR,DSN=MBANK.SQL(GETCUST)                           00080000
//SYSTSPRT DD SYSOUT=*                                                  00090000
//SYSPRINT DD SYSOUT=*                                                  00100000
//SYSUDUMP DD SYSOUT=*                                                  00110000
//SYSTSIN  DD *                                                         00120000
  DSN SYSTEM(DBCG)                                                      00130000
  BIND SERVICE(MBANKREST) -                                             00140000
       NAME(GETCUST) -                                                  00150000
       SQLDDNAME(DSNSTMT) -                                             00160000
       ACTION(ADD) -                                                    00170000
       ISOLATION(CS)                                                    00180000
 END                                                                    00190000
/*                                                                      00200000
