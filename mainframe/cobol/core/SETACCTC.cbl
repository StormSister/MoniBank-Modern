       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. SETACCTC.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           EXEC SQL INCLUDE SQLCA END-EXEC.                                     
       01 WS-REQUEST-ID       PIC X(13).                                        
       01 WS-NEW-STATUS       PIC X.                                            
       01 WS-SQLCODE-DISPLAY  PIC -ZZZZZZZZ9.                                   
       01 WS-ACCOUNT-RECORD.                                                    
          05 WS-ACCOUNT-STATUS PIC X.                                           
          05 WS-ACCOUNT-ID     PIC X(13).                                       
          05 WS-CUSTOMER-ID    PIC X(13).                                       
          05 WS-IBAN           PIC X(34).                                       
          05 WS-ACCOUNT-TYPE   PIC X(2).                                        
          05 WS-CURRENCY       PIC X(3).                                        
          05 WS-BALANCE        PIC S9(13)V99 COMP-3.                            
          05 WS-OVERDRAFT      PIC S9(13)V99 COMP-3.                            
          05 WS-BLOCKED        PIC S9(13)V99 COMP-3.                            
          05 WS-CREATED-AT     PIC X(26).                                       
          05 WS-UPDATED-AT     PIC X(26).                                       
       LINKAGE SECTION.                                                         
       01 DFHCOMMAREA.                                                          
           COPY MBACCTCA.                                                       
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           IF EIBCALEN NOT = 249                                                
              EXEC CICS RETURN END-EXEC                                         
           END-IF                                                               
           MOVE AA-REQUEST-ID TO WS-REQUEST-ID                                  
           MOVE AA-ACCOUNT-STATUS TO WS-NEW-STATUS                              
           MOVE SPACES TO AA-RESULT-CODE                                        
                          AA-ACCOUNT-ID                                         
                          AA-CUSTOMER-ID                                        
                          AA-IBAN                                               
                          AA-ACCOUNT-TYPE                                       
                          AA-CURRENCY                                           
                          AA-CREATED-AT                                         
                          AA-UPDATED-AT                                         
                          AA-SQLCODE-TEXT                                       
                          AA-ERROR-TEXT                                         
           MOVE ZERO TO AA-BALANCE                                              
                        AA-OVERDRAFT                                            
                        AA-BLOCKED                                              
           EVALUATE TRUE                                                        
              WHEN WS-REQUEST-ID(1:1) NOT = 'A'                                 
              WHEN WS-REQUEST-ID(2:12) IS NOT NUMERIC                           
                 MOVE '0004' TO AA-RESULT-CODE                                  
                 MOVE 'INVALID ACCOUNT ID'                                      
                   TO AA-ERROR-TEXT                                             
              WHEN WS-NEW-STATUS NOT = 'A'                                      
               AND WS-NEW-STATUS NOT = 'I'                                      
                 MOVE '0004' TO AA-RESULT-CODE                                  
                 MOVE 'INVALID ACCOUNT STATUS'                                  
                   TO AA-ERROR-TEXT                                             
              WHEN OTHER                                                        
                 PERFORM READ-ACCOUNT                                           
           END-EVALUATE                                                         
           EXEC CICS RETURN END-EXEC.                                           
       READ-ACCOUNT.                                                            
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
                     :WS-ACCOUNT-ID,                                            
                     :WS-CUSTOMER-ID,                                           
                     :WS-IBAN,                                                  
                     :WS-ACCOUNT-TYPE,                                          
                     :WS-CURRENCY,                                              
                     :WS-BALANCE,                                               
                     :WS-OVERDRAFT,                                             
                     :WS-BLOCKED,                                               
                     :WS-CREATED-AT,                                            
                     :WS-UPDATED-AT                                             
                FROM MBANK.ACCOUNTS                                             
               WHERE ACCOUNT_ID = :WS-REQUEST-ID                                
           END-EXEC                                                             
           EVALUATE SQLCODE                                                     
              WHEN 0                                                            
                 PERFORM UPDATE-ACCOUNT                                         
              WHEN 100                                                          
                 MOVE '0100' TO AA-RESULT-CODE                                  
                 MOVE 'ACCOUNT NOT FOUND'                                       
                   TO AA-ERROR-TEXT                                             
              WHEN OTHER                                                        
                 PERFORM DB2-ERROR                                              
           END-EVALUATE.                                                        
       UPDATE-ACCOUNT.                                                          
           EXEC SQL                                                             
              UPDATE MBANK.ACCOUNTS                                             
                 SET ACCOUNT_STATUS = :WS-NEW-STATUS                            
               WHERE ACCOUNT_ID = :WS-REQUEST-ID                                
                 AND ACCOUNT_STATUS = :WS-ACCOUNT-STATUS                        
           END-EXEC                                                             
           EVALUATE TRUE                                                        
              WHEN SQLCODE = 0                                                  
               AND SQLERRD(3) = 1                                               
                 MOVE '0000' TO AA-RESULT-CODE                                  
                 MOVE WS-NEW-STATUS                                             
                   TO AA-ACCOUNT-STATUS                                         
                 MOVE WS-ACCOUNT-ID                                             
                   TO AA-ACCOUNT-ID                                             
                 MOVE WS-CUSTOMER-ID                                            
                   TO AA-CUSTOMER-ID                                            
                 MOVE WS-IBAN                                                   
                   TO AA-IBAN                                                   
                 MOVE WS-ACCOUNT-TYPE                                           
                   TO AA-ACCOUNT-TYPE                                           
                 MOVE WS-CURRENCY                                               
                   TO AA-CURRENCY                                               
                 MOVE WS-BALANCE                                                
                   TO AA-BALANCE                                                
                 MOVE WS-OVERDRAFT                                              
                   TO AA-OVERDRAFT                                              
                 MOVE WS-BLOCKED                                                
                   TO AA-BLOCKED                                                
                 MOVE WS-CREATED-AT                                             
                   TO AA-CREATED-AT                                             
                 MOVE WS-UPDATED-AT                                             
                   TO AA-UPDATED-AT                                             
              WHEN SQLCODE = 0                                                  
               AND SQLERRD(3) = 0                                               
                 MOVE '9999' TO AA-RESULT-CODE                                  
                 MOVE 'ACCOUNT STATUS CHANGED'                                  
                   TO AA-ERROR-TEXT                                             
              WHEN OTHER                                                        
                 PERFORM DB2-ERROR                                              
           END-EVALUATE.                                                        
       DB2-ERROR.                                                               
           MOVE '9999' TO AA-RESULT-CODE                                        
           MOVE SQLCODE TO WS-SQLCODE-DISPLAY                                   
           MOVE WS-SQLCODE-DISPLAY                                              
             TO AA-SQLCODE-TEXT                                                 
           MOVE 'DB2 ERROR' TO AA-ERROR-TEXT.                                   
