       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. LISTTXUI.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           COPY DFHAID.                                                         
           COPY LTXAMPS.                                                        
           COPY MBATXNCA.                                                       
       01 WS-STATE.                                                             
          05 ST-MAGIC         PIC X(4).                                         
          05 ST-PAGE-TS       PIC X(26).                                        
          05 ST-PAGE-ID       PIC X(13).                                        
          05 ST-NEXT-TS       PIC X(26).                                        
          05 ST-NEXT-ID       PIC X(13).                                        
          05 ST-HAS-MORE      PIC X.                                            
          05 ST-PAGE          PIC 9(4) COMP.                                    
       01 WS-STATE-LEN        PIC S9(4) COMP VALUE 85.                          
       01 WS-LINK-RESP        PIC S9(8) COMP.                                   
       01 WS-SEND-RESP        PIC S9(8) COMP.                                   
       01 WS-I                PIC 9(4) COMP.                                    
       01 WS-ROW              PIC X(78).                                        
       01 WS-HDR              PIC X(78).                                        
       01 WS-MESSAGE          PIC X(78).                                        
       01 WS-AMT-EDIT         PIC Z(12)9.99.                                    
       01 WS-PAGE-EDIT        PIC ZZZ9.                                         
       01 WS-COUNT-EDIT       PIC Z9.                                           
       LINKAGE SECTION.                                                         
       01 DFHCOMMAREA         PIC X(85).                                        
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           MOVE SPACES TO WS-MESSAGE                                            
           INITIALIZE WS-STATE                                                  
           IF EIBCALEN = WS-STATE-LEN                                           
               MOVE DFHCOMMAREA TO WS-STATE                                     
               IF ST-MAGIC NOT = 'LTXA'                                         
                   PERFORM RESET-PAGE                                           
               END-IF                                                           
           ELSE                                                                 
               PERFORM RESET-PAGE                                               
           END-IF                                                               
           IF EIBCALEN = WS-STATE-LEN                                           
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
                       ELSE                                                     
                           MOVE 'END OF TRANSACTION LIST'                       
                             TO WS-MESSAGE                                      
                       END-IF                                                   
                   WHEN OTHER                                                   
                       CONTINUE                                                 
               END-EVALUATE                                                     
           END-IF                                                               
           PERFORM FETCH-PAGE                                                   
           PERFORM DISPLAY-PAGE                                                 
           EXEC CICS RETURN                                                     
                TRANSID('MBC9')                                                 
                COMMAREA(WS-STATE)                                              
                LENGTH(WS-STATE-LEN)                                            
           END-EXEC.                                                            
       RESET-PAGE.                                                              
           INITIALIZE WS-STATE                                                  
           MOVE 'LTXA' TO ST-MAGIC                                              
           MOVE 1 TO ST-PAGE                                                    
           MOVE 'N' TO ST-HAS-MORE.                                             
       FETCH-PAGE.                                                              
           INITIALIZE MBATXNCA                                                  
           MOVE ST-PAGE-TS TO AT-START-TS                                       
           MOVE ST-PAGE-ID TO AT-START-ID                                       
           EXEC CICS LINK                                                       
                PROGRAM('LISTTXNA')                                             
                COMMAREA(MBATXNCA)                                              
                LENGTH(1437)                                                    
                RESP(WS-LINK-RESP)                                              
           END-EXEC                                                             
           IF WS-LINK-RESP NOT = DFHRESP(NORMAL)                                
               MOVE 'CICS LINK TO LISTTXNA FAILED'                              
                 TO WS-MESSAGE                                                  
               MOVE 'N' TO ST-HAS-MORE                                          
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF AT-RESULT-CODE NOT = '0000'                                       
               MOVE 'LISTTXNA RETURNED ERROR'                                   
                 TO WS-MESSAGE                                                  
               MOVE 'N' TO ST-HAS-MORE                                          
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE AT-NEXT-TS TO ST-NEXT-TS                                        
           MOVE AT-NEXT-ID TO ST-NEXT-ID                                        
           MOVE AT-HAS-MORE TO ST-HAS-MORE.                                     
       DISPLAY-PAGE.                                                            
           MOVE LOW-VALUES TO LTXAMAPO                                          
           MOVE 'MONIBANK - ALL TRANSACTIONS' TO TITLO                          
           MOVE 'PF8=NEXT PAGE     PF3=EXIT' TO FOOTO                           
           MOVE SPACES TO WS-HDR                                                
           MOVE 'TXN ID' TO WS-HDR(1:6)                                         
           MOVE 'ACCOUNT' TO WS-HDR(15:7)                                       
           MOVE 'TY' TO WS-HDR(29:2)                                            
           MOVE 'D' TO WS-HDR(32:1)                                             
           MOVE 'CUR' TO WS-HDR(34:3)                                           
           MOVE 'AMOUNT' TO WS-HDR(38:6)                                        
           MOVE 'CREATED AT' TO WS-HDR(55:10)                                   
           MOVE 'S' TO WS-HDR(75:1)                                             
           MOVE WS-HDR TO HEDRO                                                 
           MOVE SPACES TO R01O R02O R03O R04O R05O                              
                          R06O R07O R08O R09O R10O                              
           IF WS-LINK-RESP = DFHRESP(NORMAL)                                    
               AND AT-RESULT-CODE = '0000'                                      
               PERFORM VARYING WS-I FROM 1 BY 1                                 
                   UNTIL WS-I > AT-RETURNED-COUNT                               
                   PERFORM FORMAT-ROW                                           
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
               END-PERFORM                                                      
           END-IF                                                               
           MOVE ST-PAGE TO WS-PAGE-EDIT                                         
           MOVE AT-RETURNED-COUNT TO WS-COUNT-EDIT                              
           MOVE SPACES TO STATO                                                 
           MOVE 'PAGE ' TO STATO(1:5)                                           
           MOVE WS-PAGE-EDIT TO STATO(6:4)                                      
           MOVE '   ROWS ' TO STATO(10:8)                                       
           MOVE WS-COUNT-EDIT TO STATO(18:2)                                    
           MOVE '   MORE ' TO STATO(20:8)                                       
           MOVE ST-HAS-MORE TO STATO(28:1)                                      
           MOVE WS-MESSAGE TO MSGO                                              
           EXEC CICS SEND                                                       
                MAP('LTXAMAP')                                                  
                MAPSET('LTXAMPS')                                               
                FROM(LTXAMAPO)                                                  
                ERASE                                                           
                RESP(WS-SEND-RESP)                                              
           END-EXEC                                                             
           IF WS-SEND-RESP NOT = DFHRESP(NORMAL)                                
               EXEC CICS RETURN END-EXEC                                        
           END-IF.                                                              
       FORMAT-ROW.                                                              
           MOVE SPACES TO WS-ROW                                                
           MOVE AT-TXN-ID(WS-I) TO WS-ROW(1:13)                                 
           MOVE AT-ACCOUNT-ID(WS-I) TO WS-ROW(15:13)                            
           MOVE AT-TXN-TYPE(WS-I) TO WS-ROW(29:2)                               
           MOVE AT-DIRECTION(WS-I) TO WS-ROW(32:1)                              
           MOVE AT-CURRENCY(WS-I) TO WS-ROW(34:3)                               
           MOVE AT-AMOUNT(WS-I) TO WS-AMT-EDIT                                  
           MOVE WS-AMT-EDIT TO WS-ROW(38:16)                                    
           MOVE AT-CREATED-AT(WS-I)(1:19)                                       
             TO WS-ROW(55:19)                                                   
           MOVE AT-STATUS(WS-I) TO WS-ROW(75:1).                                
