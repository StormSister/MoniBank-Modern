//CICTESTC JOB (MBANK),'CICS DB2 TEST',                                         
//             CLASS=A,                                                         
//             MSGCLASS=A,                                                      
//             MSGLEVEL=(1,1)                                                   
//MYPROCS  JCLLIB ORDER=MBANK.JCL                                               
//*                                                                             
//PREP     EXEC DSNHCICS,                                                       
//             MEM=POSTTXUI,                                                    
//             USER=MBANK                                                       
//PC.STEPLIB DD DISP=SHR,DSN=DSNC10.DBCG.SDSNEXIT                               
//           DD DISP=SHR,DSN=DSNC10.SDSNLOAD                                    
//PC.SYSIN DD DSN=MBANK.COBOL(POSTTXUI),                                        
//             DISP=SHR                                                         
//PC.SYSLIB DD DSN=MBANK.COBOL,                                                 
//             DISP=SHR                                                         
//LKED.SYSIN DD *                                                               
  INCLUDE SYSLIB(DSNCLI)                                                        
