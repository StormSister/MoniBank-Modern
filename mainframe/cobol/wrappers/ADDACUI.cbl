       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. ADDACUI.                                                     
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           COPY DFHAID.                                                         
           COPY ACCMAPS.                                                        
       01 WS-RESP          PIC S9(8) COMP.                                      
       01 WS-STATE         PIC X VALUE 'Y'.                                     
       01 WS-MESSAGE       PIC X(60).                                           
       01 WS-CA.                                                                
           COPY MBACCTCA.                                                       
       PROCEDURE DIVISION.                                                      
       MAIN-PARA.                                                               
           IF EIBCALEN = ZERO                                                   
               PERFORM SHOW-EMPTY                                               
           ELSE                                                                 
               EVALUATE EIBAID                                                  
                   WHEN DFHPF3                                                  
                       EXEC CICS RETURN                                         
                           TRANSID('MB00')                                      
                           IMMEDIATE                                            
                       END-EXEC                                                 
                   WHEN DFHPF5                                                  
                       PERFORM SHOW-EMPTY                                       
                   WHEN DFHENTER                                                
                       PERFORM PROCESS-ENTER                                    
                   WHEN OTHER                                                   
                       PERFORM SHOW-EMPTY                                       
               END-EVALUATE                                                     
           END-IF                                                               
           EXEC CICS RETURN                                                     
               TRANSID('MBC5')                                                  
               COMMAREA(WS-STATE)                                               
               LENGTH(1)                                                        
           END-EXEC.                                                            
       SHOW-EMPTY.                                                              
           MOVE LOW-VALUES TO ADDACMO                                           
           MOVE SPACES TO MSGO                                                  
           PERFORM SEND-SCREEN.                                                 
       PROCESS-ENTER.                                                           
           MOVE SPACES TO WS-CA                                                 
           MOVE SPACES TO WS-MESSAGE                                            
           MOVE LOW-VALUES TO ADDACMI                                           
           EXEC CICS RECEIVE                                                    
               MAP('ADDACM')                                                    
               MAPSET('ACCMAPS')                                                
               INTO(ADDACMI)                                                    
               RESP(WS-RESP)                                                    
           END-EXEC                                                             
           EVALUATE WS-RESP                                                     
               WHEN DFHRESP(NORMAL)                                             
                   PERFORM READ-FIELDS                                          
                   PERFORM CREATE-ACCOUNT                                       
               WHEN DFHRESP(MAPFAIL)                                            
                   MOVE 'ENTER ACCOUNT DATA'                                    
                     TO WS-MESSAGE                                              
               WHEN OTHER                                                       
                   MOVE 'ERROR RECEIVING SCREEN'                                
                     TO WS-MESSAGE                                              
           END-EVALUATE                                                         
           PERFORM SHOW-RESULT.                                                 
       READ-FIELDS.                                                             
           MOVE CUSTIDI TO AA-CUSTOMER-ID                                       
           MOVE ATYPEI TO AA-ACCOUNT-TYPE                                       
           MOVE CURRI TO AA-CURRENCY.                                           
       CREATE-ACCOUNT.                                                          
           IF AA-CUSTOMER-ID = SPACES                                           
             OR AA-ACCOUNT-TYPE = SPACES                                        
             OR AA-CURRENCY = SPACES                                            
               MOVE 'ALL INPUT FIELDS ARE REQUIRED'                             
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           EXEC CICS LINK                                                       
               PROGRAM('ADDACCTC')                                              
               COMMAREA(WS-CA)                                                  
               LENGTH(LENGTH OF WS-CA)                                          
               RESP(WS-RESP)                                                    
           END-EXEC                                                             
           IF WS-RESP NOT = DFHRESP(NORMAL)                                     
               MOVE 'CICS LINK TO ADDACCTC FAILED'                              
                 TO WS-MESSAGE                                                  
           ELSE                                                                 
               IF AA-RESULT-CODE = '0000'                                       
                   MOVE 'ACCOUNT CREATED SUCCESSFULLY'                          
                     TO WS-MESSAGE                                              
               ELSE                                                             
                   MOVE AA-ERROR-TEXT TO WS-MESSAGE                             
                   IF WS-MESSAGE = SPACES                                       
                       MOVE 'ACCOUNT CREATION FAILED'                           
                         TO WS-MESSAGE                                          
                   END-IF                                                       
               END-IF                                                           
           END-IF.                                                              
       SHOW-RESULT.                                                             
           MOVE LOW-VALUES TO ADDACMO                                           
           MOVE AA-CUSTOMER-ID TO CUSTIDO                                       
           MOVE AA-ACCOUNT-TYPE TO ATYPEO                                       
           MOVE AA-CURRENCY TO CURRO                                            
           IF AA-RESULT-CODE = '0000'                                           
               MOVE AA-ACCOUNT-ID TO ACCTIDO                                    
               MOVE AA-ACCOUNT-STATUS TO STATO                                  
               MOVE AA-IBAN TO IBANO                                            
               MOVE AA-CREATED-AT TO CREATEDO                                   
           END-IF                                                               
           MOVE WS-MESSAGE TO MSGO                                              
           PERFORM SEND-SCREEN.                                                 
       SEND-SCREEN.                                                             
           EXEC CICS SEND                                                       
               MAP('ADDACM')                                                    
               MAPSET('ACCMAPS')                                                
               FROM(ADDACMO)                                                    
               ERASE                                                            
               RESP(WS-RESP)                                                    
           END-EXEC.                                                            
