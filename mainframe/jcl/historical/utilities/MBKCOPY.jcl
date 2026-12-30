//MBKCOPY JOB (ACCT#),'DB2 BACKUP',CLASS=A,MSGCLASS=H,MSGLEVEL=(1,1)    00010000
//PROCS    JCLLIB ORDER=ADCD.Z25D.PROCLIB                               00011000
//COPYSTEP EXEC DSNUPROC,                                               00020000
//         SYSTEM=DBCG,                                                 00030000
//         LIB='DSNC10.SDSNLOAD'                                        00040000
//DSNUPROC.SYSCOPY DD DSN=MBANK.BACKUP.INTEREST.COPY01,                 00050000
//         DISP=(NEW,CATLG,DELETE),                                     00060000
//         SPACE=(TRK,(15,5),RLSE),                                     00070000
//         UNIT=SYSDA                                                   00080000
//DSNUPROC.SYSIN DD *                                                   00090000
  COPY TABLESPACE DSN00337.INTEREST                                     00100000
       FULL YES                                                         00110000
       SHRLEVEL REFERENCE                                               00120000
       COPYDDN(SYSCOPY)                                                 00130000
/*                                                                      00140000
