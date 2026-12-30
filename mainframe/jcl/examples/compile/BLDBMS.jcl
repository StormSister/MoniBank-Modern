//BLDBMS   JOB (@ACCT@),'BUILD BMS',
//             CLASS=@CLASS@,MSGCLASS=@MSGCLASS@,
//             MSGLEVEL=(1,1),NOTIFY=&SYSUID
//* TEMPLATE: replace all @...@ tokens before submission.
//* Not executed or certified on z/OS. Use a private test library.
//PROCS    JCLLIB ORDER=@CICSHLQ@.SDFHPROC
//BUILD    EXEC DFHMAPS,
//             INDEX=@CICSHLQ@,
//             MAPNAME=@MAPSET@,
//             MAPLIB=@LOADLIB@,
//             DSCTLIB=@COPYLIB@
//COPY.SYSUT1 DD DISP=SHR,DSN=@BMSSRC@(@MAPMEM@)
