       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. DAYRPT.                                                      
       ENVIRONMENT DIVISION.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           EXEC SQL INCLUDE SQLCA END-EXEC.                                     
       01  WS-DATE             PIC X(10).                                       
       01  WS-VALID-DATE       PIC X(10).                                       
       01  WS-CURRENCY         PIC X(3).                                        
       01  WS-REQUEST-ID       PIC X(8).                                        
       01  WS-STATE            PIC X VALUE 'C'.                                 
       01  WS-RESULT-CODE      PIC X(12) VALUE 'OK'.                            
       01  WS-PHASE            PIC X(24) VALUE SPACES.                          
       01  WS-FAILED           PIC X VALUE 'N'.                                 
       01  WS-SAVED-SQLCODE    PIC S9(9) COMP-5 VALUE ZERO.                     
       01  WS-ROW-COUNT        PIC S9(9) COMP-5 VALUE ZERO.                     
       01  WS-OP-COUNT         PIC S9(9) COMP-5 VALUE ZERO.                     
       01  WS-DP-COUNT         PIC S9(9) COMP-5 VALUE ZERO.                     
       01  WS-WD-COUNT         PIC S9(9) COMP-5 VALUE ZERO.                     
       01  WS-IN-COUNT         PIC S9(9) COMP-5 VALUE ZERO.                     
       01  WS-CUST-COUNT       PIC S9(9) COMP-5 VALUE ZERO.                     
       01  WS-ACTIVE-COUNT     PIC S9(9) COMP-5 VALUE ZERO.                     
       01  WS-INACTIVE-COUNT   PIC S9(9) COMP-5 VALUE ZERO.                     
       01  WS-NEW-COUNT        PIC S9(9) COMP-5 VALUE ZERO.                     
       01  WS-DP-AMOUNT        PIC S9(13)V99 COMP-3 VALUE ZERO.                 
       01  WS-WD-AMOUNT        PIC S9(13)V99 COMP-3 VALUE ZERO.                 
       01  WS-IN-AMOUNT        PIC S9(13)V99 COMP-3 VALUE ZERO.                 
       LINKAGE SECTION.                                                         
       01  LK-PARM.                                                             
           05 LK-PARM-LEN      PIC S9(4) COMP.                                  
           05 LK-BUS-DATE      PIC X(8).                                        
           05 LK-CURRENCY      PIC X(3).                                        
       PROCEDURE DIVISION USING LK-PARM.                                        
       MAIN.                                                                    
           MOVE ZERO TO RETURN-CODE                                             
           IF LK-PARM-LEN NOT = 11                                              
               MOVE 'BAD PARAMETER LENGTH' TO WS-PHASE                          
               MOVE 'Y' TO WS-FAILED                                            
           ELSE                                                                 
               IF LK-BUS-DATE IS NOT NUMERIC                                    
                   MOVE 'BAD BUSINESS DATE' TO WS-PHASE                         
                   MOVE 'Y' TO WS-FAILED                                        
               END-IF                                                           
               IF LK-CURRENCY = SPACES                                          
                   MOVE 'BAD CURRENCY' TO WS-PHASE                              
                   MOVE 'Y' TO WS-FAILED                                        
               END-IF                                                           
           END-IF                                                               
           IF WS-FAILED = 'N'                                                   
               PERFORM PREPARE-INPUT                                            
           END-IF                                                               
           IF WS-FAILED = 'N'                                                   
               PERFORM COUNT-TRANSACTIONS                                       
           END-IF                                                               
           IF WS-FAILED = 'N'                                                   
               PERFORM COUNT-CUSTOMERS                                          
           END-IF                                                               
           IF WS-FAILED = 'N'                                                   
               PERFORM STORE-REPORT                                             
           END-IF                                                               
           IF WS-FAILED = 'N'                                                   
               MOVE 'COMMIT' TO WS-PHASE                                        
               EXEC SQL COMMIT END-EXEC                                         
               IF SQLCODE NOT = ZERO                                            
                   PERFORM SQL-ERROR                                            
               END-IF                                                           
           END-IF                                                               
           IF WS-FAILED = 'Y'                                                   
               EXEC SQL ROLLBACK END-EXEC                                       
               DISPLAY 'DAYRPT FAILED PHASE=' WS-PHASE                          
               DISPLAY 'SQLCODE=' WS-SAVED-SQLCODE                              
               MOVE 12 TO RETURN-CODE                                           
           ELSE                                                                 
               DISPLAY 'DAYRPT OK ' WS-DATE                                     
                       ' CURRENCY=' WS-CURRENCY                                 
               DISPLAY 'OPERATIONS=' WS-OP-COUNT                                
               DISPLAY 'DEPOSITS=' WS-DP-COUNT                                  
               DISPLAY 'WITHDRAWALS=' WS-WD-COUNT                               
               DISPLAY 'INTEREST=' WS-IN-COUNT                                  
               DISPLAY 'CUSTOMERS=' WS-CUST-COUNT                               
           END-IF                                                               
           GOBACK.                                                              
       PREPARE-INPUT.                                                           
           MOVE LK-BUS-DATE TO WS-REQUEST-ID                                    
           MOVE LK-CURRENCY TO WS-CURRENCY                                      
           MOVE LK-BUS-DATE(1:4) TO WS-DATE(1:4)                                
           MOVE '-' TO WS-DATE(5:1)                                             
           MOVE LK-BUS-DATE(5:2) TO WS-DATE(6:2)                                
           MOVE '-' TO WS-DATE(8:1)                                             
           MOVE LK-BUS-DATE(7:2) TO WS-DATE(9:2)                                
           MOVE 'VALIDATE DATE' TO WS-PHASE                                     
           EXEC SQL                                                             
               SELECT CHAR(DATE(:WS-DATE))                                      
                 INTO :WS-VALID-DATE                                            
                 FROM SYSIBM.SYSDUMMY1                                          
           END-EXEC                                                             
           IF SQLCODE NOT = ZERO                                                
               PERFORM SQL-ERROR                                                
           END-IF.                                                              
       COUNT-TRANSACTIONS.                                                      
           MOVE 'COUNT TRANSACTIONS' TO WS-PHASE                                
           EXEC SQL                                                             
               SELECT COUNT(*),                                                 
                      COALESCE(SUM(CASE                                         
                        WHEN TXN_TYPE = "DP" THEN 1                             
                        ELSE 0 END), 0),                                        
                      COALESCE(SUM(CASE                                         
                        WHEN TXN_TYPE = "WD" THEN 1                             
                        ELSE 0 END), 0),                                        
                      COALESCE(SUM(CASE                                         
                        WHEN TXN_TYPE = "IN" THEN 1                             
                        ELSE 0 END), 0),                                        
                      COALESCE(SUM(CASE                                         
                        WHEN TXN_TYPE = "DP" THEN TXN_AMOUNT                    
                        ELSE 0 END), 0),                                        
                      COALESCE(SUM(CASE                                         
                        WHEN TXN_TYPE = "WD" THEN TXN_AMOUNT                    
                        ELSE 0 END), 0),                                        
                      COALESCE(SUM(CASE                                         
                        WHEN TXN_TYPE = "IN" THEN TXN_AMOUNT                    
                        ELSE 0 END), 0)                                         
                 INTO :WS-OP-COUNT,                                             
                      :WS-DP-COUNT,                                             
                      :WS-WD-COUNT,                                             
                      :WS-IN-COUNT,                                             
                      :WS-DP-AMOUNT,                                            
                      :WS-WD-AMOUNT,                                            
                      :WS-IN-AMOUNT                                             
                 FROM MBANK.TRANSACTIONS                                        
                WHERE TXN_STATUS = "C"                                          
                  AND TXN_TYPE IN ("DP", "WD", "IN", "TR")                      
                  AND TXN_CURRENCY = :WS-CURRENCY                               
                  AND DATE(TXN_CREATED_AT) = DATE(:WS-DATE)                     
           END-EXEC                                                             
           IF SQLCODE NOT = ZERO                                                
               PERFORM SQL-ERROR                                                
           END-IF.                                                              
       COUNT-CUSTOMERS.                                                         
           MOVE 'COUNT CUSTOMERS' TO WS-PHASE                                   
           EXEC SQL                                                             
               SELECT COUNT(*),                                                 
                      COALESCE(SUM(CASE                                         
                        WHEN CUSTOMER_STATUS = "A" THEN 1                       
                        ELSE 0 END), 0),                                        
                      COALESCE(SUM(CASE                                         
                        WHEN CUSTOMER_STATUS = "I" THEN 1                       
                        ELSE 0 END), 0),                                        
                      COALESCE(SUM(CASE                                         
                        WHEN DATE(CUSTOMER_CREATED_AT)                          
                             = DATE(:WS-DATE) THEN 1                            
                        ELSE 0 END), 0)                                         
                 INTO :WS-CUST-COUNT,                                           
                      :WS-ACTIVE-COUNT,                                         
                      :WS-INACTIVE-COUNT,                                       
                      :WS-NEW-COUNT                                             
                 FROM MBANK.CUSTOMERS                                           
           END-EXEC                                                             
           IF SQLCODE NOT = ZERO                                                
               PERFORM SQL-ERROR                                                
           END-IF.                                                              
       STORE-REPORT.                                                            
           MOVE 'UPDATE REPORT' TO WS-PHASE                                     
           EXEC SQL                                                             
               UPDATE MBANK.DAILY_REPORTS                                       
                  SET RPT_STATE = :WS-STATE,                                    
                      RPT_OPERATION_COUNT = :WS-OP-COUNT,                       
                      RPT_DEPOSIT_COUNT = :WS-DP-COUNT,                         
                      RPT_WITHDRAWAL_COUNT = :WS-WD-COUNT,                      
                      RPT_INTEREST_COUNT = :WS-IN-COUNT,                        
                      RPT_CUSTOMER_COUNT = :WS-CUST-COUNT,                      
                      RPT_ACTIVE_COUNT = :WS-ACTIVE-COUNT,                      
                      RPT_INACTIVE_COUNT = :WS-INACTIVE-COUNT,                  
                      RPT_NEW_COUNT = :WS-NEW-COUNT,                            
                      RPT_DEPOSIT_AMOUNT = :WS-DP-AMOUNT,                       
                      RPT_WITHDRAWAL_AMOUNT = :WS-WD-AMOUNT,                    
                      RPT_INTEREST_AMOUNT = :WS-IN-AMOUNT,                      
                      RPT_REQUEST_ID = :WS-REQUEST-ID,                          
                      RPT_CLOSED_AT = CURRENT TIMESTAMP,                        
                      RPT_RESULT_CODE = :WS-RESULT-CODE                         
                WHERE RPT_BUSINESS_DATE = DATE(:WS-DATE)                        
                  AND RPT_CURRENCY = :WS-CURRENCY                               
           END-EXEC                                                             
           EVALUATE SQLCODE                                                     
               WHEN ZERO                                                        
                   MOVE SQLERRD(3) TO WS-ROW-COUNT                              
               WHEN 100                                                         
                   MOVE ZERO TO WS-ROW-COUNT                                    
               WHEN OTHER                                                       
                   PERFORM SQL-ERROR                                            
                   EXIT PARAGRAPH                                               
           END-EVALUATE                                                         
           IF WS-ROW-COUNT = ZERO                                               
               PERFORM INSERT-REPORT                                            
           ELSE                                                                 
               IF WS-ROW-COUNT NOT = 1                                          
                   MOVE 'UPDATE ROW COUNT' TO WS-PHASE                          
                   MOVE 'Y' TO WS-FAILED                                        
               END-IF                                                           
           END-IF.                                                              
       INSERT-REPORT.                                                           
           MOVE 'INSERT REPORT' TO WS-PHASE                                     
           EXEC SQL                                                             
               INSERT INTO MBANK.DAILY_REPORTS                                  
                 (RPT_STATE,                                                    
                  RPT_BUSINESS_DATE,                                            
                  RPT_CURRENCY,                                                 
                  RPT_OPERATION_COUNT,                                          
                  RPT_DEPOSIT_COUNT,                                            
                  RPT_WITHDRAWAL_COUNT,                                         
                  RPT_INTEREST_COUNT,                                           
                  RPT_CUSTOMER_COUNT,                                           
                  RPT_ACTIVE_COUNT,                                             
                  RPT_INACTIVE_COUNT,                                           
                  RPT_NEW_COUNT,                                                
                  RPT_DEPOSIT_AMOUNT,                                           
                  RPT_WITHDRAWAL_AMOUNT,                                        
                  RPT_INTEREST_AMOUNT,                                          
                  RPT_REQUEST_ID,                                               
                  RPT_CLOSED_AT,                                                
                  RPT_RESULT_CODE)                                              
               VALUES                                                           
                 (:WS-STATE,                                                    
                  DATE(:WS-DATE),                                               
                  :WS-CURRENCY,                                                 
                  :WS-OP-COUNT,                                                 
                  :WS-DP-COUNT,                                                 
                  :WS-WD-COUNT,                                                 
                  :WS-IN-COUNT,                                                 
                  :WS-CUST-COUNT,                                               
                  :WS-ACTIVE-COUNT,                                             
                  :WS-INACTIVE-COUNT,                                           
                  :WS-NEW-COUNT,                                                
                  :WS-DP-AMOUNT,                                                
                  :WS-WD-AMOUNT,                                                
                  :WS-IN-AMOUNT,                                                
                  :WS-REQUEST-ID,                                               
                  CURRENT TIMESTAMP,                                            
                  :WS-RESULT-CODE)                                              
           END-EXEC                                                             
           IF SQLCODE NOT = ZERO                                                
               PERFORM SQL-ERROR                                                
           END-IF.                                                              
       SQL-ERROR.                                                               
           MOVE SQLCODE TO WS-SAVED-SQLCODE                                     
           MOVE 'Y' TO WS-FAILED.                                               
