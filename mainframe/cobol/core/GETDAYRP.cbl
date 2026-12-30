       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. GETDAYRP.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           EXEC SQL INCLUDE SQLCA END-EXEC.                                     
       01 MBDAYCA.                                                              
           COPY MBDAYCA.                                                        
       01 WS-DATE             PIC X(10).                                        
       01 WS-VALID-DATE       PIC X(10).                                        
       01 WS-BUS-DATE         PIC X(8).                                         
       01 WS-AFTER            PIC X(3).                                         
       01 WS-CURRENCY         PIC X(3).                                         
       01 WS-STATE            PIC X.                                            
       01 WS-OP-COUNT         PIC S9(9) COMP-5.                                 
       01 WS-DP-COUNT         PIC S9(9) COMP-5.                                 
       01 WS-WD-COUNT         PIC S9(9) COMP-5.                                 
       01 WS-IN-COUNT         PIC S9(9) COMP-5.                                 
       01 WS-CUST-COUNT       PIC S9(9) COMP-5.                                 
       01 WS-ACTIVE-COUNT     PIC S9(9) COMP-5.                                 
       01 WS-INACT-COUNT      PIC S9(9) COMP-5.                                 
       01 WS-NEW-COUNT        PIC S9(9) COMP-5.                                 
       01 WS-DP-AMOUNT        PIC S9(13)V99 COMP-3.                             
       01 WS-WD-AMOUNT        PIC S9(13)V99 COMP-3.                             
       01 WS-IN-AMOUNT        PIC S9(13)V99 COMP-3.                             
       01 WS-REQUEST-ID       PIC X(8).                                         
       01 WS-CLOSED-AT        PIC X(26).                                        
       01 WS-RESULT-CODE      PIC X(12).                                        
       01 WS-I                PIC 9(4) COMP.                                    
       01 WS-OPEN             PIC X VALUE 'N'.                                  
       01 WS-END              PIC X VALUE 'N'.                                  
       01 WS-SQL-DISPLAY      PIC -ZZZZZZZZ9.                                   
       LINKAGE SECTION.                                                         
       01 DFHCOMMAREA         PIC X(623).                                       
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           EXEC SQL                                                             
               DECLARE DRPCUR CURSOR FOR                                        
               SELECT RPT_STATE,                                                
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
                      CHAR(RPT_CLOSED_AT),                                      
                      RPT_RESULT_CODE                                           
                 FROM MBANK.DAILY_REPORTS                                       
                WHERE RPT_BUSINESS_DATE = DATE(:WS-DATE)                        
                  AND RPT_CURRENCY > :WS-AFTER                                  
                ORDER BY RPT_CURRENCY                                           
           END-EXEC                                                             
           IF EIBCALEN NOT = LENGTH OF MBDAYCA                                  
               EXEC CICS RETURN END-EXEC                                        
           END-IF                                                               
           MOVE DFHCOMMAREA TO MBDAYCA                                          
           MOVE DR-BUSINESS-DATE TO WS-BUS-DATE                                 
           MOVE DR-AFTER-CURRENCY TO WS-AFTER                                   
           INSPECT WS-AFTER REPLACING ALL X'00' BY SPACE                        
           INITIALIZE MBDAYCA                                                   
           MOVE WS-BUS-DATE TO DR-BUSINESS-DATE                                 
           MOVE WS-AFTER TO DR-AFTER-CURRENCY                                   
           MOVE '0000' TO DR-RESULT-CODE                                        
           MOVE 'N' TO DR-HAS-MORE WS-OPEN WS-END                               
           IF WS-BUS-DATE IS NOT NUMERIC                                        
               MOVE '0004' TO DR-RESULT-CODE                                    
               MOVE 'BUSINESS DATE MUST BE YYYYMMDD'                            
                 TO DR-ERROR-TEXT                                               
               PERFORM RETURN-RESULT                                            
           END-IF                                                               
           MOVE WS-BUS-DATE(1:4) TO WS-DATE(1:4)                                
           MOVE '-' TO WS-DATE(5:1)                                             
           MOVE WS-BUS-DATE(5:2) TO WS-DATE(6:2)                                
           MOVE '-' TO WS-DATE(8:1)                                             
           MOVE WS-BUS-DATE(7:2) TO WS-DATE(9:2)                                
           EXEC SQL                                                             
               SELECT CHAR(DATE(:WS-DATE))                                      
                 INTO :WS-VALID-DATE                                            
                 FROM SYSIBM.SYSDUMMY1                                          
           END-EXEC                                                             
           IF SQLCODE NOT = ZERO                                                
               MOVE '0004' TO DR-RESULT-CODE                                    
               MOVE 'INVALID BUSINESS DATE'                                     
                 TO DR-ERROR-TEXT                                               
               PERFORM RETURN-RESULT                                            
           END-IF                                                               
           PERFORM OPEN-REPORTS                                                 
           IF DR-RESULT-CODE = '0000'                                           
               PERFORM FETCH-REPORTS                                            
           END-IF                                                               
           IF WS-OPEN = 'Y'                                                     
               EXEC SQL CLOSE DRPCUR END-EXEC                                   
               MOVE 'N' TO WS-OPEN                                              
               IF SQLCODE NOT = ZERO                                            
                   PERFORM SQL-ERROR                                            
               END-IF                                                           
           END-IF                                                               
           PERFORM RETURN-RESULT.                                               
       OPEN-REPORTS.                                                            
           EXEC SQL OPEN DRPCUR END-EXEC                                        
           IF SQLCODE NOT = ZERO                                                
               PERFORM SQL-ERROR                                                
           ELSE                                                                 
               MOVE 'Y' TO WS-OPEN                                              
           END-IF.                                                              
       FETCH-REPORTS.                                                           
           PERFORM UNTIL WS-END = 'Y'                                           
               EXEC SQL                                                         
                   FETCH DRPCUR                                                 
                    INTO :WS-STATE,                                             
                         :WS-CURRENCY,                                          
                         :WS-OP-COUNT,                                          
                         :WS-DP-COUNT,                                          
                         :WS-WD-COUNT,                                          
                         :WS-IN-COUNT,                                          
                         :WS-CUST-COUNT,                                        
                         :WS-ACTIVE-COUNT,                                      
                         :WS-INACT-COUNT,                                       
                         :WS-NEW-COUNT,                                         
                         :WS-DP-AMOUNT,                                         
                         :WS-WD-AMOUNT,                                         
                         :WS-IN-AMOUNT,                                         
                         :WS-REQUEST-ID,                                        
                         :WS-CLOSED-AT,                                         
                         :WS-RESULT-CODE                                        
               END-EXEC                                                         
               EVALUATE SQLCODE                                                 
                   WHEN ZERO                                                    
                       IF DR-RETURNED-COUNT >= 5                                
                           MOVE 'Y' TO DR-HAS-MORE WS-END                       
                       ELSE                                                     
                           ADD 1 TO DR-RETURNED-COUNT                           
                           MOVE DR-RETURNED-COUNT TO WS-I                       
                           PERFORM COPY-REPORT                                  
                       END-IF                                                   
                   WHEN 100                                                     
                       MOVE 'Y' TO WS-END                                       
                   WHEN OTHER                                                   
                       PERFORM SQL-ERROR                                        
                       MOVE 'Y' TO WS-END                                       
               END-EVALUATE                                                     
           END-PERFORM.                                                         
       COPY-REPORT.                                                             
           MOVE WS-STATE TO DR-STATE(WS-I)                                      
           MOVE WS-CURRENCY TO DR-CURRENCY(WS-I)                                
           MOVE WS-OP-COUNT TO DR-OP-COUNT(WS-I)                                
           MOVE WS-DP-COUNT TO DR-DP-COUNT(WS-I)                                
           MOVE WS-WD-COUNT TO DR-WD-COUNT(WS-I)                                
           MOVE WS-IN-COUNT TO DR-IN-COUNT(WS-I)                                
           MOVE WS-CUST-COUNT TO DR-CUST-COUNT(WS-I)                            
           MOVE WS-ACTIVE-COUNT TO DR-ACTIVE-COUNT(WS-I)                        
           MOVE WS-INACT-COUNT TO DR-INACT-COUNT(WS-I)                          
           MOVE WS-NEW-COUNT TO DR-NEW-COUNT(WS-I)                              
           MOVE WS-DP-AMOUNT TO DR-DP-AMOUNT(WS-I)                              
           MOVE WS-WD-AMOUNT TO DR-WD-AMOUNT(WS-I)                              
           MOVE WS-IN-AMOUNT TO DR-IN-AMOUNT(WS-I)                              
           MOVE WS-REQUEST-ID TO DR-REQUEST-ID(WS-I)                            
           MOVE WS-CLOSED-AT TO DR-CLOSED-AT(WS-I)                              
           MOVE WS-RESULT-CODE TO DR-RSLT-CODE(WS-I)                            
           MOVE WS-CURRENCY TO DR-NEXT-CURRENCY.                                
       SQL-ERROR.                                                               
           MOVE SQLCODE TO WS-SQL-DISPLAY                                       
           MOVE WS-SQL-DISPLAY TO DR-SQLCODE-TEXT                               
           MOVE '9999' TO DR-RESULT-CODE                                        
           MOVE 'DB2 ERROR IN GETDAYRP' TO DR-ERROR-TEXT.                       
       RETURN-RESULT.                                                           
           MOVE MBDAYCA TO DFHCOMMAREA                                          
           EXEC CICS RETURN END-EXEC.                                           
