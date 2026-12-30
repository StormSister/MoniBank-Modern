//INTSTSTA JOB (ACCT#),'RUNSTATS',CLASS=A,MSGCLASS=A,MSGLEVEL=(1,1)     00010000
//PROCS    JCLLIB ORDER=ADCD.Z25D.PROCLIB                               00020000
//STASTEP EXEC DSNUPROC,                                                00030000
//        SYSTEM=DBCG,                                                  00040000
//        LIB='DSNC10.SDSNLOAD'                                         00050000
//DSNUPROC.SYSIN DD *                                                   00060000
  RUNSTATS TABLESPACE MBANK.INTSTTS                                     00070000
           TABLE(ALL)                                                   00080000
           INDEX(ALL)                                                   00090000
           SHRLEVEL CHANGE                                              00100000
           UPDATE ALL                                                   00110000
/*                                                                      00120000
