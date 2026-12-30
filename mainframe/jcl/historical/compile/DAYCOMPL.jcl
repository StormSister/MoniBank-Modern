//DAYCOMPL JOB (MBANK),'COMPILE DAYRPT',                                00010000
//             CLASS=A,                                                 00020000
//             MSGCLASS=A,                                              00030000
//             MSGLEVEL=(1,1)                                           00040000
//MYPROCS  JCLLIB ORDER=MBANK.JCL                                       00050000
//*                                                                     00060000
//PREP     EXEC DSNHICOB,                                               00070000
//             MEM=DAYRPT,                                              00080000
//             USER=MBANK                                               00090000
//PC.STEPLIB DD DISP=SHR,DSN=DSNC10.DBCG.SDSNEXIT                       00100000
//           DD DISP=SHR,DSN=DSNC10.SDSNLOAD                            00110000
//PC.SYSIN DD DSN=MBANK.COBOL(DAYRPT),                                  00120000
//             DISP=SHR                                                 00130000
//PC.SYSLIB DD DSN=MBANK.COBOL,                                         00140000
//             DISP=SHR                                                 00150000
//LKED.SYSIN DD *                                                       00160000
  INCLUDE SYSLIB(DSNELI)                                                00170000
/*                                                                      00180000
