       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. SETCARDC.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           EXEC SQL INCLUDE SQLCA END-EXEC.                                     
       01 WS-CARD-ID          PIC X(13).                                        
       01 WS-CHANGE-STATUS    PIC X.                                            
       01 WS-CHANGE-LIMIT     PIC X.                                            
       01 WS-NEW-STATUS       PIC X.                                            
       01 WS-NEW-LIMIT        PIC S9(13)V99 COMP-3.                             
       01 WS-OLD-STATUS       PIC X.                                            
       01 WS-ACCOUNT-ID       PIC X(13).                                        
       01 WS-CUSTOMER-ID      PIC X(13).                                        
       01 WS-CARD-NUMBER      PIC X(16).                                        
       01 WS-CARD-STATUS      PIC X.                                            
       01 WS-CARD-TYPE        PIC X.                                            
       01 WS-NETWORK          PIC X(2).                                         
       01 WS-EXPIRY           PIC X(6).                                         
       01 WS-DAILY-LIMIT      PIC S9(13)V99 COMP-3.                             
       01 WS-DAILY-SPENT      PIC S9(13)V99 COMP-3.                             
       01 WS-SPENT-DATE       PIC X(10).                                        
       01 WS-CREATED-AT       PIC X(26).                                        
       01 WS-UPDATED-AT       PIC X(26).                                        
       01 WS-SQLCODE-EDIT     PIC -ZZZZZZZZ9.                                   
       LINKAGE SECTION.                                                         
       01 DFHCOMMAREA.                                                          
           COPY MBSCARCA.                                                       
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           IF EIBCALEN NOT = LENGTH OF DFHCOMMAREA                              
               EXEC CICS RETURN END-EXEC                                        
           END-IF                                                               
           MOVE SC-CARD-ID TO WS-CARD-ID                                        
           MOVE SC-CHANGE-STATUS TO WS-CHANGE-STATUS                            
           MOVE SC-CHANGE-LIMIT TO WS-CHANGE-LIMIT                              
           MOVE SC-NEW-STATUS TO WS-NEW-STATUS                                  
           MOVE SC-NEW-LIMIT TO WS-NEW-LIMIT                                    
           INITIALIZE DFHCOMMAREA                                               
           MOVE WS-CARD-ID TO SC-CARD-ID                                        
           MOVE WS-CHANGE-STATUS TO SC-CHANGE-STATUS                            
           MOVE WS-CHANGE-LIMIT TO SC-CHANGE-LIMIT                              
           MOVE WS-NEW-STATUS TO SC-NEW-STATUS                                  
           MOVE WS-NEW-LIMIT TO SC-NEW-LIMIT                                    
           EVALUATE TRUE                                                        
               WHEN WS-CARD-ID = SPACES                                         
                   MOVE '0004' TO SC-RESULT-CODE                                
                   MOVE 'CARD ID REQUIRED' TO SC-ERROR-TEXT                     
               WHEN WS-CHANGE-STATUS NOT = 'Y'                                  
                AND WS-CHANGE-STATUS NOT = 'N'                                  
                   MOVE '0004' TO SC-RESULT-CODE                                
                   MOVE 'INVALID STATUS FLAG' TO SC-ERROR-TEXT                  
               WHEN WS-CHANGE-LIMIT NOT = 'Y'                                   
                AND WS-CHANGE-LIMIT NOT = 'N'                                   
                   MOVE '0004' TO SC-RESULT-CODE                                
                   MOVE 'INVALID LIMIT FLAG' TO SC-ERROR-TEXT                   
               WHEN WS-CHANGE-STATUS = 'N'                                      
                AND WS-CHANGE-LIMIT = 'N'                                       
                   MOVE '0004' TO SC-RESULT-CODE                                
                   MOVE 'NO CHANGE REQUESTED' TO SC-ERROR-TEXT                  
               WHEN WS-CHANGE-STATUS = 'Y'                                      
                AND WS-NEW-STATUS NOT = 'A'                                     
                AND WS-NEW-STATUS NOT = 'I'                                     
                AND WS-NEW-STATUS NOT = 'B'                                     
                AND WS-NEW-STATUS NOT = 'C'                                     
                   MOVE '0004' TO SC-RESULT-CODE                                
                   MOVE 'INVALID CARD STATUS' TO SC-ERROR-TEXT                  
               WHEN WS-CHANGE-LIMIT = 'Y'                                       
                AND WS-NEW-LIMIT < ZERO                                         
                   MOVE '0004' TO SC-RESULT-CODE                                
                   MOVE 'INVALID DAILY LIMIT' TO SC-ERROR-TEXT                  
               WHEN OTHER                                                       
                   PERFORM CHECK-CARD                                           
           END-EVALUATE                                                         
           EXEC CICS RETURN END-EXEC.                                           
       CHECK-CARD.                                                              
           EXEC SQL                                                             
               SELECT CARD_STATUS                                               
                 INTO :WS-OLD-STATUS                                            
                 FROM MBANK.CARDS                                               
                WHERE CARD_ID = :WS-CARD-ID                                     
           END-EXEC                                                             
           EVALUATE SQLCODE                                                     
               WHEN 0                                                           
                   IF WS-OLD-STATUS = 'C'                                       
                       MOVE '0004' TO SC-RESULT-CODE                            
                       MOVE 'CARD ALREADY CLOSED'                               
                         TO SC-ERROR-TEXT                                       
                   ELSE                                                         
                       PERFORM UPDATE-CARD                                      
                   END-IF                                                       
               WHEN 100                                                         
                   MOVE '0004' TO SC-RESULT-CODE                                
                   MOVE 'CARD NOT FOUND' TO SC-ERROR-TEXT                       
               WHEN OTHER                                                       
                   PERFORM DB2-ERROR                                            
           END-EVALUATE.                                                        
       UPDATE-CARD.                                                             
           EVALUATE TRUE                                                        
               WHEN WS-CHANGE-STATUS = 'Y'                                      
                AND WS-CHANGE-LIMIT = 'Y'                                       
                   PERFORM UPDATE-BOTH                                          
               WHEN WS-CHANGE-STATUS = 'Y'                                      
                   PERFORM UPDATE-STATUS                                        
               WHEN WS-CHANGE-LIMIT = 'Y'                                       
                   PERFORM UPDATE-LIMIT                                         
           END-EVALUATE                                                         
           EVALUATE SQLCODE                                                     
               WHEN 0                                                           
                   PERFORM READ-CARD                                            
               WHEN 100                                                         
                   MOVE '0004' TO SC-RESULT-CODE                                
                   MOVE 'CARD CLOSED OR NOT FOUND'                              
                     TO SC-ERROR-TEXT                                           
               WHEN OTHER                                                       
                   PERFORM DB2-ERROR                                            
           END-EVALUATE.                                                        
       UPDATE-BOTH.                                                             
           EXEC SQL                                                             
               UPDATE MBANK.CARDS                                               
                  SET CARD_STATUS = :WS-NEW-STATUS,                             
                      CARD_DAILY_LIMIT = :WS-NEW-LIMIT,                         
                      CARD_UPDATED_AT = CURRENT TIMESTAMP                       
                WHERE CARD_ID = :WS-CARD-ID                                     
                  AND CARD_STATUS <> "C"                                        
           END-EXEC.                                                            
       UPDATE-STATUS.                                                           
           EXEC SQL                                                             
               UPDATE MBANK.CARDS                                               
                  SET CARD_STATUS = :WS-NEW-STATUS,                             
                      CARD_UPDATED_AT = CURRENT TIMESTAMP                       
                WHERE CARD_ID = :WS-CARD-ID                                     
                  AND CARD_STATUS <> "C"                                        
           END-EXEC.                                                            
       UPDATE-LIMIT.                                                            
           EXEC SQL                                                             
               UPDATE MBANK.CARDS                                               
                  SET CARD_DAILY_LIMIT = :WS-NEW-LIMIT,                         
                      CARD_UPDATED_AT = CURRENT TIMESTAMP                       
                WHERE CARD_ID = :WS-CARD-ID                                     
                  AND CARD_STATUS <> "C"                                        
           END-EXEC.                                                            
       READ-CARD.                                                               
           EXEC SQL                                                             
               SELECT CARD_STATUS,                                              
                      CARD_ACCOUNT_ID,                                          
                      CARD_CUSTOMER_ID,                                         
                      CARD_NUMBER,                                              
                      CARD_TYPE,                                                
                      CARD_NETWORK,                                             
                      CARD_EXPIRY,                                              
                      CARD_DAILY_LIMIT,                                         
                      CARD_DAILY_SPENT,                                         
                      CHAR(CARD_SPENT_DATE),                                    
                      CHAR(CARD_CREATED_AT),                                    
                      CHAR(CARD_UPDATED_AT)                                     
                 INTO :WS-CARD-STATUS,                                          
                      :WS-ACCOUNT-ID,                                           
                      :WS-CUSTOMER-ID,                                          
                      :WS-CARD-NUMBER,                                          
                      :WS-CARD-TYPE,                                            
                      :WS-NETWORK,                                              
                      :WS-EXPIRY,                                               
                      :WS-DAILY-LIMIT,                                          
                      :WS-DAILY-SPENT,                                          
                      :WS-SPENT-DATE,                                           
                      :WS-CREATED-AT,                                           
                      :WS-UPDATED-AT                                            
                 FROM MBANK.CARDS                                               
                WHERE CARD_ID = :WS-CARD-ID                                     
           END-EXEC                                                             
           IF SQLCODE = 0                                                       
               MOVE '0000' TO SC-RESULT-CODE                                    
               MOVE WS-ACCOUNT-ID TO SC-ACCOUNT-ID                              
               MOVE WS-CUSTOMER-ID TO SC-CUSTOMER-ID                            
               MOVE 'XXXXXXXXXXXX' TO SC-MASKED-NUMBER(1:12)                    
               MOVE WS-CARD-NUMBER(13:4)                                        
                 TO SC-MASKED-NUMBER(13:4)                                      
               MOVE WS-CARD-STATUS TO SC-CARD-STATUS                            
               MOVE WS-CARD-TYPE TO SC-CARD-TYPE                                
               MOVE WS-NETWORK TO SC-NETWORK                                    
               MOVE WS-EXPIRY TO SC-EXPIRY                                      
               MOVE WS-DAILY-LIMIT TO SC-DAILY-LIMIT                            
               MOVE WS-DAILY-SPENT TO SC-DAILY-SPENT                            
               MOVE WS-SPENT-DATE TO SC-SPENT-DATE                              
               MOVE WS-CREATED-AT TO SC-CREATED-AT                              
               MOVE WS-UPDATED-AT TO SC-UPDATED-AT                              
           ELSE                                                                 
               PERFORM DB2-ERROR                                                
               EXEC CICS SYNCPOINT ROLLBACK END-EXEC                            
           END-IF.                                                              
       DB2-ERROR.                                                               
           MOVE '9999' TO SC-RESULT-CODE                                        
           MOVE SQLCODE TO WS-SQLCODE-EDIT                                      
           MOVE WS-SQLCODE-EDIT TO SC-SQLCODE-TEXT                              
           MOVE 'DB2 ERROR' TO SC-ERROR-TEXT.                                   
