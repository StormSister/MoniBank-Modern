       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. POSTTXUI.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           COPY DFHAID.                                                         
           COPY TXNMAPS.                                                        
       01 WS-RESP          PIC S9(8) COMP.                                      
       01 WS-STATE         PIC X VALUE 'Y'.                                     
       01 WS-MESSAGE       PIC X(60).                                           
       01 WS-AMOUNT-TEXT   PIC X(16).                                           
       01 WS-BAL-EDIT      PIC -(13)9.99.                                       
       01 WS-CA.                                                                
           COPY MBTXNCA.                                                        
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
               TRANSID('MBC8')                                                  
               COMMAREA(WS-STATE)                                               
               LENGTH(1)                                                        
           END-EXEC.                                                            
       SHOW-EMPTY.                                                              
           MOVE LOW-VALUES TO POSTTXMO                                          
           MOVE 'ENTER TRANSACTION DETAILS'                                     
             TO MSGO                                                            
           PERFORM SEND-SCREEN.                                                 
       PROCESS-ENTER.                                                           
           INITIALIZE WS-CA                                                     
           MOVE SPACES TO WS-MESSAGE WS-AMOUNT-TEXT                             
           MOVE LOW-VALUES TO POSTTXMI                                          
           EXEC CICS RECEIVE                                                    
               MAP('POSTTXM')                                                   
               MAPSET('TXNMAPS')                                                
               INTO(POSTTXMI)                                                   
               RESP(WS-RESP)                                                    
           END-EXEC                                                             
           EVALUATE WS-RESP                                                     
               WHEN DFHRESP(NORMAL)                                             
                   PERFORM READ-FIELDS                                          
                   PERFORM VALIDATE-INPUT                                       
                   IF WS-MESSAGE = SPACES                                       
                       PERFORM POST-TRANSACTION                                 
                   END-IF                                                       
               WHEN DFHRESP(MAPFAIL)                                            
                   MOVE 'ENTER TRANSACTION DATA'                                
                     TO WS-MESSAGE                                              
               WHEN OTHER                                                       
                   MOVE 'ERROR RECEIVING SCREEN'                                
                     TO WS-MESSAGE                                              
           END-EVALUATE                                                         
           PERFORM SHOW-RESULT.                                                 
       READ-FIELDS.                                                             
           MOVE ACCTIDI TO CA-ACCOUNT-ID                                        
           MOVE REQIDI TO CA-REQUEST-ID                                         
           MOVE TTYPEI TO CA-TXN-TYPE                                           
           MOVE AMTI TO WS-AMOUNT-TEXT                                          
           MOVE DETAILI TO CA-TXN-DETAIL                                        
           MOVE SOURCEI TO CA-TXN-SOURCE-ID.                                    
       VALIDATE-INPUT.                                                          
           IF CA-ACCOUNT-ID = SPACES                                            
               MOVE 'ACCOUNT ID REQUIRED'                                       
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF CA-REQUEST-ID = SPACES                                            
               MOVE 'REQUEST ID REQUIRED'                                       
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF CA-TXN-TYPE NOT = 'DP'                                            
             AND CA-TXN-TYPE NOT = 'WD'                                         
               MOVE 'USE DP OR WD'                                              
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF CA-TXN-SOURCE-ID = SPACES                                         
               MOVE 'SOURCE ID REQUIRED'                                        
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF WS-AMOUNT-TEXT = SPACES                                           
               MOVE 'AMOUNT REQUIRED'                                           
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF FUNCTION TEST-NUMVAL(WS-AMOUNT-TEXT)                              
               NOT = ZERO                                                       
               MOVE 'INVALID AMOUNT'                                            
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF FUNCTION NUMVAL(WS-AMOUNT-TEXT) <= ZERO                           
               MOVE 'AMOUNT MUST BE POSITIVE'                                   
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF FUNCTION NUMVAL(WS-AMOUNT-TEXT)                                   
               > 9999999999999.99                                               
               MOVE 'AMOUNT TOO LARGE'                                          
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           COMPUTE CA-TXN-AMOUNT =                                              
               FUNCTION NUMVAL(WS-AMOUNT-TEXT).                                 
       POST-TRANSACTION.                                                        
           EXEC CICS LINK                                                       
               PROGRAM('POSTTXNC')                                              
               COMMAREA(WS-CA)                                                  
               LENGTH(LENGTH OF WS-CA)                                          
               RESP(WS-RESP)                                                    
           END-EXEC                                                             
           IF WS-RESP NOT = DFHRESP(NORMAL)                                     
               MOVE 'CICS LINK TO POSTTXNC FAILED'                              
                 TO WS-MESSAGE                                                  
           ELSE                                                                 
               EVALUATE CA-RESULT-CODE                                          
                   WHEN '0000'                                                  
                       MOVE 'TRANSACTION POSTED'                                
                         TO WS-MESSAGE                                          
                   WHEN OTHER                                                   
                       MOVE CA-ERROR-TEXT TO WS-MESSAGE                         
                       IF WS-MESSAGE = SPACES                                   
                           MOVE 'TRANSACTION FAILED'                            
                             TO WS-MESSAGE                                      
                       END-IF                                                   
               END-EVALUATE                                                     
           END-IF.                                                              
       SHOW-RESULT.                                                             
           MOVE LOW-VALUES TO POSTTXMO                                          
           MOVE CA-ACCOUNT-ID TO ACCTIDO                                        
           MOVE CA-REQUEST-ID TO REQIDO                                         
           MOVE CA-TXN-TYPE TO TTYPEO                                           
           MOVE WS-AMOUNT-TEXT TO AMTO                                          
           MOVE CA-TXN-DETAIL TO DETAILO                                        
           MOVE CA-TXN-SOURCE-ID TO SOURCEO                                     
           IF CA-RESULT-CODE = '0000'                                           
               MOVE CA-TXN-ID TO TXNIDO                                         
               MOVE CA-TXN-STATUS TO STATO                                      
               MOVE CA-TXN-CURRENCY TO CURRO                                    
               MOVE CA-TXN-BALANCE-AFTER                                        
                 TO WS-BAL-EDIT                                                 
               MOVE WS-BAL-EDIT TO BALO                                         
               MOVE CA-TXN-CREATED-AT TO CREATEDO                               
           END-IF                                                               
           MOVE WS-MESSAGE TO MSGO                                              
           PERFORM SEND-SCREEN.                                                 
       SEND-SCREEN.                                                             
           EXEC CICS SEND                                                       
               MAP('POSTTXM')                                                   
               MAPSET('TXNMAPS')                                                
               FROM(POSTTXMO)                                                   
               ERASE                                                            
               RESP(WS-RESP)                                                    
           END-EXEC.                                                            
