       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. POSTTRFC.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           EXEC SQL INCLUDE SQLCA END-EXEC.                                     
       01 WS-REQUEST-ID        PIC X(8).                                        
       01 WS-FROM-ACCOUNT      PIC X(13).                                       
       01 WS-TO-ACCOUNT        PIC X(13).                                       
       01 WS-AMOUNT            PIC S9(13)V99 COMP-3.                            
       01 WS-DETAIL            PIC X(34).                                       
       01 WS-CURRENCY          PIC X(3).                                        
       01 WS-TO-CURRENCY       PIC X(3).                                        
       01 WS-FROM-STATUS       PIC X.                                           
       01 WS-TO-STATUS         PIC X.                                           
       01 WS-FROM-BALANCE      PIC S9(13)V99 COMP-3.                            
       01 WS-TO-BALANCE        PIC S9(13)V99 COMP-3.                            
       01 WS-OVERDRAFT         PIC S9(13)V99 COMP-3.                            
       01 WS-BLOCKED           PIC S9(13)V99 COMP-3.                            
       01 WS-EXISTING-ID       PIC X(13).                                       
       01 WS-ROWS              PIC S9(9) COMP.                                  
       01 WS-SEQ-NUM           PIC S9(12) COMP-3.                               
       01 WS-SEQ-DISPLAY       PIC 9(12).                                       
       01 WS-DEBIT-ID          PIC X(13).                                       
       01 WS-CREDIT-ID         PIC X(13).                                       
       01 WS-OP-ACCOUNT        PIC X(13).                                       
       01 WS-OP-SOURCE         PIC X(13).                                       
       01 WS-OP-ID             PIC X(13).                                       
       01 WS-OP-DIRECTION      PIC X.                                           
       01 WS-OP-BALANCE        PIC S9(13)V99 COMP-3.                            
       01 WS-CREATED-AT        PIC X(26).                                       
       01 WS-SAVED-SQLCODE     PIC S9(9) COMP.                                  
       01 WS-SQLCODE-DISPLAY   PIC -ZZZZZZZZ9.                                  
       01 WS-UOW-CHANGED       PIC X VALUE 'N'.                                 
       01 WS-CICS-RESP         PIC S9(8) COMP.                                  
       LINKAGE SECTION.                                                         
       01 DFHCOMMAREA.                                                          
           COPY MBTRFCA.                                                        
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           IF EIBCALEN NOT = 203                                                
               EXEC CICS RETURN END-EXEC                                        
           END-IF                                                               
           MOVE TF-REQUEST-ID TO WS-REQUEST-ID                                  
           MOVE TF-FROM-ACCOUNT TO WS-FROM-ACCOUNT                              
           MOVE TF-TO-ACCOUNT TO WS-TO-ACCOUNT                                  
           MOVE TF-AMOUNT TO WS-AMOUNT                                          
           MOVE TF-DETAIL TO WS-DETAIL                                          
           MOVE SPACES TO TF-RESULT-CODE                                        
                          TF-DEBIT-TXN-ID                                       
                          TF-CREDIT-TXN-ID                                      
                          TF-CURRENCY                                           
                          TF-CREATED-AT                                         
                          TF-SQLCODE-TEXT                                       
                          TF-ERROR-TEXT                                         
           MOVE ZERO TO TF-FROM-BALANCE TF-TO-BALANCE                           
           MOVE 'N' TO WS-UOW-CHANGED                                           
           EVALUATE TRUE                                                        
               WHEN WS-REQUEST-ID = SPACES                                      
                   MOVE '0004' TO TF-RESULT-CODE                                
                   MOVE 'REQUEST ID REQUIRED' TO TF-ERROR-TEXT                  
               WHEN WS-FROM-ACCOUNT = SPACES                                    
                   MOVE '0004' TO TF-RESULT-CODE                                
                   MOVE 'SOURCE ACCOUNT REQUIRED'                               
                     TO TF-ERROR-TEXT                                           
               WHEN WS-TO-ACCOUNT = SPACES                                      
                   MOVE '0004' TO TF-RESULT-CODE                                
                   MOVE 'TARGET ACCOUNT REQUIRED'                               
                     TO TF-ERROR-TEXT                                           
               WHEN WS-FROM-ACCOUNT = WS-TO-ACCOUNT                             
                   MOVE '0004' TO TF-RESULT-CODE                                
                   MOVE 'SAME SOURCE AND TARGET'                                
                     TO TF-ERROR-TEXT                                           
               WHEN WS-AMOUNT NOT > ZERO                                        
                   MOVE '0004' TO TF-RESULT-CODE                                
                   MOVE 'INVALID AMOUNT' TO TF-ERROR-TEXT                       
               WHEN OTHER                                                       
                   PERFORM TRANSFER-FUNDS                                       
           END-EVALUATE                                                         
           EXEC CICS RETURN END-EXEC.                                           
       TRANSFER-FUNDS.                                                          
           PERFORM CHECK-DUPLICATE                                              
           IF TF-RESULT-CODE NOT = SPACES                                       
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           PERFORM CHECK-ACCOUNTS                                               
           IF TF-RESULT-CODE NOT = SPACES                                       
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           PERFORM DEBIT-SOURCE                                                 
           IF TF-RESULT-CODE NOT = SPACES                                       
               PERFORM ROLLBACK-UOW                                             
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           PERFORM CREDIT-TARGET                                                
           IF TF-RESULT-CODE NOT = SPACES                                       
               PERFORM ROLLBACK-UOW                                             
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           PERFORM GET-BALANCES                                                 
           IF TF-RESULT-CODE NOT = SPACES                                       
               PERFORM ROLLBACK-UOW                                             
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           PERFORM GENERATE-TXN-ID                                              
           IF TF-RESULT-CODE NOT = SPACES                                       
               PERFORM ROLLBACK-UOW                                             
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE WS-OP-ID TO WS-DEBIT-ID                                         
           MOVE WS-FROM-ACCOUNT TO WS-OP-ACCOUNT                                
           MOVE WS-TO-ACCOUNT TO WS-OP-SOURCE                                   
           MOVE WS-DEBIT-ID TO WS-OP-ID                                         
           MOVE 'D' TO WS-OP-DIRECTION                                          
           MOVE WS-FROM-BALANCE TO WS-OP-BALANCE                                
           PERFORM INSERT-LEDGER                                                
           IF TF-RESULT-CODE NOT = SPACES                                       
               PERFORM ROLLBACK-UOW                                             
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           PERFORM GENERATE-TXN-ID                                              
           IF TF-RESULT-CODE NOT = SPACES                                       
               PERFORM ROLLBACK-UOW                                             
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE WS-OP-ID TO WS-CREDIT-ID                                        
           MOVE WS-TO-ACCOUNT TO WS-OP-ACCOUNT                                  
           MOVE WS-FROM-ACCOUNT TO WS-OP-SOURCE                                 
           MOVE WS-CREDIT-ID TO WS-OP-ID                                        
           MOVE 'C' TO WS-OP-DIRECTION                                          
           MOVE WS-TO-BALANCE TO WS-OP-BALANCE                                  
           PERFORM INSERT-LEDGER                                                
           IF TF-RESULT-CODE NOT = SPACES                                       
               PERFORM ROLLBACK-UOW                                             
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           PERFORM READ-CREATED-AT                                              
           IF TF-RESULT-CODE NOT = SPACES                                       
               PERFORM ROLLBACK-UOW                                             
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           EXEC CICS SYNCPOINT RESP(WS-CICS-RESP)                               
           END-EXEC                                                             
           IF WS-CICS-RESP NOT = DFHRESP(NORMAL)                                
               MOVE '9999' TO TF-RESULT-CODE                                    
               MOVE 'CICS SYNCPOINT FAILED - CHECK UOW'                         
                 TO TF-ERROR-TEXT                                               
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE 'N' TO WS-UOW-CHANGED                                           
           MOVE WS-DEBIT-ID TO TF-DEBIT-TXN-ID                                  
           MOVE WS-CREDIT-ID TO TF-CREDIT-TXN-ID                                
           MOVE WS-CURRENCY TO TF-CURRENCY                                      
           MOVE WS-FROM-BALANCE TO TF-FROM-BALANCE                              
           MOVE WS-TO-BALANCE TO TF-TO-BALANCE                                  
           MOVE WS-CREATED-AT TO TF-CREATED-AT                                  
           MOVE '0000' TO TF-RESULT-CODE.                                       
       CHECK-DUPLICATE.                                                         
           MOVE SPACES TO WS-EXISTING-ID                                        
           EXEC SQL                                                             
               SELECT TXN_ID                                                    
                 INTO :WS-EXISTING-ID                                           
                 FROM MBANK.TRANSACTIONS                                        
                WHERE TXN_ACCOUNT_ID = :WS-FROM-ACCOUNT                         
                  AND TXN_REQUEST_ID = :WS-REQUEST-ID                           
           END-EXEC                                                             
           EVALUATE SQLCODE                                                     
               WHEN 0                                                           
                   MOVE '0004' TO TF-RESULT-CODE                                
                   MOVE 'DUPLICATE REQUEST' TO TF-ERROR-TEXT                    
               WHEN 100                                                         
                   CONTINUE                                                     
               WHEN OTHER                                                       
                   PERFORM DB2-ERROR                                            
           END-EVALUATE.                                                        
       CHECK-ACCOUNTS.                                                          
           EXEC SQL                                                             
               SELECT ACCOUNT_STATUS, ACCOUNT_CURRENCY,                         
                      ACCOUNT_BALANCE, ACCOUNT_OVERDRAFT,                       
                      ACCOUNT_BLOCKED                                           
                 INTO :WS-FROM-STATUS, :WS-CURRENCY,                            
                      :WS-FROM-BALANCE, :WS-OVERDRAFT,                          
                      :WS-BLOCKED                                               
                 FROM MBANK.ACCOUNTS                                            
                WHERE ACCOUNT_ID = :WS-FROM-ACCOUNT                             
           END-EXEC                                                             
           EVALUATE SQLCODE                                                     
               WHEN 0                                                           
                   CONTINUE                                                     
               WHEN 100                                                         
                   MOVE '0004' TO TF-RESULT-CODE                                
                   MOVE 'SOURCE ACCOUNT NOT FOUND'                              
                     TO TF-ERROR-TEXT                                           
                   EXIT PARAGRAPH                                               
               WHEN OTHER                                                       
                   PERFORM DB2-ERROR                                            
                   EXIT PARAGRAPH                                               
           END-EVALUATE                                                         
           IF WS-FROM-STATUS NOT = 'A'                                          
               MOVE '0004' TO TF-RESULT-CODE                                    
               MOVE 'SOURCE ACCOUNT NOT ACTIVE'                                 
                 TO TF-ERROR-TEXT                                               
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           EXEC SQL                                                             
               SELECT ACCOUNT_STATUS, ACCOUNT_CURRENCY                          
                 INTO :WS-TO-STATUS, :WS-TO-CURRENCY                            
                 FROM MBANK.ACCOUNTS                                            
                WHERE ACCOUNT_ID = :WS-TO-ACCOUNT                               
           END-EXEC                                                             
           EVALUATE SQLCODE                                                     
               WHEN 0                                                           
                   CONTINUE                                                     
               WHEN 100                                                         
                   MOVE '0004' TO TF-RESULT-CODE                                
                   MOVE 'TARGET ACCOUNT NOT FOUND'                              
                     TO TF-ERROR-TEXT                                           
                   EXIT PARAGRAPH                                               
               WHEN OTHER                                                       
                   PERFORM DB2-ERROR                                            
                   EXIT PARAGRAPH                                               
           END-EVALUATE                                                         
           IF WS-TO-STATUS NOT = 'A'                                            
               MOVE '0004' TO TF-RESULT-CODE                                    
               MOVE 'TARGET ACCOUNT NOT ACTIVE'                                 
                 TO TF-ERROR-TEXT                                               
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF WS-CURRENCY NOT = WS-TO-CURRENCY                                  
               MOVE '0004' TO TF-RESULT-CODE                                    
               MOVE 'CURRENCY MISMATCH' TO TF-ERROR-TEXT                        
           END-IF.                                                              
       DEBIT-SOURCE.                                                            
           EXEC SQL                                                             
               UPDATE MBANK.ACCOUNTS                                            
                  SET ACCOUNT_BALANCE =                                         
                        ACCOUNT_BALANCE - :WS-AMOUNT,                           
                      ACCOUNT_UPDATED_AT = CURRENT TIMESTAMP                    
                WHERE ACCOUNT_ID = :WS-FROM-ACCOUNT                             
                  AND ACCOUNT_STATUS = "A"                                      
                  AND ACCOUNT_CURRENCY = :WS-CURRENCY                           
                  AND ACCOUNT_BALANCE + ACCOUNT_OVERDRAFT                       
                      - ACCOUNT_BLOCKED >= :WS-AMOUNT                           
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
               PERFORM DB2-ERROR                                                
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE SQLERRD(3) TO WS-ROWS                                           
           IF WS-ROWS = ZERO                                                    
               MOVE '0004' TO TF-RESULT-CODE                                    
               MOVE 'SOURCE FUNDS OR STATUS CHANGED'                            
                 TO TF-ERROR-TEXT                                               
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE 'Y' TO WS-UOW-CHANGED.                                          
       CREDIT-TARGET.                                                           
           EXEC SQL                                                             
               UPDATE MBANK.ACCOUNTS                                            
                  SET ACCOUNT_BALANCE =                                         
                        ACCOUNT_BALANCE + :WS-AMOUNT,                           
                      ACCOUNT_UPDATED_AT = CURRENT TIMESTAMP                    
                WHERE ACCOUNT_ID = :WS-TO-ACCOUNT                               
                  AND ACCOUNT_STATUS = "A"                                      
                  AND ACCOUNT_CURRENCY = :WS-CURRENCY                           
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
               PERFORM DB2-ERROR                                                
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE SQLERRD(3) TO WS-ROWS                                           
           IF WS-ROWS = ZERO                                                    
               MOVE '0004' TO TF-RESULT-CODE                                    
               MOVE 'TARGET STATUS OR CURRENCY CHANGED'                         
                 TO TF-ERROR-TEXT                                               
           END-IF.                                                              
       GET-BALANCES.                                                            
           EXEC SQL                                                             
               SELECT ACCOUNT_BALANCE                                           
                 INTO :WS-FROM-BALANCE                                          
                 FROM MBANK.ACCOUNTS                                            
                WHERE ACCOUNT_ID = :WS-FROM-ACCOUNT                             
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
               PERFORM DB2-ERROR                                                
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           EXEC SQL                                                             
               SELECT ACCOUNT_BALANCE                                           
                 INTO :WS-TO-BALANCE                                            
                 FROM MBANK.ACCOUNTS                                            
                WHERE ACCOUNT_ID = :WS-TO-ACCOUNT                               
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
               PERFORM DB2-ERROR                                                
           END-IF.                                                              
       GENERATE-TXN-ID.                                                         
           EXEC SQL                                                             
               SET :WS-SEQ-NUM =                                                
                   NEXT VALUE FOR MBANK.TRANSACTION_SEQ                         
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
               PERFORM DB2-ERROR                                                
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE WS-SEQ-NUM TO WS-SEQ-DISPLAY                                    
           MOVE 'T' TO WS-OP-ID(1:1)                                            
           MOVE WS-SEQ-DISPLAY TO WS-OP-ID(2:12).                               
       INSERT-LEDGER.                                                           
           EXEC SQL                                                             
               INSERT INTO MBANK.TRANSACTIONS                                   
                   (TXN_STATUS, TXN_ACCOUNT_ID, TXN_ID,                         
                    TXN_DIRECTION, TXN_TYPE, TXN_CURRENCY,                      
                    TXN_AMOUNT, TXN_BALANCE_AFTER,                              
                    TXN_DETAIL, TXN_SOURCE_ID,                                  
                    TXN_REQUEST_ID, TXN_CREATED_AT)                             
               VALUES                                                           
                   ("C", :WS-OP-ACCOUNT, :WS-OP-ID,                             
                    :WS-OP-DIRECTION, "TR", :WS-CURRENCY,                       
                    :WS-AMOUNT, :WS-OP-BALANCE,                                 
                    :WS-DETAIL, :WS-OP-SOURCE,                                  
                    :WS-REQUEST-ID, CURRENT TIMESTAMP)                          
           END-EXEC                                                             
           EVALUATE SQLCODE                                                     
               WHEN 0                                                           
                   CONTINUE                                                     
               WHEN -803                                                        
                   MOVE '0004' TO TF-RESULT-CODE                                
                   MOVE 'DUPLICATE REQUEST OR TXN ID'                           
                     TO TF-ERROR-TEXT                                           
               WHEN OTHER                                                       
                   PERFORM DB2-ERROR                                            
           END-EVALUATE.                                                        
       READ-CREATED-AT.                                                         
           EXEC SQL                                                             
               SELECT CHAR(TXN_CREATED_AT)                                      
                 INTO :WS-CREATED-AT                                            
                 FROM MBANK.TRANSACTIONS                                        
                WHERE TXN_ACCOUNT_ID = :WS-FROM-ACCOUNT                         
                  AND TXN_ID = :WS-DEBIT-ID                                     
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
               PERFORM DB2-ERROR                                                
           END-IF.                                                              
       ROLLBACK-UOW.                                                            
           IF WS-UOW-CHANGED = 'Y'                                              
               EXEC CICS SYNCPOINT ROLLBACK END-EXEC                            
               MOVE 'N' TO WS-UOW-CHANGED                                       
           END-IF                                                               
           MOVE SPACES TO TF-DEBIT-TXN-ID                                       
                          TF-CREDIT-TXN-ID                                      
                          TF-CURRENCY                                           
                          TF-CREATED-AT                                         
           MOVE ZERO TO TF-FROM-BALANCE TF-TO-BALANCE.                          
       DB2-ERROR.                                                               
           MOVE SQLCODE TO WS-SAVED-SQLCODE                                     
           MOVE '9999' TO TF-RESULT-CODE                                        
           MOVE WS-SAVED-SQLCODE TO WS-SQLCODE-DISPLAY                          
           MOVE WS-SQLCODE-DISPLAY TO TF-SQLCODE-TEXT                           
           MOVE 'DB2 ERROR' TO TF-ERROR-TEXT.                                   
