       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. GETSTMT.                                                     
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           EXEC SQL INCLUDE SQLCA END-EXEC.                                     
           COPY MBSTMCA.                                                        
       01 WS-ACCOUNT-ID       PIC X(13).                                        
       01 WS-FROM-DATE        PIC X(10).                                        
       01 WS-TO-DATE          PIC X(10).                                        
       01 WS-START-TS         PIC X(26).                                        
       01 WS-START-ID         PIC X(13).                                        
       01 WS-FIRST-PAGE       PIC S9(4) COMP.                                   
       01 WS-CHECK-DATE       PIC S9(4) COMP.                                   
       01 WS-CURRENT-BAL      PIC S9(13)V99 COMP-3.                             
       01 WS-SINCE-NET        PIC S9(13)V99 COMP-3.                             
       01 WS-AFTER-NET        PIC S9(13)V99 COMP-3.                             
       01 WS-ACCT-CURRENCY    PIC X(3).                                         
       01 WS-ACCT-STATUS      PIC X.                                            
       01 WS-CUSTOMER-ID      PIC X(13).                                        
       01 WS-IBAN             PIC X(34).                                        
       01 WS-CREDIT-TOTAL     PIC S9(13)V99 COMP-3.                             
       01 WS-DEBIT-TOTAL      PIC S9(13)V99 COMP-3.                             
       01 WS-CREDIT-COUNT     PIC S9(9) COMP-5.                                 
       01 WS-DEBIT-COUNT      PIC S9(9) COMP-5.                                 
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
       01 DFHCOMMAREA         PIC X(1431).                                      
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           IF EIBCALEN NOT = LENGTH OF MBSTMCA                                  
               EXEC CICS RETURN END-EXEC                                        
           END-IF                                                               
           MOVE DFHCOMMAREA TO MBSTMCA                                          
           MOVE SM-ACCOUNT-ID TO WS-ACCOUNT-ID                                  
           MOVE SM-FROM-DATE TO WS-FROM-DATE                                    
           MOVE SM-TO-DATE TO WS-TO-DATE                                        
           MOVE SM-START-TS TO WS-START-TS                                      
           MOVE SM-START-ID TO WS-START-ID                                      
           INSPECT WS-START-TS                                                  
               REPLACING ALL X'00' BY SPACE                                     
           INSPECT WS-START-ID                                                  
               REPLACING ALL X'00' BY SPACE                                     
           MOVE ZERO TO WS-FIRST-PAGE                                           
           IF WS-START-TS = SPACES                                              
               AND WS-START-ID = SPACES                                         
               MOVE 1 TO WS-FIRST-PAGE                                          
           END-IF                                                               
           INITIALIZE MBSTMCA                                                   
           MOVE WS-ACCOUNT-ID TO SM-ACCOUNT-ID                                  
           MOVE WS-FROM-DATE TO SM-FROM-DATE                                    
           MOVE WS-TO-DATE TO SM-TO-DATE                                        
           MOVE '0000' TO SM-RESULT-CODE                                        
           MOVE 'N' TO SM-HAS-MORE                                              
           IF WS-ACCOUNT-ID = SPACES                                            
               MOVE '0004' TO SM-RESULT-CODE                                    
               MOVE 'ACCOUNT ID REQUIRED' TO SM-ERROR-TEXT                      
               PERFORM RETURN-RESULT                                            
           END-IF                                                               
           IF WS-FROM-DATE = SPACES                                             
               OR WS-TO-DATE = SPACES                                           
               MOVE '0004' TO SM-RESULT-CODE                                    
               MOVE 'DATE RANGE REQUIRED' TO SM-ERROR-TEXT                      
               PERFORM RETURN-RESULT                                            
           END-IF                                                               
           IF WS-FIRST-PAGE = ZERO                                              
               IF WS-START-TS = SPACES                                          
                   OR WS-START-ID = SPACES                                      
                   MOVE '0004' TO SM-RESULT-CODE                                
                   MOVE 'INVALID PAGE CURSOR'                                   
                     TO SM-ERROR-TEXT                                           
                   PERFORM RETURN-RESULT                                        
               END-IF                                                           
           END-IF                                                               
           PERFORM VALIDATE-DATES                                               
           IF SM-RESULT-CODE NOT = '0000'                                       
               PERFORM RETURN-RESULT                                            
           END-IF                                                               
           PERFORM READ-ACCOUNT                                                 
           IF SM-RESULT-CODE NOT = '0000'                                       
               PERFORM RETURN-RESULT                                            
           END-IF                                                               
           PERFORM CALCULATE-SUMMARY                                            
           IF SM-RESULT-CODE NOT = '0000'                                       
               PERFORM RETURN-RESULT                                            
           END-IF                                                               
           PERFORM FETCH-STATEMENT                                              
           PERFORM RETURN-RESULT.                                               
       VALIDATE-DATES.                                                          
           MOVE ZERO TO WS-CHECK-DATE                                           
           EXEC SQL                                                             
               SELECT 1                                                         
                 INTO :WS-CHECK-DATE                                            
                 FROM SYSIBM.SYSDUMMY1                                          
                WHERE DATE(:WS-FROM-DATE)                                       
                   <= DATE(:WS-TO-DATE)                                         
           END-EXEC                                                             
           EVALUATE SQLCODE                                                     
               WHEN 0 CONTINUE                                                  
               WHEN 100                                                         
                   MOVE '0004' TO SM-RESULT-CODE                                
                   MOVE 'FROM DATE AFTER TO DATE'                               
                     TO SM-ERROR-TEXT                                           
               WHEN -180                                                        
                   MOVE '0004' TO SM-RESULT-CODE                                
                   MOVE 'INVALID DATE FORMAT'                                   
                     TO SM-ERROR-TEXT                                           
               WHEN -181                                                        
                   MOVE '0004' TO SM-RESULT-CODE                                
                   MOVE 'INVALID DATE VALUE'                                    
                     TO SM-ERROR-TEXT                                           
               WHEN OTHER PERFORM DB2-ERROR                                     
           END-EVALUATE.                                                        
       READ-ACCOUNT.                                                            
           EXEC SQL                                                             
               SELECT ACCOUNT_BALANCE,                                          
                      ACCOUNT_CURRENCY,                                         
                      ACCOUNT_STATUS,                                           
                      ACCOUNT_CUSTOMER_ID,                                      
                      ACCOUNT_IBAN                                              
                 INTO :WS-CURRENT-BAL,                                          
                      :WS-ACCT-CURRENCY,                                        
                      :WS-ACCT-STATUS,                                          
                      :WS-CUSTOMER-ID,                                          
                      :WS-IBAN                                                  
                 FROM MBANK.ACCOUNTS                                            
                WHERE ACCOUNT_ID = :WS-ACCOUNT-ID                               
           END-EXEC                                                             
           EVALUATE SQLCODE                                                     
               WHEN 0                                                           
                   MOVE WS-ACCT-CURRENCY TO SM-CURRENCY                         
                   MOVE WS-ACCT-STATUS                                          
                     TO SM-ACCOUNT-STATUS                                       
                   MOVE WS-CUSTOMER-ID TO SM-CUSTOMER-ID                        
                   MOVE WS-IBAN TO SM-IBAN                                      
               WHEN 100                                                         
                   MOVE '0004' TO SM-RESULT-CODE                                
                   MOVE 'ACCOUNT NOT FOUND' TO SM-ERROR-TEXT                    
               WHEN OTHER PERFORM DB2-ERROR                                     
           END-EVALUATE.                                                        
       CALCULATE-SUMMARY.                                                       
           MOVE ZERO TO WS-SINCE-NET WS-AFTER-NET                               
           EXEC SQL                                                             
               SELECT COALESCE(SUM(                                             
                      CASE                                                      
                        WHEN SUBSTR(CHAR(TXN_CREATED_AT),1,10)                  
                             >= :WS-FROM-DATE                                   
                         AND TXN_DIRECTION = "C"                                
                        THEN TXN_AMOUNT                                         
                        WHEN SUBSTR(CHAR(TXN_CREATED_AT),1,10)                  
                             >= :WS-FROM-DATE                                   
                         AND TXN_DIRECTION = "D"                                
                        THEN -TXN_AMOUNT                                        
                        ELSE 0 END), 0),                                        
                      COALESCE(SUM(                                             
                      CASE                                                      
                        WHEN SUBSTR(CHAR(TXN_CREATED_AT),1,10)                  
                             > :WS-TO-DATE                                      
                         AND TXN_DIRECTION = "C"                                
                        THEN TXN_AMOUNT                                         
                        WHEN SUBSTR(CHAR(TXN_CREATED_AT),1,10)                  
                             > :WS-TO-DATE                                      
                         AND TXN_DIRECTION = "D"                                
                        THEN -TXN_AMOUNT                                        
                        ELSE 0 END), 0),                                        
                      COALESCE(SUM(                                             
                      CASE WHEN TXN_DIRECTION = "C"                             
                        AND SUBSTR(CHAR(TXN_CREATED_AT),1,10)                   
                            BETWEEN :WS-FROM-DATE                               
                                AND :WS-TO-DATE                                 
                      THEN TXN_AMOUNT ELSE 0 END), 0),                          
                      COALESCE(SUM(                                             
                      CASE WHEN TXN_DIRECTION = "D"                             
                        AND SUBSTR(CHAR(TXN_CREATED_AT),1,10)                   
                            BETWEEN :WS-FROM-DATE                               
                                AND :WS-TO-DATE                                 
                      THEN TXN_AMOUNT ELSE 0 END), 0),                          
                      COALESCE(SUM(                                             
                      CASE WHEN TXN_DIRECTION = "C"                             
                        AND SUBSTR(CHAR(TXN_CREATED_AT),1,10)                   
                            BETWEEN :WS-FROM-DATE                               
                                AND :WS-TO-DATE                                 
                      THEN 1 ELSE 0 END), 0),                                   
                      COALESCE(SUM(                                             
                      CASE WHEN TXN_DIRECTION = "D"                             
                        AND SUBSTR(CHAR(TXN_CREATED_AT),1,10)                   
                            BETWEEN :WS-FROM-DATE                               
                                AND :WS-TO-DATE                                 
                      THEN 1 ELSE 0 END), 0)                                    
                 INTO :WS-SINCE-NET,                                            
                      :WS-AFTER-NET,                                            
                      :WS-CREDIT-TOTAL,                                         
                      :WS-DEBIT-TOTAL,                                          
                      :WS-CREDIT-COUNT,                                         
                      :WS-DEBIT-COUNT                                           
                 FROM MBANK.TRANSACTIONS                                        
                WHERE TXN_ACCOUNT_ID = :WS-ACCOUNT-ID                           
                  AND TXN_STATUS = "C"                                          
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
               PERFORM DB2-ERROR                                                
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE WS-CREDIT-TOTAL TO SM-CREDIT-TOTAL                              
           MOVE WS-DEBIT-TOTAL TO SM-DEBIT-TOTAL                                
           MOVE WS-CREDIT-COUNT TO SM-CREDIT-COUNT                              
           MOVE WS-DEBIT-COUNT TO SM-DEBIT-COUNT                                
           COMPUTE SM-OPENING-BAL =                                             
               WS-CURRENT-BAL - WS-SINCE-NET                                    
           COMPUTE SM-CLOSING-BAL =                                             
               WS-CURRENT-BAL - WS-AFTER-NET.                                   
       FETCH-STATEMENT.                                                         
           EXEC SQL                                                             
               DECLARE STMTCUR CURSOR FOR                                       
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
                  AND TXN_STATUS = "C"                                          
                  AND SUBSTR(CHAR(TXN_CREATED_AT),1,10)                         
                       BETWEEN :WS-FROM-DATE AND :WS-TO-DATE                    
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
           EXEC SQL OPEN STMTCUR END-EXEC                                       
           IF SQLCODE NOT = 0                                                   
               PERFORM DB2-ERROR                                                
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           PERFORM FETCH-ROWS                                                   
           EXEC SQL CLOSE STMTCUR END-EXEC                                      
           IF SQLCODE NOT = 0                                                   
               PERFORM DB2-ERROR                                                
           END-IF.                                                              
       FETCH-ROWS.                                                              
           PERFORM UNTIL SM-RETURNED-COUNT >= 10                                
               PERFORM FETCH-ONE                                                
               EVALUATE SQLCODE                                                 
                   WHEN 0                                                       
                       ADD 1 TO SM-RETURNED-COUNT                               
                       MOVE SM-RETURNED-COUNT TO WS-I                           
                       MOVE WS-TXN-ID TO SM-TXN-ID(WS-I)                        
                       MOVE WS-TXN-TYPE TO SM-TXN-TYPE(WS-I)                    
                       MOVE WS-DIRECTION TO SM-DIRECTION(WS-I)                  
                       MOVE WS-STATUS TO SM-STATUS(WS-I)                        
                       MOVE WS-CURRENCY TO SM-TXN-CURRENCY(WS-I)                
                       MOVE WS-AMOUNT TO SM-AMOUNT(WS-I)                        
                       MOVE WS-BALANCE                                          
                         TO SM-BALANCE-AFTER(WS-I)                              
                       MOVE WS-DETAIL TO SM-DETAIL(WS-I)                        
                       MOVE WS-SOURCE-ID TO SM-SOURCE-ID(WS-I)                  
                       MOVE WS-REQUEST-ID TO SM-REQUEST-ID(WS-I)                
                       MOVE WS-CREATED-AT TO SM-CREATED-AT(WS-I)                
                       MOVE WS-CREATED-AT TO SM-NEXT-TS                         
                       MOVE WS-TXN-ID TO SM-NEXT-ID                             
                   WHEN 100 EXIT PERFORM                                        
                   WHEN OTHER                                                   
                       PERFORM DB2-ERROR                                        
                       EXIT PERFORM                                             
               END-EVALUATE                                                     
           END-PERFORM                                                          
           IF SM-RESULT-CODE = '0000'                                           
               AND SM-RETURNED-COUNT = 10                                       
               PERFORM FETCH-ONE                                                
               EVALUATE SQLCODE                                                 
                   WHEN 0 MOVE 'Y' TO SM-HAS-MORE                               
                   WHEN 100 MOVE 'N' TO SM-HAS-MORE                             
                   WHEN OTHER PERFORM DB2-ERROR                                 
               END-EVALUATE                                                     
           END-IF.                                                              
       FETCH-ONE.                                                               
           MOVE SPACES TO WS-TXN-ID WS-TXN-TYPE                                 
                          WS-DIRECTION WS-STATUS WS-CURRENCY                    
                          WS-DETAIL WS-SOURCE-ID                                
                          WS-REQUEST-ID WS-CREATED-AT                           
           MOVE ZERO TO WS-AMOUNT WS-BALANCE                                    
           EXEC SQL                                                             
               FETCH STMTCUR                                                    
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
           MOVE '9999' TO SM-RESULT-CODE                                        
           MOVE SQLCODE TO WS-SQLCODE-DISPLAY                                   
           MOVE WS-SQLCODE-DISPLAY TO SM-SQLCODE-TEXT                           
           MOVE 'DB2 ERROR' TO SM-ERROR-TEXT                                    
           MOVE ZERO TO SM-RETURNED-COUNT                                       
           MOVE 'N' TO SM-HAS-MORE                                              
           MOVE SPACES TO SM-NEXT-TS SM-NEXT-ID                                 
           PERFORM VARYING WS-I FROM 1 BY 1                                     
               UNTIL WS-I > 10                                                  
               INITIALIZE SM-TRANSACTIONS(WS-I)                                 
           END-PERFORM.                                                         
       RETURN-RESULT.                                                           
           MOVE MBSTMCA TO DFHCOMMAREA                                          
           EXEC CICS RETURN END-EXEC.                                           
