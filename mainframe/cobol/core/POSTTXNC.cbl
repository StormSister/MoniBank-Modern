       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. POSTTXNC.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           EXEC SQL INCLUDE SQLCA END-EXEC.                                     
       01 WS-ACCOUNT-ID       PIC X(13).                                        
       01 WS-REQUEST-ID       PIC X(8).                                         
       01 WS-TXN-TYPE         PIC X(2).                                         
       01 WS-AMOUNT           PIC S9(13)V99 COMP-3.                             
       01 WS-DETAIL           PIC X(34).                                        
       01 WS-SOURCE-ID        PIC X(13).                                        
       01 WS-TXN-ID           PIC X(13).                                        
       01 WS-SEQ-NUM          PIC S9(12) COMP-3.                                
       01 WS-SEQ-DISPLAY      PIC 9(12).                                        
       01 WS-ACCOUNT-STATUS   PIC X.                                            
       01 WS-CURRENCY         PIC X(3).                                         
       01 WS-BALANCE          PIC S9(13)V99 COMP-3.                             
       01 WS-OVERDRAFT        PIC S9(13)V99 COMP-3.                             
       01 WS-BLOCKED          PIC S9(13)V99 COMP-3.                             
       01 WS-DIRECTION        PIC X.                                            
       01 WS-TXN-STATUS       PIC X.                                            
       01 WS-TXN-CREATED      PIC X(26).                                        
       01 WS-SQLCODE-DISPLAY  PIC -ZZZZZZZZ9.                                   
       01 WS-SAVED-SQLCODE    PIC S9(9) COMP.                                   
       01 WS-ROWS            PIC S9(9) COMP.                                    
       01 WS-EXISTING-ID     PIC X(13).                                         
       01 WS-UOW-CHANGED     PIC X VALUE 'N'.                                   
       01 WS-SQL-STEP        PIC X(24).                                         
       LINKAGE SECTION.                                                         
       01 DFHCOMMAREA.                                                          
           COPY MBTXNCA.                                                        
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           IF EIBCALEN NOT = 186                                                
              EXEC CICS RETURN END-EXEC                                         
           END-IF                                                               
           MOVE CA-REQUEST-ID TO WS-REQUEST-ID                                  
           MOVE CA-ACCOUNT-ID TO WS-ACCOUNT-ID                                  
           MOVE CA-TXN-TYPE TO WS-TXN-TYPE                                      
           MOVE CA-TXN-AMOUNT TO WS-AMOUNT                                      
           MOVE CA-TXN-DETAIL TO WS-DETAIL                                      
           MOVE CA-TXN-SOURCE-ID TO WS-SOURCE-ID                                
           MOVE SPACES TO CA-RESULT-CODE                                        
                          CA-TXN-ID                                             
                          CA-TXN-STATUS                                         
                          CA-TXN-DIRECTION                                      
                          CA-TXN-CURRENCY                                       
                          CA-TXN-CREATED-AT                                     
                          CA-SQLCODE-TEXT                                       
                          CA-ERROR-TEXT                                         
           MOVE ZERO TO CA-TXN-BALANCE-AFTER                                    
           MOVE 'N' TO WS-UOW-CHANGED                                           
           EVALUATE TRUE                                                        
              WHEN WS-REQUEST-ID = SPACES                                       
                 MOVE '0004' TO CA-RESULT-CODE                                  
                 MOVE 'REQUEST ID REQUIRED'                                     
                   TO CA-ERROR-TEXT                                             
              WHEN WS-ACCOUNT-ID = SPACES                                       
                 MOVE '0004' TO CA-RESULT-CODE                                  
                 MOVE 'ACCOUNT ID REQUIRED'                                     
                   TO CA-ERROR-TEXT                                             
              WHEN WS-TXN-TYPE NOT = 'DP'                                       
               AND WS-TXN-TYPE NOT = 'WD'                                       
                 MOVE '0004' TO CA-RESULT-CODE                                  
                 MOVE 'INVALID TRANSACTION TYPE'                                
                   TO CA-ERROR-TEXT                                             
              WHEN WS-AMOUNT NOT > ZERO                                         
                 MOVE '0004' TO CA-RESULT-CODE                                  
                 MOVE 'INVALID AMOUNT'                                          
                   TO CA-ERROR-TEXT                                             
              WHEN WS-SOURCE-ID = SPACES                                        
                 MOVE '0004' TO CA-RESULT-CODE                                  
                 MOVE 'SOURCE ID REQUIRED'                                      
                   TO CA-ERROR-TEXT                                             
              WHEN OTHER                                                        
                 PERFORM POST-TRANSACTION                                       
           END-EVALUATE                                                         
           EXEC CICS RETURN END-EXEC.                                           
       POST-TRANSACTION.                                                        
           PERFORM CHECK-DUPLICATE                                              
           IF CA-RESULT-CODE NOT = SPACES                                       
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           PERFORM UPDATE-ACCOUNT                                               
           IF CA-RESULT-CODE NOT = SPACES                                       
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           PERFORM GENERATE-TXN-ID                                              
           IF CA-RESULT-CODE NOT = SPACES                                       
              PERFORM ROLLBACK-UOW                                              
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           PERFORM INSERT-TRANSACTION                                           
           IF CA-RESULT-CODE NOT = SPACES                                       
              PERFORM ROLLBACK-UOW                                              
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           PERFORM READ-TRANSACTION                                             
           IF CA-RESULT-CODE NOT = SPACES                                       
              PERFORM ROLLBACK-UOW                                              
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           EXEC CICS SYNCPOINT END-EXEC                                         
           MOVE 'N' TO WS-UOW-CHANGED                                           
           MOVE '0000' TO CA-RESULT-CODE.                                       
       CHECK-DUPLICATE.                                                         
           MOVE SPACES TO WS-EXISTING-ID                                        
           MOVE 'CHECK-DUPLICATE' TO WS-SQL-STEP                                
           EXEC SQL                                                             
              SELECT TXN_ID                                                     
                INTO :WS-EXISTING-ID                                            
                FROM MBANK.TRANSACTIONS                                         
               WHERE TXN_ACCOUNT_ID = :WS-ACCOUNT-ID                            
                 AND TXN_REQUEST_ID = :WS-REQUEST-ID                            
           END-EXEC                                                             
           EVALUATE SQLCODE                                                     
              WHEN 0                                                            
                 MOVE '0004' TO CA-RESULT-CODE                                  
                 MOVE 'DUPLICATE REQUEST'                                       
                   TO CA-ERROR-TEXT                                             
              WHEN 100                                                          
                 CONTINUE                                                       
              WHEN OTHER                                                        
                 PERFORM DB2-ERROR                                              
           END-EVALUATE.                                                        
       UPDATE-ACCOUNT.                                                          
           IF WS-TXN-TYPE = 'DP'                                                
              MOVE 'C' TO WS-DIRECTION                                          
              MOVE 'UPDATE-DEPOSIT' TO WS-SQL-STEP                              
              EXEC SQL                                                          
                 UPDATE MBANK.ACCOUNTS                                          
                    SET ACCOUNT_BALANCE =                                       
                          ACCOUNT_BALANCE + :WS-AMOUNT,                         
                        ACCOUNT_UPDATED_AT =                                    
                          CURRENT TIMESTAMP                                     
                  WHERE ACCOUNT_ID = :WS-ACCOUNT-ID                             
                    AND ACCOUNT_STATUS = "A"                                    
              END-EXEC                                                          
           ELSE                                                                 
              MOVE 'D' TO WS-DIRECTION                                          
              MOVE 'UPDATE-WITHDRAWAL' TO WS-SQL-STEP                           
              EXEC SQL                                                          
                 UPDATE MBANK.ACCOUNTS                                          
                    SET ACCOUNT_BALANCE =                                       
                          ACCOUNT_BALANCE - :WS-AMOUNT,                         
                        ACCOUNT_UPDATED_AT =                                    
                          CURRENT TIMESTAMP                                     
                  WHERE ACCOUNT_ID = :WS-ACCOUNT-ID                             
                    AND ACCOUNT_STATUS = "A"                                    
                    AND ACCOUNT_BALANCE                                         
                        + ACCOUNT_OVERDRAFT                                     
                        - ACCOUNT_BLOCKED >= :WS-AMOUNT                         
              END-EXEC                                                          
           END-IF                                                               
           EVALUATE SQLCODE                                                     
              WHEN 0                                                            
                 CONTINUE                                                       
              WHEN 100                                                          
                 PERFORM CHECK-ACCOUNT-FAILURE                                  
                 EXIT PARAGRAPH                                                 
              WHEN OTHER                                                        
                 PERFORM DB2-ERROR                                              
                 EXIT PARAGRAPH                                                 
           END-EVALUATE                                                         
           MOVE SQLERRD(3) TO WS-ROWS                                           
           IF WS-ROWS = ZERO                                                    
              PERFORM CHECK-ACCOUNT-FAILURE                                     
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           MOVE 'Y' TO WS-UOW-CHANGED                                           
           EXEC SQL                                                             
              SELECT ACCOUNT_STATUS,                                            
                     ACCOUNT_CURRENCY,                                          
                     ACCOUNT_BALANCE,                                           
                     ACCOUNT_OVERDRAFT,                                         
                     ACCOUNT_BLOCKED                                            
                INTO :WS-ACCOUNT-STATUS,                                        
                     :WS-CURRENCY,                                              
                     :WS-BALANCE,                                               
                     :WS-OVERDRAFT,                                             
                     :WS-BLOCKED                                                
                FROM MBANK.ACCOUNTS                                             
               WHERE ACCOUNT_ID = :WS-ACCOUNT-ID                                
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
              PERFORM DB2-ERROR                                                 
           END-IF.                                                              
       CHECK-ACCOUNT-FAILURE.                                                   
           MOVE 'CHECK-ACCOUNT' TO WS-SQL-STEP                                  
           EXEC SQL                                                             
              SELECT ACCOUNT_STATUS                                             
                INTO :WS-ACCOUNT-STATUS                                         
                FROM MBANK.ACCOUNTS                                             
               WHERE ACCOUNT_ID = :WS-ACCOUNT-ID                                
           END-EXEC                                                             
           EVALUATE SQLCODE                                                     
              WHEN 0                                                            
                 MOVE '0004' TO CA-RESULT-CODE                                  
                 IF WS-ACCOUNT-STATUS NOT = 'A'                                 
                    MOVE 'ACCOUNT NOT ACTIVE'                                   
                      TO CA-ERROR-TEXT                                          
                 ELSE                                                           
                    MOVE 'INSUFFICIENT FUNDS'                                   
                      TO CA-ERROR-TEXT                                          
                 END-IF                                                         
              WHEN 100                                                          
                 MOVE '0004' TO CA-RESULT-CODE                                  
                 MOVE 'ACCOUNT NOT FOUND'                                       
                   TO CA-ERROR-TEXT                                             
              WHEN OTHER                                                        
                 PERFORM DB2-ERROR                                              
           END-EVALUATE.                                                        
       GENERATE-TXN-ID.                                                         
           MOVE 'GENERATE-TXN-ID' TO WS-SQL-STEP                                
           EXEC SQL                                                             
              SET :WS-SEQ-NUM =                                                 
                  NEXT VALUE FOR MBANK.TRANSACTION_SEQ                          
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
              PERFORM DB2-ERROR                                                 
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           MOVE WS-SEQ-NUM TO WS-SEQ-DISPLAY                                    
           MOVE 'T' TO WS-TXN-ID(1:1)                                           
           MOVE WS-SEQ-DISPLAY TO WS-TXN-ID(2:12).                              
       INSERT-TRANSACTION.                                                      
           MOVE 'INSERT-TRANSACTION' TO WS-SQL-STEP                             
           EXEC SQL                                                             
              INSERT INTO MBANK.TRANSACTIONS                                    
                 (TXN_STATUS,                                                   
                  TXN_ACCOUNT_ID,                                               
                  TXN_ID,                                                       
                  TXN_DIRECTION,                                                
                  TXN_TYPE,                                                     
                  TXN_CURRENCY,                                                 
                  TXN_AMOUNT,                                                   
                  TXN_BALANCE_AFTER,                                            
                  TXN_DETAIL,                                                   
                  TXN_SOURCE_ID,                                                
                  TXN_REQUEST_ID,                                               
                  TXN_CREATED_AT)                                               
              VALUES                                                            
                 ("C",                                                          
                  :WS-ACCOUNT-ID,                                               
                  :WS-TXN-ID,                                                   
                  :WS-DIRECTION,                                                
                  :WS-TXN-TYPE,                                                 
                  :WS-CURRENCY,                                                 
                  :WS-AMOUNT,                                                   
                  :WS-BALANCE,                                                  
                  :WS-DETAIL,                                                   
                  :WS-SOURCE-ID,                                                
                  :WS-REQUEST-ID,                                               
                  CURRENT TIMESTAMP)                                            
           END-EXEC                                                             
           EVALUATE SQLCODE                                                     
              WHEN 0                                                            
                 CONTINUE                                                       
              WHEN -803                                                         
                 MOVE '0004' TO CA-RESULT-CODE                                  
                 MOVE 'DUPLICATE REQUEST OR TXN ID'                             
                   TO CA-ERROR-TEXT                                             
              WHEN OTHER                                                        
                 PERFORM DB2-ERROR                                              
           END-EVALUATE.                                                        
       READ-TRANSACTION.                                                        
           MOVE 'READ-TRANSACTION' TO WS-SQL-STEP                               
           EXEC SQL                                                             
              SELECT TXN_STATUS,                                                
                     TXN_DIRECTION,                                             
                     TXN_CURRENCY,                                              
                     TXN_BALANCE_AFTER,                                         
                     CHAR(TXN_CREATED_AT)                                       
                INTO :WS-TXN-STATUS,                                            
                     :WS-DIRECTION,                                             
                     :WS-CURRENCY,                                              
                     :WS-BALANCE,                                               
                     :WS-TXN-CREATED                                            
                FROM MBANK.TRANSACTIONS                                         
               WHERE TXN_ACCOUNT_ID = :WS-ACCOUNT-ID                            
                 AND TXN_ID = :WS-TXN-ID                                        
           END-EXEC                                                             
           IF SQLCODE = 0                                                       
              MOVE WS-TXN-ID TO CA-TXN-ID                                       
              MOVE WS-TXN-STATUS TO CA-TXN-STATUS                               
              MOVE WS-DIRECTION TO CA-TXN-DIRECTION                             
              MOVE WS-CURRENCY TO CA-TXN-CURRENCY                               
              MOVE WS-BALANCE TO CA-TXN-BALANCE-AFTER                           
              MOVE WS-TXN-CREATED TO CA-TXN-CREATED-AT                          
           ELSE                                                                 
              PERFORM DB2-ERROR                                                 
           END-IF.                                                              
       ROLLBACK-UOW.                                                            
           IF WS-UOW-CHANGED = 'Y'                                              
              EXEC CICS SYNCPOINT ROLLBACK END-EXEC                             
              MOVE 'N' TO WS-UOW-CHANGED                                        
           END-IF                                                               
           MOVE SPACES TO CA-TXN-ID                                             
                          CA-TXN-STATUS                                         
                          CA-TXN-DIRECTION                                      
                          CA-TXN-CURRENCY                                       
                          CA-TXN-CREATED-AT                                     
           MOVE ZERO TO CA-TXN-BALANCE-AFTER.                                   
       DB2-ERROR.                                                               
           MOVE SQLCODE TO WS-SAVED-SQLCODE                                     
           MOVE '9999' TO CA-RESULT-CODE                                        
           MOVE WS-SAVED-SQLCODE TO WS-SQLCODE-DISPLAY                          
           MOVE WS-SQLCODE-DISPLAY TO CA-SQLCODE-TEXT                           
           MOVE SPACES TO CA-ERROR-TEXT                                         
           STRING FUNCTION TRIM(WS-SQL-STEP)                                    
                  ': '                                                          
                  FUNCTION TRIM(SQLERRMC)                                       
             DELIMITED BY SIZE                                                  
             INTO CA-ERROR-TEXT                                                 
           END-STRING.                                                          
