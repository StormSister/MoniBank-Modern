//MBMAPJ   JOB (TEST),'BUILD BMS',                                      00010003
//             CLASS=A,                                                 00020003
//             MSGCLASS=A,                                              00030003
//             MSGLEVEL=(1,1)                                           00040003
//*                                                                     00050003
//MYLIB    JCLLIB ORDER=DFH560.CICS.SDFHPROC                            00060003
//*                                                                     00070003
//BUILD    EXEC PROC=DFHMAPS,                                           00080003
//             INDEX=DFH560.CICS,                                       00090003
//             MAPNAME=TXNMAPS,                                         00100027
//             MAPLIB=MBANK.RUNLIB.LOAD,                                00110003
//             DSCTLIB=MBANK.COBOL                                      00120003
//COPY.SYSUT1 DD DSN=MBANK.BMS(TXNMAPS),DISP=SHR                        00130027
