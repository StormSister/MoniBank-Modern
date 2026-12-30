       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. ADDACCTC.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           EXEC SQL INCLUDE SQLCA END-EXEC.                                     
       01 WS-ACCOUNT-ID       PIC X(13).                                        
       01 WS-SEQ-NUM          PIC S9(12) COMP-3.                                
       01 WS-SEQ-DISPLAY      PIC 9(12).                                        
       01 WS-CUSTOMER-ID      PIC X(13).                                        
       01 WS-ACCOUNT-TYPE     PIC X(2).                                         
       01 WS-CURRENCY         PIC X(3).                                         
       01 WS-CUSTOMER-STATUS  PIC X.                                            
       01 WS-SQLCODE-DISPLAY  PIC -ZZZZZZZZ9.                                   
       01 WS-IBAN-DATA.                                                         
          05 WS-BBAN          PIC X(26).                                        
          05 WS-CHECK-INPUT   PIC X(32).                                        
          05 WS-IBAN          PIC X(34).                                        
          05 WS-CHECK-DIGITS  PIC 99.                                           
          05 WS-NUM           PIC 9(5) COMP-5.                                  
          05 WS-QUOTIENT      PIC 9(5) COMP-5.                                  
          05 WS-REMAINDER     PIC 9(5) COMP-5.                                  
          05 WS-DIGIT         PIC 9 COMP.                                       
          05 WS-I             PIC 9(4) COMP.                                    
       01 WS-ACCOUNT-RECORD.                                                    
          05 WS-ACCOUNT-STATUS PIC X.                                           
          05 WS-ACCOUNT-DB2-ID PIC X(13).                                       
          05 WS-ACCOUNT-CUST-ID PIC X(13).                                      
          05 WS-ACCOUNT-IBAN   PIC X(34).                                       
          05 WS-ACCOUNT-DB2-TYPE PIC X(2).                                      
          05 WS-ACCOUNT-DB2-CURR PIC X(3).                                      
          05 WS-ACCOUNT-BALANCE                                                 
             PIC S9(13)V99 COMP-3.                                              
          05 WS-ACCOUNT-OVERDRAFT                                               
             PIC S9(13)V99 COMP-3.                                              
          05 WS-ACCOUNT-BLOCKED                                                 
             PIC S9(13)V99 COMP-3.                                              
          05 WS-ACCOUNT-CREATED PIC X(26).                                      
          05 WS-ACCOUNT-UPDATED PIC X(26).                                      
       LINKAGE SECTION.                                                         
       01 DFHCOMMAREA.                                                          
           COPY MBACCTCA.                                                       
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           IF EIBCALEN NOT = 249                                                
              EXEC CICS RETURN END-EXEC                                         
           END-IF                                                               
           MOVE AA-CUSTOMER-ID TO WS-CUSTOMER-ID                                
           MOVE AA-ACCOUNT-TYPE TO WS-ACCOUNT-TYPE                              
           MOVE AA-CURRENCY TO WS-CURRENCY                                      
           MOVE SPACES TO AA-REQUEST-ID                                         
                          AA-RESULT-CODE                                        
                          AA-ACCOUNT-STATUS                                     
                          AA-ACCOUNT-ID                                         
                          AA-IBAN                                               
                          AA-CREATED-AT                                         
                          AA-UPDATED-AT                                         
                          AA-SQLCODE-TEXT                                       
                          AA-ERROR-TEXT                                         
           MOVE ZERO TO AA-BALANCE                                              
                        AA-OVERDRAFT                                            
                        AA-BLOCKED                                              
           EVALUATE TRUE                                                        
              WHEN WS-CUSTOMER-ID = SPACES                                      
                 MOVE '0004' TO AA-RESULT-CODE                                  
                 MOVE 'CUSTOMER ID REQUIRED'                                    
                   TO AA-ERROR-TEXT                                             
              WHEN WS-ACCOUNT-TYPE NOT = '01'                                   
               AND WS-ACCOUNT-TYPE NOT = '02'                                   
                 MOVE '0004' TO AA-RESULT-CODE                                  
                 MOVE 'INVALID ACCOUNT TYPE'                                    
                   TO AA-ERROR-TEXT                                             
              WHEN WS-CURRENCY NOT = 'PLN'                                      
               AND WS-CURRENCY NOT = 'EUR'                                      
               AND WS-CURRENCY NOT = 'USD'                                      
                 MOVE '0004' TO AA-RESULT-CODE                                  
                 MOVE 'INVALID CURRENCY'                                        
                   TO AA-ERROR-TEXT                                             
              WHEN OTHER                                                        
                 PERFORM CHECK-CUSTOMER                                         
           END-EVALUATE                                                         
           EXEC CICS RETURN END-EXEC.                                           
       CHECK-CUSTOMER.                                                          
           EXEC SQL                                                             
              SELECT CUSTOMER_STATUS                                            
                INTO :WS-CUSTOMER-STATUS                                        
                FROM MBANK.CUSTOMERS                                            
               WHERE CUSTOMER_ID = :WS-CUSTOMER-ID                              
           END-EXEC                                                             
           EVALUATE SQLCODE                                                     
              WHEN 0                                                            
                 IF WS-CUSTOMER-STATUS = 'A'                                    
                    PERFORM CREATE-ACCOUNT                                      
                 ELSE                                                           
                    MOVE '0004' TO AA-RESULT-CODE                               
                    MOVE 'CUSTOMER NOT ACTIVE'                                  
                      TO AA-ERROR-TEXT                                          
                 END-IF                                                         
              WHEN 100                                                          
                 MOVE '0004' TO AA-RESULT-CODE                                  
                 MOVE 'CUSTOMER NOT FOUND'                                      
                   TO AA-ERROR-TEXT                                             
              WHEN OTHER                                                        
                 PERFORM DB2-ERROR                                              
           END-EVALUATE.                                                        
       CREATE-ACCOUNT.                                                          
           EXEC SQL                                                             
              SET :WS-SEQ-NUM =                                                 
                  NEXT VALUE FOR MBANK.ACCOUNT_SEQ                              
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
              PERFORM DB2-ERROR                                                 
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           MOVE WS-SEQ-NUM TO WS-SEQ-DISPLAY                                    
           MOVE 'A' TO WS-ACCOUNT-ID(1:1)                                       
           MOVE WS-SEQ-DISPLAY                                                  
             TO WS-ACCOUNT-ID(2:12)                                             
           PERFORM GENERATE-IBAN                                                
           EXEC SQL                                                             
              INSERT INTO MBANK.ACCOUNTS                                        
                 (ACCOUNT_ID,                                                   
                  ACCOUNT_CUSTOMER_ID,                                          
                  ACCOUNT_IBAN,                                                 
                  ACCOUNT_TYPE,                                                 
                  ACCOUNT_CURRENCY,                                             
                  ACCOUNT_BALANCE,                                              
                  ACCOUNT_OVERDRAFT,                                            
                  ACCOUNT_BLOCKED,                                              
                  ACCOUNT_CREATED_AT,                                           
                  ACCOUNT_UPDATED_AT)                                           
              VALUES                                                            
                 (:WS-ACCOUNT-ID,                                               
                  :WS-CUSTOMER-ID,                                              
                  :WS-IBAN,                                                     
                  :WS-ACCOUNT-TYPE,                                             
                  :WS-CURRENCY,                                                 
                  0.00,                                                         
                  0.00,                                                         
                  0.00,                                                         
                  CURRENT TIMESTAMP,                                            
                  CURRENT TIMESTAMP)                                            
           END-EXEC                                                             
           EVALUATE SQLCODE                                                     
              WHEN 0                                                            
                 PERFORM READ-CREATED-ACCOUNT                                   
              WHEN -803                                                         
                 MOVE '0004' TO AA-RESULT-CODE                                  
                 MOVE 'DUPLICATE ACCOUNT DATA'                                  
                   TO AA-ERROR-TEXT                                             
              WHEN OTHER                                                        
                 PERFORM DB2-ERROR                                              
           END-EVALUATE.                                                        
       GENERATE-IBAN.                                                           
           MOVE SPACES TO WS-BBAN                                               
                          WS-CHECK-INPUT                                        
                          WS-IBAN                                               
           STRING '99999999'                                                    
                  '000000'                                                      
                  WS-ACCOUNT-ID(2:12)                                           
                  DELIMITED BY SIZE                                             
             INTO WS-BBAN                                                       
           END-STRING                                                           
           MOVE WS-BBAN TO WS-CHECK-INPUT(1:26)                                 
           MOVE '252100' TO WS-CHECK-INPUT(27:6)                                
           MOVE ZERO TO WS-REMAINDER                                            
           PERFORM VARYING WS-I FROM 1 BY 1                                     
                   UNTIL WS-I > 32                                              
              COMPUTE WS-DIGIT =                                                
                 FUNCTION NUMVAL(                                               
                   WS-CHECK-INPUT(WS-I:1))                                      
              COMPUTE WS-NUM =                                                  
                 WS-REMAINDER * 10 + WS-DIGIT                                   
              DIVIDE WS-NUM BY 97                                               
                 GIVING WS-QUOTIENT                                             
                 REMAINDER WS-REMAINDER                                         
              END-DIVIDE                                                        
           END-PERFORM                                                          
           COMPUTE WS-CHECK-DIGITS =                                            
              98 - WS-REMAINDER                                                 
           STRING 'PL'                                                          
                  WS-CHECK-DIGITS                                               
                  WS-BBAN                                                       
                  DELIMITED BY SIZE                                             
             INTO WS-IBAN                                                       
           END-STRING.                                                          
       READ-CREATED-ACCOUNT.                                                    
           EXEC SQL                                                             
              SELECT ACCOUNT_STATUS,                                            
                     ACCOUNT_ID,                                                
                     ACCOUNT_CUSTOMER_ID,                                       
                     ACCOUNT_IBAN,                                              
                     ACCOUNT_TYPE,                                              
                     ACCOUNT_CURRENCY,                                          
                     ACCOUNT_BALANCE,                                           
                     ACCOUNT_OVERDRAFT,                                         
                     ACCOUNT_BLOCKED,                                           
                     CHAR(ACCOUNT_CREATED_AT),                                  
                     CHAR(ACCOUNT_UPDATED_AT)                                   
                INTO :WS-ACCOUNT-STATUS,                                        
                     :WS-ACCOUNT-DB2-ID,                                        
                     :WS-ACCOUNT-CUST-ID,                                       
                     :WS-ACCOUNT-IBAN,                                          
                     :WS-ACCOUNT-DB2-TYPE,                                      
                     :WS-ACCOUNT-DB2-CURR,                                      
                     :WS-ACCOUNT-BALANCE,                                       
                     :WS-ACCOUNT-OVERDRAFT,                                     
                     :WS-ACCOUNT-BLOCKED,                                       
                     :WS-ACCOUNT-CREATED,                                       
                     :WS-ACCOUNT-UPDATED                                        
                FROM MBANK.ACCOUNTS                                             
               WHERE ACCOUNT_ID = :WS-ACCOUNT-ID                                
           END-EXEC                                                             
           IF SQLCODE = 0                                                       
              MOVE '0000' TO AA-RESULT-CODE                                     
              MOVE WS-ACCOUNT-DB2-ID                                            
                TO AA-REQUEST-ID                                                
                   AA-ACCOUNT-ID                                                
              MOVE WS-ACCOUNT-STATUS                                            
                TO AA-ACCOUNT-STATUS                                            
              MOVE WS-ACCOUNT-CUST-ID                                           
                TO AA-CUSTOMER-ID                                               
              MOVE WS-ACCOUNT-IBAN                                              
                TO AA-IBAN                                                      
              MOVE WS-ACCOUNT-DB2-TYPE                                          
                TO AA-ACCOUNT-TYPE                                              
              MOVE WS-ACCOUNT-DB2-CURR                                          
                TO AA-CURRENCY                                                  
              MOVE WS-ACCOUNT-BALANCE                                           
                TO AA-BALANCE                                                   
              MOVE WS-ACCOUNT-OVERDRAFT                                         
                TO AA-OVERDRAFT                                                 
              MOVE WS-ACCOUNT-BLOCKED                                           
                TO AA-BLOCKED                                                   
              MOVE WS-ACCOUNT-CREATED                                           
                TO AA-CREATED-AT                                                
              MOVE WS-ACCOUNT-UPDATED                                           
                TO AA-UPDATED-AT                                                
           ELSE                                                                 
              PERFORM DB2-ERROR                                                 
              EXEC CICS SYNCPOINT ROLLBACK END-EXEC                             
           END-IF.                                                              
       DB2-ERROR.                                                               
           MOVE '9999' TO AA-RESULT-CODE                                        
           MOVE SQLCODE TO WS-SQLCODE-DISPLAY                                   
           MOVE WS-SQLCODE-DISPLAY                                              
             TO AA-SQLCODE-TEXT                                                 
           MOVE 'DB2 ERROR' TO AA-ERROR-TEXT.                                   
