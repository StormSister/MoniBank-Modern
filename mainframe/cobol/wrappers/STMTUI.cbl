       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. STMTUI.                                                      
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           COPY DFHAID.                                                         
           COPY STMAPS.                                                         
           COPY MBSTMCA.                                                        
       01 WS-STATE.                                                             
          05 ST-MAGIC         PIC X(4).                                         
          05 ST-ACCOUNT       PIC X(13).                                        
          05 ST-FROM          PIC X(10).                                        
          05 ST-TO            PIC X(10).                                        
          05 ST-PAGE-TS       PIC X(26).                                        
          05 ST-PAGE-ID       PIC X(13).                                        
          05 ST-NEXT-TS       PIC X(26).                                        
          05 ST-NEXT-ID       PIC X(13).                                        
          05 ST-HAS-MORE      PIC X.                                            
          05 ST-PAGE          PIC 9(4) COMP.                                    
       01 WS-STATE-LEN        PIC S9(4) COMP VALUE 118.                         
       01 WS-LINK-RESP        PIC S9(8) COMP.                                   
       01 WS-RECV-RESP        PIC S9(8) COMP.                                   
       01 WS-SEND-RESP        PIC S9(8) COMP.                                   
       01 WS-LOADED           PIC X.                                            
       01 WS-MESSAGE          PIC X(78).                                        
       01 WS-ROW              PIC X(78).                                        
       01 WS-HEAD             PIC X(78).                                        
       01 WS-LINE             PIC X(78).                                        
       01 WS-I                PIC 9(4) COMP.                                    
       01 WS-MONEY            PIC -(12)9.99.                                    
       01 WS-MONEY2           PIC -(12)9.99.                                    
       01 WS-PAGE-EDIT        PIC ZZZ9.                                         
       01 WS-COUNT-EDIT       PIC Z9.                                           
       LINKAGE SECTION.                                                         
       01 DFHCOMMAREA         PIC X(118).                                       
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           MOVE SPACE TO WS-MESSAGE                                             
           MOVE 'N' TO WS-LOADED                                                
           INITIALIZE WS-STATE MBSTMCA                                          
           IF EIBCALEN = WS-STATE-LEN                                           
               MOVE DFHCOMMAREA TO WS-STATE                                     
               IF ST-MAGIC NOT = 'STM1'                                         
                   PERFORM RESET-FORM                                           
               END-IF                                                           
               EVALUATE EIBAID                                                  
                   WHEN DFHPF3                                                  
                       EXEC CICS RETURN                                         
                           TRANSID('MB00')                                      
                           IMMEDIATE                                            
                       END-EXEC                                                 
                   WHEN DFHPF8                                                  
                       IF ST-HAS-MORE = 'Y'                                     
                           MOVE ST-NEXT-TS TO ST-PAGE-TS                        
                           MOVE ST-NEXT-ID TO ST-PAGE-ID                        
                           ADD 1 TO ST-PAGE                                     
                           PERFORM FETCH-PAGE                                   
                       ELSE                                                     
                           MOVE 'NO MORE TRANSACTIONS'                          
                             TO WS-MESSAGE                                      
                           IF ST-ACCOUNT NOT = SPACES                           
                               PERFORM FETCH-PAGE                               
                           END-IF                                               
                       END-IF                                                   
                   WHEN DFHENTER                                                
                       PERFORM READ-FORM                                        
                   WHEN OTHER                                                   
                       MOVE 'PRESS ENTER OR PF8'                                
                         TO WS-MESSAGE                                          
               END-EVALUATE                                                     
           ELSE                                                                 
               PERFORM RESET-FORM                                               
           END-IF                                                               
           PERFORM DISPLAY-PAGE                                                 
           EXEC CICS RETURN                                                     
                TRANSID('MBCA')                                                 
                COMMAREA(WS-STATE)                                              
                LENGTH(WS-STATE-LEN)                                            
           END-EXEC.                                                            
       RESET-FORM.                                                              
           INITIALIZE WS-STATE                                                  
           MOVE 'STM1' TO ST-MAGIC                                              
           MOVE 'N' TO ST-HAS-MORE                                              
           MOVE 1 TO ST-PAGE.                                                   
       READ-FORM.                                                               
           MOVE LOW-VALUES TO STMAPI                                            
           EXEC CICS RECEIVE                                                    
                MAP('STMAP')                                                    
                MAPSET('STMAPS')                                                
                INTO(STMAPI)                                                    
                RESP(WS-RECV-RESP)                                              
           END-EXEC                                                             
           IF WS-RECV-RESP NOT = DFHRESP(NORMAL)                                
               MOVE 'ENTER ACCOUNT AND DATES'                                   
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE ACCINI TO ST-ACCOUNT                                            
           MOVE FROMINI TO ST-FROM                                              
           MOVE TOINI TO ST-TO                                                  
           INSPECT ST-ACCOUNT                                                   
               REPLACING ALL X'00' BY SPACE                                     
           INSPECT ST-FROM                                                      
               REPLACING ALL X'00' BY SPACE                                     
           INSPECT ST-TO                                                        
               REPLACING ALL X'00' BY SPACE                                     
           MOVE SPACES TO ST-PAGE-TS ST-PAGE-ID                                 
                          ST-NEXT-TS ST-NEXT-ID                                 
           MOVE 'N' TO ST-HAS-MORE                                              
           MOVE 1 TO ST-PAGE                                                    
           IF ST-ACCOUNT = SPACES OR ST-FROM = SPACES                           
               OR ST-TO = SPACES                                                
               MOVE 'ACCOUNT AND DATES ARE REQUIRED'                            
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           PERFORM FETCH-PAGE.                                                  
       FETCH-PAGE.                                                              
           INITIALIZE MBSTMCA                                                   
           MOVE ST-ACCOUNT TO SM-ACCOUNT-ID                                     
           MOVE ST-FROM TO SM-FROM-DATE                                         
           MOVE ST-TO TO SM-TO-DATE                                             
           MOVE ST-PAGE-TS TO SM-START-TS                                       
           MOVE ST-PAGE-ID TO SM-START-ID                                       
           EXEC CICS LINK                                                       
                PROGRAM('GETSTMT')                                              
                COMMAREA(MBSTMCA)                                               
                LENGTH(1431)                                                    
                RESP(WS-LINK-RESP)                                              
           END-EXEC                                                             
           IF WS-LINK-RESP NOT = DFHRESP(NORMAL)                                
               MOVE 'CICS LINK TO GETSTMT FAILED'                               
                 TO WS-MESSAGE                                                  
               MOVE 'N' TO ST-HAS-MORE                                          
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF SM-RESULT-CODE NOT = '0000'                                       
               MOVE SM-ERROR-TEXT TO WS-MESSAGE                                 
               MOVE 'N' TO ST-HAS-MORE                                          
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE 'Y' TO WS-LOADED                                                
           MOVE SM-NEXT-TS TO ST-NEXT-TS                                        
           MOVE SM-NEXT-ID TO ST-NEXT-ID                                        
           MOVE SM-HAS-MORE TO ST-HAS-MORE.                                     
       DISPLAY-PAGE.                                                            
           MOVE LOW-VALUES TO STMAPO                                            
           MOVE 'MONIBANK - ACCOUNT STATEMENT' TO TITLO                         
           MOVE 'EX: A000000000003 FROM: 2026-11-01'                            
             TO HELPO                                                           
           MOVE ' TO: 2026-11-09' TO HELPO(35:15)                               
           MOVE 'ACCOUNT:' TO LAB1O                                             
           MOVE 'FROM:' TO LAB2O                                                
           MOVE 'TO:' TO LAB3O                                                  
           MOVE ST-ACCOUNT TO ACCINO                                            
           MOVE ST-FROM TO FROMINO                                              
           MOVE ST-TO TO TOINO                                                  
           MOVE 'ENTER=GENERATE PF8=NEXT PF3=EXIT'                              
             TO FOOTO                                                           
           MOVE SPACES TO R01O R02O R03O R04O R05O                              
                          R06O R07O R08O R09O R10O                              
           MOVE SPACES TO SUM1O SUM2O SUM3O STATO                               
           IF WS-LOADED = 'Y'                                                   
               PERFORM FORMAT-SUMMARY                                           
               PERFORM FORMAT-ROWS                                              
           END-IF                                                               
           MOVE WS-MESSAGE TO MSGO                                              
           EXEC CICS SEND                                                       
                MAP('STMAP')                                                    
                MAPSET('STMAPS')                                                
                FROM(STMAPO)                                                    
                ERASE                                                           
                RESP(WS-SEND-RESP)                                              
           END-EXEC                                                             
           IF WS-SEND-RESP NOT = DFHRESP(NORMAL)                                
               EXEC CICS RETURN END-EXEC                                        
           END-IF.                                                              
       FORMAT-SUMMARY.                                                          
           MOVE SPACES TO WS-LINE                                               
           MOVE SM-CURRENCY TO WS-LINE(1:3)                                     
           MOVE 'OPEN:' TO WS-LINE(6:5)                                         
           MOVE SM-OPENING-BAL TO WS-MONEY                                      
           MOVE WS-MONEY TO WS-LINE(12:16)                                      
           MOVE 'CLOSE:' TO WS-LINE(30:6)                                       
           MOVE SM-CLOSING-BAL TO WS-MONEY                                      
           MOVE WS-MONEY TO WS-LINE(37:16)                                      
           MOVE WS-LINE TO SUM1O                                                
           MOVE SPACES TO WS-LINE                                               
           MOVE 'CREDITS:' TO WS-LINE(1:8)                                      
           MOVE SM-CREDIT-TOTAL TO WS-MONEY                                     
           MOVE WS-MONEY TO WS-LINE(10:16)                                      
           MOVE 'DEBITS:' TO WS-LINE(30:7)                                      
           MOVE SM-DEBIT-TOTAL TO WS-MONEY                                      
           MOVE WS-MONEY TO WS-LINE(38:16)                                      
           MOVE WS-LINE TO SUM2O                                                
           MOVE SPACES TO WS-LINE                                               
           MOVE 'CUSTOMER:' TO WS-LINE(1:9)                                     
           MOVE SM-CUSTOMER-ID TO WS-LINE(11:13)                                
           MOVE 'ACCOUNT STATUS:' TO WS-LINE(28:15)                             
           MOVE SM-ACCOUNT-STATUS TO WS-LINE(44:1)                              
           MOVE WS-LINE TO SUM3O                                                
           MOVE SPACES TO WS-HEAD                                               
           MOVE 'TXN ID' TO WS-HEAD(1:6)                                        
           MOVE 'CREATED AT' TO WS-HEAD(15:10)                                  
           MOVE 'TY' TO WS-HEAD(32:2)                                           
           MOVE 'D' TO WS-HEAD(35:1)                                            
           MOVE 'AMOUNT' TO WS-HEAD(37:6)                                       
           MOVE 'BALANCE' TO WS-HEAD(54:7)                                      
           MOVE 'S' TO WS-HEAD(71:1)                                            
           MOVE WS-HEAD TO HEDRO                                                
           MOVE ST-PAGE TO WS-PAGE-EDIT                                         
           MOVE SM-RETURNED-COUNT TO WS-COUNT-EDIT                              
           MOVE 'PAGE' TO STATO(1:4)                                            
           MOVE WS-PAGE-EDIT TO STATO(6:4)                                      
           MOVE 'ROWS' TO STATO(12:4)                                           
           MOVE WS-COUNT-EDIT TO STATO(17:2)                                    
           MOVE 'MORE' TO STATO(22:4)                                           
           MOVE ST-HAS-MORE TO STATO(27:1).                                     
       FORMAT-ROWS.                                                             
           PERFORM VARYING WS-I FROM 1 BY 1                                     
               UNTIL WS-I > SM-RETURNED-COUNT                                   
               MOVE SPACES TO WS-ROW                                            
               MOVE SM-TXN-ID(WS-I) TO WS-ROW(1:13)                             
               MOVE SM-CREATED-AT(WS-I)(1:16)                                   
                 TO WS-ROW(15:16)                                               
               MOVE SM-TXN-TYPE(WS-I) TO WS-ROW(32:2)                           
               MOVE SM-DIRECTION(WS-I) TO WS-ROW(35:1)                          
               MOVE SM-AMOUNT(WS-I) TO WS-MONEY                                 
               MOVE WS-MONEY TO WS-ROW(37:16)                                   
               MOVE SM-BALANCE-AFTER(WS-I) TO WS-MONEY2                         
               MOVE WS-MONEY2 TO WS-ROW(54:16)                                  
               MOVE SM-STATUS(WS-I) TO WS-ROW(71:1)                             
               EVALUATE WS-I                                                    
                   WHEN 1 MOVE WS-ROW TO R01O                                   
                   WHEN 2 MOVE WS-ROW TO R02O                                   
                   WHEN 3 MOVE WS-ROW TO R03O                                   
                   WHEN 4 MOVE WS-ROW TO R04O                                   
                   WHEN 5 MOVE WS-ROW TO R05O                                   
                   WHEN 6 MOVE WS-ROW TO R06O                                   
                   WHEN 7 MOVE WS-ROW TO R07O                                   
                   WHEN 8 MOVE WS-ROW TO R08O                                   
                   WHEN 9 MOVE WS-ROW TO R09O                                   
                   WHEN 10 MOVE WS-ROW TO R10O                                  
               END-EVALUATE                                                     
           END-PERFORM.                                                         
