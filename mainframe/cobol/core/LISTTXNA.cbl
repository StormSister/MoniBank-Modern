       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. LISTTXNA.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           EXEC SQL INCLUDE SQLCA END-EXEC.                                     
           COPY MBATXNCA.                                                       
       01 WS-START-TS         PIC X(26).                                        
       01 WS-START-ID         PIC X(13).                                        
       01 WS-FIRST-PAGE       PIC S9(4) COMP.                                   
       01 WS-TXN-ID           PIC X(13).                                        
       01 WS-ACCOUNT-ID       PIC X(13).                                        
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
       01 DFHCOMMAREA         PIC X(1437).                                      
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           IF EIBCALEN NOT = LENGTH OF MBATXNCA                                 
               EXEC CICS RETURN END-EXEC                                        
           END-IF                                                               
           MOVE DFHCOMMAREA TO MBATXNCA                                         
           MOVE AT-START-TS TO WS-START-TS                                      
           MOVE AT-START-ID TO WS-START-ID                                      
           INSPECT WS-START-TS                                                  
               REPLACING ALL X'00' BY SPACE                                     
           INSPECT WS-START-ID                                                  
               REPLACING ALL X'00' BY SPACE                                     
           MOVE ZERO TO WS-FIRST-PAGE                                           
           IF WS-START-TS = SPACES                                              
               AND WS-START-ID = SPACES                                         
               MOVE 1 TO WS-FIRST-PAGE                                          
           END-IF                                                               
           INITIALIZE MBATXNCA                                                  
           MOVE '0000' TO AT-RESULT-CODE                                        
           MOVE 'N' TO AT-HAS-MORE                                              
           IF WS-FIRST-PAGE = ZERO                                              
               IF WS-START-TS = SPACES                                          
                   OR WS-START-ID = SPACES                                      
                   MOVE '0004' TO AT-RESULT-CODE                                
                   MOVE 'INVALID PAGE CURSOR'                                   
                     TO AT-ERROR-TEXT                                           
                   PERFORM RETURN-RESULT                                        
               END-IF                                                           
           END-IF                                                               
           EXEC SQL                                                             
               DECLARE TXNACUR CURSOR FOR                                       
               SELECT TXN_ID,                                                   
                      TXN_ACCOUNT_ID,                                           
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
                WHERE (                                                         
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
               OPEN TXNACUR                                                     
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
               PERFORM DB2-ERROR                                                
               PERFORM RETURN-RESULT                                            
           END-IF                                                               
           PERFORM FETCH-TRANSACTIONS                                           
           EXEC SQL                                                             
               CLOSE TXNACUR                                                    
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
               PERFORM DB2-ERROR                                                
           END-IF                                                               
           PERFORM RETURN-RESULT.                                               
       FETCH-TRANSACTIONS.                                                      
           PERFORM UNTIL AT-RETURNED-COUNT >= 10                                
               PERFORM FETCH-ONE                                                
               EVALUATE SQLCODE                                                 
                   WHEN 0                                                       
                       ADD 1 TO AT-RETURNED-COUNT                               
                       MOVE AT-RETURNED-COUNT TO WS-I                           
                       MOVE WS-TXN-ID TO AT-TXN-ID(WS-I)                        
                       MOVE WS-ACCOUNT-ID                                       
                         TO AT-ACCOUNT-ID(WS-I)                                 
                       MOVE WS-TXN-TYPE TO AT-TXN-TYPE(WS-I)                    
                       MOVE WS-DIRECTION                                        
                         TO AT-DIRECTION(WS-I)                                  
                       MOVE WS-STATUS TO AT-STATUS(WS-I)                        
                       MOVE WS-CURRENCY                                         
                         TO AT-CURRENCY(WS-I)                                   
                       MOVE WS-AMOUNT TO AT-AMOUNT(WS-I)                        
                       MOVE WS-BALANCE                                          
                         TO AT-BALANCE-AFTER(WS-I)                              
                       MOVE WS-DETAIL TO AT-DETAIL(WS-I)                        
                       MOVE WS-SOURCE-ID                                        
                         TO AT-SOURCE-ID(WS-I)                                  
                       MOVE WS-REQUEST-ID                                       
                         TO AT-REQUEST-ID(WS-I)                                 
                       MOVE WS-CREATED-AT                                       
                         TO AT-CREATED-AT(WS-I)                                 
                       MOVE WS-CREATED-AT TO AT-NEXT-TS                         
                       MOVE WS-TXN-ID TO AT-NEXT-ID                             
                   WHEN 100                                                     
                       EXIT PERFORM                                             
                   WHEN OTHER                                                   
                       PERFORM DB2-ERROR                                        
                       EXIT PERFORM                                             
               END-EVALUATE                                                     
           END-PERFORM                                                          
           IF AT-RESULT-CODE = '0000'                                           
               AND AT-RETURNED-COUNT = 10                                       
               PERFORM FETCH-ONE                                                
               EVALUATE SQLCODE                                                 
                   WHEN 0                                                       
                       MOVE 'Y' TO AT-HAS-MORE                                  
                   WHEN 100                                                     
                       MOVE 'N' TO AT-HAS-MORE                                  
                   WHEN OTHER                                                   
                       PERFORM DB2-ERROR                                        
               END-EVALUATE                                                     
           END-IF.                                                              
       FETCH-ONE.                                                               
           MOVE SPACES TO WS-TXN-ID                                             
                          WS-ACCOUNT-ID                                         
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
               FETCH TXNACUR                                                    
                INTO :WS-TXN-ID,                                                
                     :WS-ACCOUNT-ID,                                            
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
           MOVE '9999' TO AT-RESULT-CODE                                        
           MOVE SQLCODE TO WS-SQLCODE-DISPLAY                                   
           MOVE WS-SQLCODE-DISPLAY TO AT-SQLCODE-TEXT                           
           MOVE 'DB2 ERROR' TO AT-ERROR-TEXT                                    
           MOVE ZERO TO AT-RETURNED-COUNT                                       
           MOVE 'N' TO AT-HAS-MORE                                              
           MOVE SPACES TO AT-NEXT-TS AT-NEXT-ID                                 
           PERFORM VARYING WS-I FROM 1 BY 1                                     
               UNTIL WS-I > 10                                                  
               INITIALIZE AT-TRANSACTIONS(WS-I)                                 
           END-PERFORM.                                                         
       RETURN-RESULT.                                                           
           MOVE MBATXNCA TO DFHCOMMAREA                                         
           EXEC CICS RETURN END-EXEC.                                           
