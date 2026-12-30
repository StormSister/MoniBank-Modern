//MBSETJ   JOB (TEST),'BUILD SET BMS',                                  00010000
//             CLASS=A,                                                 00020000
//             MSGCLASS=A,                                              00030000
//             MSGLEVEL=(1,1)                                           00040000
//*                                                                     00050000
//MYLIB    JCLLIB ORDER=DFH560.CICS.SDFHPROC                            00060000
//*                                                                     00070000
//BUILD    EXEC PROC=DFHMAPS,                                           00080000
//             INDEX=DFH560.CICS,                                       00090000
//             MAPNAME=SETAMAP,                                         00100003
//             MAPLIB=MBANK.RUNLIB.LOAD,                                00110000
//             DSCTLIB=MBANK.COBOL                                      00120000
//COPY.SYSUT1 DD DSN=MBANK.BMS(SETAMAP),DISP=SHR                        00130003
