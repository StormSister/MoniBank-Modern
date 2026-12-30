//MBPLNB   JOB (MBANK),'BIND MBANK PLAN',                               00010000
//             CLASS=A,                                                 00020000
//             MSGCLASS=A,                                              00030000
//             MSGLEVEL=(1,1)                                           00040000
//BIND     EXEC PGM=IKJEFT01,DYNAMNBR=20                                00050000
//STEPLIB  DD DISP=SHR,DSN=DSNC10.DBCG.SDSNEXIT                         00060000
//         DD DISP=SHR,DSN=DSNC10.SDSNLOAD                              00070000
//SYSTSPRT DD SYSOUT=*                                                  00080000
//SYSPRINT DD SYSOUT=*                                                  00090000
//SYSUDUMP DD SYSOUT=*                                                  00100000
//SYSTSIN  DD *                                                         00110000
  DSN SYSTEM(DBCG)                                                      00120000
  BIND PLAN(MBANKPLN) -                                                 00130000
       PKLIST( -                                                        00140000
       DSN_DEFAULT_COLLID_GETCUSTC.GETCUSTC, -                          00150000
       DSN_DEFAULT_COLLID_SETCUSTC.SETCUSTC, -                          00160000
       MBANKCOL.*) -                                                    00170000
       ACTION(ADD) -                                                    00180000
       ISOLATION(CS)                                                    00190000
  END                                                                   00200000
/*                                                                      00210000
