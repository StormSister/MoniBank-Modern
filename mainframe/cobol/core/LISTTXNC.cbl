       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. LISTTXNC.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           EXEC SQL INCLUDE SQLCA END-EXEC.                                     
           COPY MBLTXNCA.                                                       
       01 WS-ACCOUNT-ID       PIC X(13).                                        
       01 WS-START-TS         PIC X(26).                                        
       01 WS-START-ID         PIC X(13).                                        
       01 WS-FIRST-PAGE       PIC S9(4) COMP.                                   
       01 WS-TXN-ID           PIC X(13).                                        
       01 WS-TXN-TYPE         PIC X(2).                                         
       01 WS-DIRECTION        PIC X.                                            
       01 WS-STATUS           PIC X.                                            
       01 WS-CURRENCY         PIC X(3).                                         
       01 WS-AMOUNT           PIC S9(13)V99 COMP-3.                             
       01 WS-BALANCE          PIC S9(13)V99 COMP-3.                             
       01 WS-DETAIL           PIC X(34).                                        
       01 WS-SOURCE-ID        PIC X(13).                                        
       01 WS-REQUEST-ID       PIC X(8).                                         
       01 WS-CREATED-AT       PIC X(26).                                        
       01 WS-I                PIC 9(4) COMP.                                    
       01 WS-SQLCODE-DISPLAY  PIC -ZZZZZZZZ9.                                   
       LINKAGE SECTION.                                                         
       01 DFHCOMMAREA         PIC X(1320).                                      
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           IF EIBCALEN NOT = LENGTH OF MBLTXNCA                                 
               EXEC CICS RETURN END-EXEC                                        
           END-IF                                                               
           MOVE DFHCOMMAREA TO MBLTXNCA                                         
           MOVE LT-ACCOUNT-ID TO WS-ACCOUNT-ID                                  
           MOVE LT-START-TS TO WS-START-TS                                      
           MOVE LT-START-ID TO WS-START-ID                                      
           INSPECT WS-START-TS                                                  
               REPLACING ALL X'00' BY SPACE                                     
           INSPECT WS-START-ID                                                  
               REPLACING ALL X'00' BY SPACE                                     
           MOVE ZERO TO WS-FIRST-PAGE                                           
           IF WS-START-TS = SPACES                                              
               AND WS-START-ID = SPACES                                         
               MOVE 1 TO WS-FIRST-PAGE                                          
           END-IF                                                               
           INITIALIZE MBLTXNCA                                                  
           MOVE WS-ACCOUNT-ID TO LT-ACCOUNT-ID                                  
           MOVE '0000' TO LT-RESULT-CODE                                        
           MOVE 'N' TO LT-HAS-MORE                                              
           IF WS-ACCOUNT-ID = SPACES                                            
               MOVE '0004' TO LT-RESULT-CODE                                    
               MOVE 'ACCOUNT ID REQUIRED'                                       
                 TO LT-ERROR-TEXT                                               
               PERFORM RETURN-RESULT                                            
           END-IF                                                               
           IF WS-FIRST-PAGE = ZERO                                              
               IF WS-START-TS = SPACES                                          
                   OR WS-START-ID = SPACES                                      
                   MOVE '0004' TO LT-RESULT-CODE                                
                   MOVE 'INVALID PAGE CURSOR'                                   
                     TO LT-ERROR-TEXT                                           
                   PERFORM RETURN-RESULT                                        
               END-IF                                                           
           END-IF                                                               
           EXEC SQL                                                             
               DECLARE TXNCUR CURSOR FOR                                        
               SELECT TXN_ID,                                                   
                      TXN_TYPE,                                                 
                      TXN_DIRECTION,                                            
                      TXN_STATUS,                                               
                      TXN_CURRENCY,                                             
                      TXN_AMOUNT,                                               
                      TXN_BALANCE_AFTER,                                        
                      TXN_DETAIL,                                               
                      TXN_SOURCE_ID,                                            
                      TXN_REQUEST_ID,                                           
                      CHAR(TXN_CREATED_AT)                                      
                 FROM MBANK.TRANSACTIONS                                        
                WHERE TXN_ACCOUNT_ID = :WS-ACCOUNT-ID                           
                  AND (                                                         
                    :WS-FIRST-PAGE = 1                                          
                    OR CHAR(TXN_CREATED_AT) < :WS-START-TS                      
                    OR (                                                        
                      CHAR(TXN_CREATED_AT) = :WS-START-TS                       
                      AND TXN_ID < :WS-START-ID                                 
                    )                                                           
                  )                                                             
                ORDER BY TXN_CREATED_AT DESC, TXN_ID DESC                       
           END-EXEC                                                             
           EXEC SQL                                                             
               OPEN TXNCUR                                                      
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
               PERFORM DB2-ERROR                                                
               PERFORM RETURN-RESULT                                            
           END-IF                                                               
           PERFORM FETCH-TRANSACTIONS                                           
           EXEC SQL                                                             
               CLOSE TXNCUR                                                     
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
               PERFORM DB2-ERROR                                                
           END-IF                                                               
           PERFORM RETURN-RESULT.                                               
       FETCH-TRANSACTIONS.                                                      
           PERFORM UNTIL LT-RETURNED-COUNT >= 10                                
               PERFORM FETCH-ONE                                                
               EVALUATE SQLCODE                                                 
                   WHEN 0                                                       
                       ADD 1 TO LT-RETURNED-COUNT                               
                       MOVE LT-RETURNED-COUNT TO WS-I                           
                       MOVE WS-TXN-ID TO LT-TXN-ID(WS-I)                        
                       MOVE WS-TXN-TYPE                                         
                         TO LT-TXN-TYPE(WS-I)                                   
                       MOVE WS-DIRECTION                                        
                         TO LT-DIRECTION(WS-I)                                  
                       MOVE WS-STATUS TO LT-STATUS(WS-I)                        
                       MOVE WS-CURRENCY                                         
                         TO LT-CURRENCY(WS-I)                                   
                       MOVE WS-AMOUNT TO LT-AMOUNT(WS-I)                        
                       MOVE WS-BALANCE                                          
                         TO LT-BALANCE-AFTER(WS-I)                              
                       MOVE WS-DETAIL TO LT-DETAIL(WS-I)                        
                       MOVE WS-SOURCE-ID                                        
                         TO LT-SOURCE-ID(WS-I)                                  
                       MOVE WS-REQUEST-ID                                       
                         TO LT-REQUEST-ID(WS-I)                                 
                       MOVE WS-CREATED-AT                                       
                         TO LT-CREATED-AT(WS-I)                                 
                       MOVE WS-CREATED-AT TO LT-NEXT-TS                         
                       MOVE WS-TXN-ID TO LT-NEXT-ID                             
                   WHEN 100                                                     
                       EXIT PERFORM                                             
                   WHEN OTHER                                                   
                       PERFORM DB2-ERROR                                        
                       EXIT PERFORM                                             
               END-EVALUATE                                                     
           END-PERFORM                                                          
           IF LT-RESULT-CODE = '0000'                                           
               AND LT-RETURNED-COUNT = 10                                       
               PERFORM FETCH-ONE                                                
               EVALUATE SQLCODE                                                 
                   WHEN 0                                                       
                       MOVE 'Y' TO LT-HAS-MORE                                  
                   WHEN 100                                                     
                       MOVE 'N' TO LT-HAS-MORE                                  
                   WHEN OTHER                                                   
                       PERFORM DB2-ERROR                                        
               END-EVALUATE                                                     
           END-IF.                                                              
       FETCH-ONE.                                                               
           MOVE SPACES TO WS-TXN-ID                                             
                          WS-TXN-TYPE                                           
                          WS-DIRECTION                                          
                          WS-STATUS                                             
                          WS-CURRENCY                                           
                          WS-DETAIL                                             
                          WS-SOURCE-ID                                          
                          WS-REQUEST-ID                                         
                          WS-CREATED-AT                                         
           MOVE ZERO TO WS-AMOUNT WS-BALANCE                                    
           EXEC SQL                                                             
               FETCH TXNCUR                                                     
                INTO :WS-TXN-ID,                                                
                     :WS-TXN-TYPE,                                              
                     :WS-DIRECTION,                                             
                     :WS-STATUS,                                                
                     :WS-CURRENCY,                                              
                     :WS-AMOUNT,                                                
                     :WS-BALANCE,                                               
                     :WS-DETAIL,                                                
                     :WS-SOURCE-ID,                                             
                     :WS-REQUEST-ID,                                            
                     :WS-CREATED-AT                                             
           END-EXEC.                                                            
       DB2-ERROR.                                                               
           MOVE '9999' TO LT-RESULT-CODE                                        
           MOVE SQLCODE TO WS-SQLCODE-DISPLAY                                   
           MOVE WS-SQLCODE-DISPLAY TO LT-SQLCODE-TEXT                           
           MOVE 'DB2 ERROR' TO LT-ERROR-TEXT                                    
           MOVE ZERO TO LT-RETURNED-COUNT                                       
           MOVE 'N' TO LT-HAS-MORE                                              
           MOVE SPACES TO LT-NEXT-TS LT-NEXT-ID                                 
           PERFORM VARYING WS-I FROM 1 BY 1                                     
               UNTIL WS-I > 10                                                  
               INITIALIZE LT-TRANSACTIONS(WS-I)                                 
           END-PERFORM.                                                         
       RETURN-RESULT.                                                           
           MOVE MBLTXNCA TO DFHCOMMAREA                                         
           EXEC CICS RETURN END-EXEC.                                           
