       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. ADDCARDC.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           EXEC SQL INCLUDE SQLCA END-EXEC.                                     
       01 WS-ACCOUNT-ID       PIC X(13).                                        
       01 WS-CARD-TYPE        PIC X.                                            
       01 WS-NETWORK          PIC X(2).                                         
       01 WS-EXPIRY           PIC X(6).                                         
       01 WS-DAILY-LIMIT      PIC S9(13)V99 COMP-3.                             
       01 WS-ACCOUNT-STATUS   PIC X.                                            
       01 WS-ACCOUNT-CUST-ID  PIC X(13).                                        
       01 WS-SEQ-NUM          PIC S9(12) COMP-3.                                
       01 WS-SEQ-DISPLAY      PIC 9(12).                                        
       01 WS-CARD-ID          PIC X(13).                                        
       01 WS-CARD-NUMBER      PIC X(16).                                        
       01 WS-CARD-STATUS      PIC X.                                            
       01 WS-DB2-ACCOUNT     PIC X(13).                                         
       01 WS-DB2-CUSTOMER    PIC X(13).                                         
       01 WS-DB2-TYPE        PIC X.                                             
       01 WS-DB2-NETWORK     PIC X(2).                                          
       01 WS-DB2-EXPIRY      PIC X(6).                                          
       01 WS-DB2-LIMIT       PIC S9(13)V99 COMP-3.                              
       01 WS-DB2-SPENT       PIC S9(13)V99 COMP-3.                              
       01 WS-SPENT-DATE      PIC X(10).                                         
       01 WS-CREATED-AT      PIC X(26).                                         
       01 WS-UPDATED-AT      PIC X(26).                                         
       01 WS-SQLCODE-EDIT    PIC -ZZZZZZZZ9.                                    
       LINKAGE SECTION.                                                         
       01 DFHCOMMAREA.                                                          
           COPY MBCRDCA.                                                        
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           IF EIBCALEN NOT = LENGTH OF DFHCOMMAREA                              
               EXEC CICS RETURN END-EXEC                                        
           END-IF                                                               
           MOVE CA-ACCOUNT-ID TO WS-ACCOUNT-ID                                  
           MOVE CA-CARD-TYPE TO WS-CARD-TYPE                                    
           MOVE CA-NETWORK TO WS-NETWORK                                        
           MOVE CA-EXPIRY TO WS-EXPIRY                                          
           MOVE CA-DAILY-LIMIT TO WS-DAILY-LIMIT                                
           INITIALIZE DFHCOMMAREA                                               
           MOVE WS-ACCOUNT-ID TO CA-ACCOUNT-ID                                  
           MOVE WS-CARD-TYPE TO CA-CARD-TYPE                                    
           MOVE WS-NETWORK TO CA-NETWORK                                        
           MOVE WS-EXPIRY TO CA-EXPIRY                                          
           MOVE WS-DAILY-LIMIT TO CA-DAILY-LIMIT                                
           EVALUATE TRUE                                                        
               WHEN WS-ACCOUNT-ID = SPACES                                      
                   MOVE '0004' TO CA-RESULT-CODE                                
                   MOVE 'ACCOUNT ID REQUIRED'                                   
                     TO CA-ERROR-TEXT                                           
               WHEN WS-CARD-TYPE NOT = 'D'                                      
                AND WS-CARD-TYPE NOT = 'C'                                      
                   MOVE '0004' TO CA-RESULT-CODE                                
                   MOVE 'INVALID CARD TYPE'                                     
                     TO CA-ERROR-TEXT                                           
               WHEN WS-NETWORK NOT = 'VI'                                       
                AND WS-NETWORK NOT = 'MC'                                       
                   MOVE '0004' TO CA-RESULT-CODE                                
                   MOVE 'INVALID CARD NETWORK'                                  
                     TO CA-ERROR-TEXT                                           
               WHEN WS-EXPIRY IS NOT NUMERIC                                    
                   MOVE '0004' TO CA-RESULT-CODE                                
                   MOVE 'INVALID EXPIRY YYYYMM'                                 
                     TO CA-ERROR-TEXT                                           
               WHEN WS-EXPIRY(5:2) < '01'                                       
                 OR WS-EXPIRY(5:2) > '12'                                       
                   MOVE '0004' TO CA-RESULT-CODE                                
                   MOVE 'INVALID EXPIRY MONTH'                                  
                     TO CA-ERROR-TEXT                                           
               WHEN WS-DAILY-LIMIT < ZERO                                       
                   MOVE '0004' TO CA-RESULT-CODE                                
                   MOVE 'INVALID DAILY LIMIT'                                   
                     TO CA-ERROR-TEXT                                           
               WHEN OTHER                                                       
                   PERFORM CHECK-ACCOUNT                                        
           END-EVALUATE                                                         
           EXEC CICS RETURN END-EXEC.                                           
       CHECK-ACCOUNT.                                                           
           EXEC SQL                                                             
               SELECT ACCOUNT_STATUS,                                           
                      ACCOUNT_CUSTOMER_ID                                       
                 INTO :WS-ACCOUNT-STATUS,                                       
                      :WS-ACCOUNT-CUST-ID                                       
                 FROM MBANK.ACCOUNTS                                            
                WHERE ACCOUNT_ID = :WS-ACCOUNT-ID                               
           END-EXEC                                                             
           EVALUATE SQLCODE                                                     
               WHEN 0                                                           
                   IF WS-ACCOUNT-STATUS = 'A'                                   
                       PERFORM CREATE-CARD                                      
                   ELSE                                                         
                       MOVE '0004' TO CA-RESULT-CODE                            
                       MOVE 'ACCOUNT NOT ACTIVE'                                
                         TO CA-ERROR-TEXT                                       
                   END-IF                                                       
               WHEN 100                                                         
                   MOVE '0004' TO CA-RESULT-CODE                                
                   MOVE 'ACCOUNT NOT FOUND'                                     
                     TO CA-ERROR-TEXT                                           
               WHEN OTHER                                                       
                   PERFORM DB2-ERROR                                            
           END-EVALUATE.                                                        
       CREATE-CARD.                                                             
           EXEC SQL                                                             
               SET :WS-SEQ-NUM =                                                
                   NEXT VALUE FOR MBANK.CARD_SEQ                                
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
               PERFORM DB2-ERROR                                                
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE WS-SEQ-NUM TO WS-SEQ-DISPLAY                                    
           MOVE 'K' TO WS-CARD-ID(1:1)                                          
           MOVE WS-SEQ-DISPLAY TO WS-CARD-ID(2:12)                              
           MOVE '9999' TO WS-CARD-NUMBER(1:4)                                   
           MOVE WS-SEQ-DISPLAY TO WS-CARD-NUMBER(5:12)                          
           EXEC SQL                                                             
               INSERT INTO MBANK.CARDS                                          
                   (CARD_STATUS,                                                
                    CARD_ID,                                                    
                    CARD_ACCOUNT_ID,                                            
                    CARD_CUSTOMER_ID,                                           
                    CARD_NUMBER,                                                
                    CARD_TYPE,                                                  
                    CARD_NETWORK,                                               
                    CARD_EXPIRY,                                                
                    CARD_DAILY_LIMIT,                                           
                    CARD_DAILY_SPENT,                                           
                    CARD_SPENT_DATE,                                            
                    CARD_CREATED_AT,                                            
                    CARD_UPDATED_AT)                                            
               VALUES                                                           
                   ("I",                                                        
                    :WS-CARD-ID,                                                
                    :WS-ACCOUNT-ID,                                             
                    :WS-ACCOUNT-CUST-ID,                                        
                    :WS-CARD-NUMBER,                                            
                    :WS-CARD-TYPE,                                              
                    :WS-NETWORK,                                                
                    :WS-EXPIRY,                                                 
                    :WS-DAILY-LIMIT,                                            
                    0.00,                                                       
                    CURRENT DATE,                                               
                    CURRENT TIMESTAMP,                                          
                    CURRENT TIMESTAMP)                                          
           END-EXEC                                                             
           EVALUATE SQLCODE                                                     
               WHEN 0                                                           
                   PERFORM READ-CREATED-CARD                                    
               WHEN -803                                                        
                   MOVE '0004' TO CA-RESULT-CODE                                
                   MOVE 'DUPLICATE CARD DATA'                                   
                     TO CA-ERROR-TEXT                                           
               WHEN OTHER                                                       
                   PERFORM DB2-ERROR                                            
           END-EVALUATE.                                                        
       READ-CREATED-CARD.                                                       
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
                      :WS-DB2-ACCOUNT,                                          
                      :WS-DB2-CUSTOMER,                                         
                      :WS-CARD-NUMBER,                                          
                      :WS-DB2-TYPE,                                             
                      :WS-DB2-NETWORK,                                          
                      :WS-DB2-EXPIRY,                                           
                      :WS-DB2-LIMIT,                                            
                      :WS-DB2-SPENT,                                            
                      :WS-SPENT-DATE,                                           
                      :WS-CREATED-AT,                                           
                      :WS-UPDATED-AT                                            
                 FROM MBANK.CARDS                                               
                WHERE CARD_ID = :WS-CARD-ID                                     
           END-EXEC                                                             
           IF SQLCODE = 0                                                       
               MOVE '0000' TO CA-RESULT-CODE                                    
               MOVE WS-CARD-ID TO CA-CARD-ID                                    
               MOVE WS-DB2-ACCOUNT TO CA-ACCOUNT-ID                             
               MOVE WS-DB2-CUSTOMER TO CA-CUSTOMER-ID                           
               MOVE WS-CARD-STATUS TO CA-CARD-STATUS                            
               MOVE 'XXXXXXXXXXXX' TO CA-MASKED-NUMBER(1:12)                    
               MOVE WS-CARD-NUMBER(13:4)                                        
                 TO CA-MASKED-NUMBER(13:4)                                      
               MOVE WS-DB2-TYPE TO CA-CARD-TYPE                                 
               MOVE WS-DB2-NETWORK TO CA-NETWORK                                
               MOVE WS-DB2-EXPIRY TO CA-EXPIRY                                  
               MOVE WS-DB2-LIMIT TO CA-DAILY-LIMIT                              
               MOVE WS-DB2-SPENT TO CA-DAILY-SPENT                              
               MOVE WS-SPENT-DATE TO CA-SPENT-DATE                              
               MOVE WS-CREATED-AT TO CA-CREATED-AT                              
               MOVE WS-UPDATED-AT TO CA-UPDATED-AT                              
           ELSE                                                                 
               PERFORM DB2-ERROR                                                
               EXEC CICS SYNCPOINT ROLLBACK END-EXEC                            
           END-IF.                                                              
       DB2-ERROR.                                                               
           MOVE '9999' TO CA-RESULT-CODE                                        
           MOVE SQLCODE TO WS-SQLCODE-EDIT                                      
           MOVE WS-SQLCODE-EDIT TO CA-SQLCODE-TEXT                              
           MOVE 'DB2 ERROR' TO CA-ERROR-TEXT.                                   
