       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. INTBATCH.                                                    
       ENVIRONMENT DIVISION.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           EXEC SQL INCLUDE SQLCA END-EXEC.                                     
       01  WS-EOF              PIC X VALUE 'N'.                                 
       01  WS-FAILED           PIC X VALUE 'N'.                                 
       01  WS-OPEN             PIC X VALUE 'N'.                                 
       01  WS-PHASE            PIC X(24) VALUE SPACES.                          
       01  WS-SAVED-SQLCODE    PIC S9(9) COMP-5 VALUE ZERO.                     
       01  WS-SQLCODE-DISPLAY PIC -ZZZZZZZZ9.                                   
       01  WS-ROW-COUNT        PIC S9(9) COMP-5 VALUE ZERO.                     
       01  WS-PROCESSED        PIC 9(9) VALUE ZERO.                             
       01  WS-POSTED           PIC 9(9) VALUE ZERO.                             
       01  WS-SKIPPED          PIC 9(9) VALUE ZERO.                             
       01  WS-BUS-DATE         PIC X(10).                                       
       01  WS-PREV-DATE        PIC X(10).                                       
       01  WS-BUS-TS           PIC X(26).                                       
       01  WS-ACCOUNT-ID       PIC X(13).                                       
       01  WS-STATUS           PIC X.                                           
       01  WS-CURRENCY         PIC X(3).                                        
       01  WS-BALANCE          PIC S9(13)V99 COMP-3.                            
       01  WS-NEW-BAL          PIC S9(13)V99 COMP-3.                            
       01  WS-STATE-CUR        PIC X(3).                                        
       01  WS-LAST-DATE        PIC X(10).                                       
       01  WS-CARRY            PIC S9(10)V9(8) COMP-3.                          
       01  WS-DAILY            PIC S9(10)V9(8) COMP-3.                          
       01  WS-AVAILABLE        PIC S9(10)V9(8) COMP-3.                          
       01  WS-NEW-CARRY        PIC S9(10)V9(8) COMP-3.                          
       01  WS-POST-AMOUNT      PIC S9(13)V99 COMP-3.                            
       01  WS-SEQ-NUM          PIC S9(18) COMP-3.                               
       01  WS-SEQ-DISP         PIC 9(12).                                       
       01  WS-TXN-ID           PIC X(13).                                       
       01  WS-DETAIL           PIC X(34).                                       
       01  WS-REQ-ID           PIC X(8).                                        
       01  WS-SOURCE-ID        PIC X(13)                                        
                                  VALUE 'EODINTEREST'.                          
       01  WS-RATE-BPS         PIC 9(5) COMP-3 VALUE 500.                       
       01  WS-FAIL-NOTE        PIC X(64) VALUE SPACES.                          
       LINKAGE SECTION.                                                         
       01  LK-PARM.                                                             
           05 LK-PARM-LEN      PIC S9(4) COMP.                                  
           05 LK-BUS-DATE      PIC X(8).                                        
       PROCEDURE DIVISION USING LK-PARM.                                        
       MAIN.                                                                    
           MOVE ZERO TO RETURN-CODE                                             
           IF LK-PARM-LEN NOT = 8                                               
               MOVE 'PARM MUST BE YYYYMMDD' TO WS-FAIL-NOTE                     
               MOVE 'Y' TO WS-FAILED                                            
           ELSE                                                                 
               IF LK-BUS-DATE IS NOT NUMERIC                                    
                   MOVE 'NON-NUMERIC BUSINESS DATE'                             
                     TO WS-FAIL-NOTE                                            
                   MOVE 'Y' TO WS-FAILED                                        
               END-IF                                                           
           END-IF                                                               
           IF WS-FAILED = 'N'                                                   
               PERFORM PREPARE-DATE                                             
           END-IF                                                               
           IF WS-FAILED = 'N'                                                   
               PERFORM OPEN-ACCOUNTS                                            
           END-IF                                                               
           PERFORM UNTIL WS-EOF = 'Y' OR WS-FAILED = 'Y'                        
               PERFORM FETCH-ACCOUNT                                            
               IF WS-EOF = 'N' AND WS-FAILED = 'N'                              
                   PERFORM PROCESS-ACCOUNT                                      
               END-IF                                                           
           END-PERFORM                                                          
           IF WS-FAILED = 'N'                                                   
               PERFORM CLOSE-ACCOUNTS                                           
           END-IF                                                               
           IF WS-FAILED = 'N'                                                   
               MOVE 'COMMIT' TO WS-PHASE                                        
               EXEC SQL COMMIT END-EXEC                                         
               IF SQLCODE NOT = ZERO                                            
                   PERFORM FAIL-SQL                                             
               END-IF                                                           
           END-IF                                                               
           IF WS-FAILED = 'Y'                                                   
               EXEC SQL ROLLBACK END-EXEC                                       
               DISPLAY 'INTBATCH FAILED ' WS-PHASE                              
               DISPLAY 'ACCOUNT=' WS-ACCOUNT-ID                                 
               MOVE WS-SAVED-SQLCODE TO WS-SQLCODE-DISPLAY                      
               DISPLAY 'SQLCODE=' WS-SQLCODE-DISPLAY                            
               DISPLAY WS-FAIL-NOTE                                             
               MOVE 12 TO RETURN-CODE                                           
           ELSE                                                                 
               DISPLAY 'INTBATCH OK DATE=' WS-BUS-DATE                          
               DISPLAY 'PROCESSED=' WS-PROCESSED                                
               DISPLAY 'POSTED=' WS-POSTED                                      
               DISPLAY 'SKIPPED=' WS-SKIPPED                                    
           END-IF                                                               
           GOBACK.                                                              
       PREPARE-DATE.                                                            
           MOVE LK-BUS-DATE(1:4) TO WS-BUS-DATE(1:4)                            
           MOVE '-' TO WS-BUS-DATE(5:1)                                         
           MOVE LK-BUS-DATE(5:2) TO WS-BUS-DATE(6:2)                            
           MOVE '-' TO WS-BUS-DATE(8:1)                                         
           MOVE LK-BUS-DATE(7:2) TO WS-BUS-DATE(9:2)                            
           MOVE WS-BUS-DATE TO WS-BUS-TS(1:10)                                  
           MOVE '-23.59.59.000000' TO WS-BUS-TS(11:16)                          
           MOVE LK-BUS-DATE TO WS-REQ-ID                                        
           MOVE SPACES TO WS-DETAIL                                             
           STRING 'DAILY INTEREST ' LK-BUS-DATE                                 
               DELIMITED BY SIZE INTO WS-DETAIL                                 
           END-STRING                                                           
           MOVE 'VALIDATE DATE' TO WS-PHASE                                     
           EXEC SQL                                                             
               SELECT CHAR(DATE(:WS-BUS-DATE) - 1 DAY)                          
                 INTO :WS-PREV-DATE                                             
                 FROM SYSIBM.SYSDUMMY1                                          
           END-EXEC                                                             
           IF SQLCODE NOT = ZERO                                                
               PERFORM FAIL-SQL                                                 
           END-IF.                                                              
       OPEN-ACCOUNTS.                                                           
           MOVE 'OPEN CURSOR' TO WS-PHASE                                       
           EXEC SQL                                                             
               DECLARE ACCTCUR CURSOR FOR                                       
                   SELECT ACCOUNT_ID                                            
                     FROM MBANK.ACCOUNTS                                        
                    WHERE DATE(ACCOUNT_CREATED_AT)                              
                          <= DATE(:WS-BUS-DATE)                                 
                    ORDER BY ACCOUNT_ID                                         
           END-EXEC                                                             
           EXEC SQL OPEN ACCTCUR END-EXEC                                       
           IF SQLCODE NOT = ZERO                                                
               PERFORM FAIL-SQL                                                 
           ELSE                                                                 
               MOVE 'Y' TO WS-OPEN                                              
           END-IF.                                                              
       FETCH-ACCOUNT.                                                           
           MOVE 'FETCH CURSOR' TO WS-PHASE                                      
           EXEC SQL                                                             
               FETCH ACCTCUR INTO :WS-ACCOUNT-ID                                
           END-EXEC                                                             
           EVALUATE SQLCODE                                                     
               WHEN ZERO CONTINUE                                               
               WHEN 100 MOVE 'Y' TO WS-EOF                                      
               WHEN OTHER PERFORM FAIL-SQL                                      
           END-EVALUATE.                                                        
       CLOSE-ACCOUNTS.                                                          
           IF WS-OPEN = 'Y'                                                     
               MOVE 'CLOSE CURSOR' TO WS-PHASE                                  
               EXEC SQL CLOSE ACCTCUR END-EXEC                                  
               IF SQLCODE NOT = ZERO                                            
                   PERFORM FAIL-SQL                                             
               END-IF                                                           
               MOVE 'N' TO WS-OPEN                                              
           END-IF.                                                              
       PROCESS-ACCOUNT.                                                         
           ADD 1 TO WS-PROCESSED                                                
           MOVE ZERO TO WS-CARRY WS-POST-AMOUNT                                 
                        WS-DAILY WS-AVAILABLE                                   
                        WS-NEW-CARRY WS-BALANCE                                 
           MOVE 'LOCK ACCOUNT' TO WS-PHASE                                      
      * ACQUIRE DB2 X-LOCK BEFORE READING BALANCE/STATE.                        
           EXEC SQL                                                             
               UPDATE MBANK.ACCOUNTS                                            
                  SET ACCOUNT_BALANCE = ACCOUNT_BALANCE                         
                WHERE ACCOUNT_ID = :WS-ACCOUNT-ID                               
           END-EXEC                                                             
           IF SQLCODE NOT = ZERO                                                
               PERFORM FAIL-SQL                                                 
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE SQLERRD(3) TO WS-ROW-COUNT                                      
           IF WS-ROW-COUNT NOT = 1                                              
               MOVE 'ACCOUNT LOCK UPDATE NOT ONE ROW'                           
                 TO WS-FAIL-NOTE                                                
               MOVE 'Y' TO WS-FAILED                                            
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE 'READ ACCOUNT' TO WS-PHASE                                      
           EXEC SQL                                                             
               SELECT ACCOUNT_STATUS,                                           
                      ACCOUNT_CURRENCY,                                         
                      ACCOUNT_BALANCE                                           
                 INTO :WS-STATUS,                                               
                      :WS-CURRENCY,                                             
                      :WS-BALANCE                                               
                 FROM MBANK.ACCOUNTS                                            
                WHERE ACCOUNT_ID = :WS-ACCOUNT-ID                               
           END-EXEC                                                             
           IF SQLCODE NOT = ZERO                                                
               PERFORM FAIL-SQL                                                 
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF WS-CURRENCY NOT = 'PLN' AND                                       
              WS-CURRENCY NOT = 'EUR' AND                                       
              WS-CURRENCY NOT = 'USD'                                           
               MOVE 'UNSUPPORTED CURRENCY EXPONENT'                             
                 TO WS-FAIL-NOTE                                                
               MOVE 'Y' TO WS-FAILED                                            
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE 'READ STATE' TO WS-PHASE                                        
           EXEC SQL                                                             
               SELECT STATE_CURRENCY,                                           
                      CHAR(LAST_ACCRUAL_DATE),                                  
                      CARRY_AMOUNT                                              
                 INTO :WS-STATE-CUR,                                            
                      :WS-LAST-DATE,                                            
                      :WS-CARRY                                                 
                 FROM MBANK.INTEREST_STATE                                      
                WHERE ACCOUNT_ID = :WS-ACCOUNT-ID                               
           END-EXEC                                                             
           EVALUATE SQLCODE                                                     
               WHEN ZERO                                                        
                   IF WS-STATE-CUR NOT = WS-CURRENCY                            
                       MOVE 'CURRENCY CHANGED' TO WS-FAIL-NOTE                  
                       MOVE 'Y' TO WS-FAILED                                    
                       EXIT PARAGRAPH                                           
                   END-IF                                                       
                   IF WS-LAST-DATE = WS-BUS-DATE                                
                       ADD 1 TO WS-SKIPPED                                      
                       EXIT PARAGRAPH                                           
                   END-IF                                                       
                   IF WS-LAST-DATE NOT = WS-PREV-DATE                           
                       MOVE 'DATE GAP: BACKFILL REQUIRED'                       
                         TO WS-FAIL-NOTE                                        
                       MOVE 'Y' TO WS-FAILED                                    
                       EXIT PARAGRAPH                                           
                   END-IF                                                       
               WHEN 100                                                         
                   MOVE ZERO TO WS-CARRY                                        
               WHEN OTHER                                                       
                   PERFORM FAIL-SQL                                             
                   EXIT PARAGRAPH                                               
           END-EVALUATE                                                         
           IF WS-STATUS = 'A' AND WS-BALANCE > ZERO                             
               COMPUTE WS-DAILY ROUNDED =                                       
                   WS-BALANCE * WS-RATE-BPS / 3650000                           
           END-IF                                                               
           COMPUTE WS-AVAILABLE = WS-CARRY + WS-DAILY                           
      * NEAREST CENT, WITH A SIGNED ROUNDING RESIDUAL.                          
           COMPUTE WS-POST-AMOUNT ROUNDED = WS-AVAILABLE                        
           COMPUTE WS-NEW-CARRY =                                               
                   WS-AVAILABLE - WS-POST-AMOUNT                                
           IF WS-STATUS NOT = 'A'                                               
               MOVE ZERO TO WS-POST-AMOUNT                                      
               MOVE WS-CARRY TO WS-NEW-CARRY                                    
           END-IF                                                               
           IF WS-POST-AMOUNT > ZERO                                             
               PERFORM POST-INTEREST                                            
               IF WS-FAILED = 'Y'                                               
                   EXIT PARAGRAPH                                               
               END-IF                                                           
           END-IF                                                               
           PERFORM SAVE-STATE.                                                  
       POST-INTEREST.                                                           
           COMPUTE WS-NEW-BAL =                                                 
               WS-BALANCE + WS-POST-AMOUNT                                      
           MOVE 'UPDATE BALANCE' TO WS-PHASE                                    
           EXEC SQL                                                             
               UPDATE MBANK.ACCOUNTS                                            
                  SET ACCOUNT_BALANCE = :WS-NEW-BAL,                            
                      ACCOUNT_UPDATED_AT = CURRENT TIMESTAMP                    
                WHERE ACCOUNT_ID = :WS-ACCOUNT-ID                               
           END-EXEC                                                             
           IF SQLCODE NOT = ZERO                                                
               PERFORM FAIL-SQL                                                 
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE SQLERRD(3) TO WS-ROW-COUNT                                      
           IF WS-ROW-COUNT NOT = 1                                              
               MOVE 'BALANCE UPDATE NOT ONE ROW'                                
                 TO WS-FAIL-NOTE                                                
               MOVE 'Y' TO WS-FAILED                                            
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE 'GENERATE TXN ID' TO WS-PHASE                                   
           EXEC SQL                                                             
               SET :WS-SEQ-NUM =                                                
                   NEXT VALUE FOR MBANK.TRANSACTION_SEQ                         
           END-EXEC                                                             
           IF SQLCODE NOT = ZERO                                                
               PERFORM FAIL-SQL                                                 
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF WS-SEQ-NUM > 999999999999                                         
               MOVE 'TRANSACTION SEQUENCE OVERFLOW'                             
                 TO WS-FAIL-NOTE                                                
               MOVE 'Y' TO WS-FAILED                                            
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE WS-SEQ-NUM TO WS-SEQ-DISP                                       
           MOVE 'T' TO WS-TXN-ID(1:1)                                           
           MOVE WS-SEQ-DISP TO WS-TXN-ID(2:12)                                  
           MOVE 'INSERT TXN' TO WS-PHASE                                        
      * QUOTESQL: SQL STRING CONSTANTS USE DOUBLE QUOTES.                       
           EXEC SQL                                                             
               INSERT INTO MBANK.TRANSACTIONS                                   
                   (TXN_STATUS, TXN_ACCOUNT_ID, TXN_ID,                         
                    TXN_DIRECTION, TXN_TYPE, TXN_CURRENCY,                      
                    TXN_AMOUNT, TXN_BALANCE_AFTER,                              
                    TXN_DETAIL, TXN_SOURCE_ID,                                  
                    TXN_REQUEST_ID, TXN_CREATED_AT)                             
               VALUES                                                           
                   ("C", :WS-ACCOUNT-ID, :WS-TXN-ID,                            
                    "C", "IN", :WS-CURRENCY,                                    
                    :WS-POST-AMOUNT, :WS-NEW-BAL,                               
                    :WS-DETAIL, :WS-SOURCE-ID,                                  
                    :WS-REQ-ID, TIMESTAMP(:WS-BUS-TS))                          
           END-EXEC                                                             
           IF SQLCODE NOT = ZERO                                                
               PERFORM FAIL-SQL                                                 
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           ADD 1 TO WS-POSTED.                                                  
       SAVE-STATE.                                                              
           MOVE 'SAVE STATE' TO WS-PHASE                                        
      * ONE MERGE PER ACCOUNT; COMMIT ONLY AFTER ALL SUCCEED.                   
           EXEC SQL                                                             
               MERGE INTO MBANK.INTEREST_STATE AS T                             
               USING (SELECT :WS-ACCOUNT-ID AS ACCOUNT_ID,                      
                             :WS-CURRENCY AS CURRENCY,                          
                             DATE(:WS-BUS-DATE) AS BUS_DATE,                    
                             :WS-NEW-CARRY AS CARRY                             
                        FROM SYSIBM.SYSDUMMY1) AS S                             
                  ON T.ACCOUNT_ID = S.ACCOUNT_ID                                
               WHEN MATCHED THEN                                                
                   UPDATE SET                                                   
                       LAST_ACCRUAL_DATE = S.BUS_DATE,                          
                       CARRY_AMOUNT = S.CARRY,                                  
                       STATE_CURRENCY = S.CURRENCY                              
               WHEN NOT MATCHED THEN                                            
                   INSERT (ACCOUNT_ID, STATE_CURRENCY,                          
                           LAST_ACCRUAL_DATE, CARRY_AMOUNT)                     
                   VALUES (S.ACCOUNT_ID, S.CURRENCY,                            
                           S.BUS_DATE, S.CARRY)                                 
           END-EXEC                                                             
           IF SQLCODE NOT = ZERO                                                
               PERFORM FAIL-SQL                                                 
           END-IF.                                                              
       FAIL-SQL.                                                                
           MOVE SQLCODE TO WS-SAVED-SQLCODE                                     
           MOVE 'Y' TO WS-FAILED.                                               
