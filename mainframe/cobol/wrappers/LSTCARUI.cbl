       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. LSTCARUI.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           COPY DFHAID.                                                         
           COPY LCMAPS.                                                         
           COPY MBLCARCA.                                                       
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
               IF ST-MAGIC NOT = 'LCAR'                                         
                   PERFORM RESET-PAGE                                           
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
                       ELSE                                                     
                           MOVE 'END OF CARD LIST'                              
                             TO WS-MESSAGE                                      
                       END-IF                                                   
                   WHEN OTHER                                                   
                       CONTINUE                                                 
               END-EVALUATE                                                     
           ELSE                                                                 
               PERFORM RESET-PAGE                                               
           END-IF                                                               
           PERFORM FETCH-PAGE                                                   
           PERFORM DISPLAY-PAGE                                                 
           EXEC CICS RETURN                                                     
                TRANSID('MBCC')                                                 
                COMMAREA(WS-STATE)                                              
                LENGTH(WS-STATE-LEN)                                            
           END-EXEC.                                                            
       RESET-PAGE.                                                              
           INITIALIZE WS-STATE                                                  
           MOVE 'LCAR' TO ST-MAGIC                                              
           MOVE 1 TO ST-PAGE                                                    
           MOVE 'N' TO ST-HAS-MORE.                                             
       FETCH-PAGE.                                                              
           INITIALIZE MBLCARCA                                                  
           MOVE ST-PAGE-TS TO LC-START-TS                                       
           MOVE ST-PAGE-ID TO LC-START-ID                                       
           EXEC CICS LINK                                                       
                PROGRAM('LISTCARC')                                             
                COMMAREA(MBLCARCA)                                              
                LENGTH(1567)                                                    
                RESP(WS-LINK-RESP)                                              
           END-EXEC                                                             
           IF WS-LINK-RESP NOT = DFHRESP(NORMAL)                                
               MOVE 'CICS LINK TO LISTCARC FAILED'                              
                 TO WS-MESSAGE                                                  
               MOVE 'N' TO ST-HAS-MORE                                          
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF LC-RESULT-CODE NOT = '0000'                                       
               MOVE LC-ERROR-TEXT TO WS-MESSAGE                                 
               IF WS-MESSAGE = SPACES                                           
                   MOVE 'LISTCARC RETURNED ERROR'                               
                     TO WS-MESSAGE                                              
               END-IF                                                           
               MOVE 'N' TO ST-HAS-MORE                                          
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE LC-NEXT-TS TO ST-NEXT-TS                                        
           MOVE LC-NEXT-ID TO ST-NEXT-ID                                        
           MOVE LC-HAS-MORE TO ST-HAS-MORE.                                     
       DISPLAY-PAGE.                                                            
           MOVE LOW-VALUES TO LISTCMO                                           
           MOVE 'MONIBANK - ALL PAYMENT CARDS' TO TITLO                         
           MOVE 'ALL ACCOUNTS / ALL CUSTOMERS - NEWEST FIRST'                   
             TO HELPO                                                           
           MOVE 'PF8=NEXT PAGE     PF3=EXIT' TO FOOTO                           
           MOVE SPACES TO WS-HDR                                                
           MOVE 'CARD ID' TO WS-HDR(1:7)                                        
           MOVE 'ACCOUNT ID' TO WS-HDR(15:10)                                   
           MOVE 'CUSTOMER ID' TO WS-HDR(29:11)                                  
           MOVE 'MASKED NUMBER' TO WS-HDR(43:13)                                
           MOVE 'S' TO WS-HDR(60:1)                                             
           MOVE 'T' TO WS-HDR(62:1)                                             
           MOVE 'NW' TO WS-HDR(64:2)                                            
           MOVE 'EXPIRY' TO WS-HDR(67:6)                                        
           MOVE WS-HDR TO HEDRO                                                 
           MOVE SPACES TO R01O R02O R03O R04O R05O                              
                          R06O R07O R08O R09O R10O                              
           IF WS-LINK-RESP = DFHRESP(NORMAL)                                    
               AND LC-RESULT-CODE = '0000'                                      
               PERFORM VARYING WS-I FROM 1 BY 1                                 
                   UNTIL WS-I > LC-RETURNED-COUNT                               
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
           MOVE LC-RETURNED-COUNT TO WS-COUNT-EDIT                              
           MOVE SPACES TO STATO                                                 
           MOVE 'PAGE ' TO STATO(1:5)                                           
           MOVE WS-PAGE-EDIT TO STATO(6:4)                                      
           MOVE '   ROWS ' TO STATO(10:8)                                       
           MOVE WS-COUNT-EDIT TO STATO(18:2)                                    
           MOVE '   MORE ' TO STATO(20:8)                                       
           MOVE ST-HAS-MORE TO STATO(28:1)                                      
           MOVE WS-MESSAGE TO MSGO                                              
           EXEC CICS SEND                                                       
                MAP('LISTCM')                                                   
                MAPSET('LCMAPS')                                                
                FROM(LISTCMO)                                                   
                ERASE                                                           
                RESP(WS-SEND-RESP)                                              
           END-EXEC                                                             
           IF WS-SEND-RESP NOT = DFHRESP(NORMAL)                                
               EXEC CICS RETURN END-EXEC                                        
           END-IF.                                                              
       FORMAT-ROW.                                                              
           MOVE SPACES TO WS-ROW                                                
           MOVE LC-CARD-ID(WS-I) TO WS-ROW(1:13)                                
           MOVE LC-ACCOUNT-ID(WS-I) TO WS-ROW(15:13)                            
           MOVE LC-CUSTOMER-ID(WS-I) TO WS-ROW(29:13)                           
           MOVE LC-MASKED-NUMBER(WS-I) TO WS-ROW(43:16)                         
           MOVE LC-STATUS(WS-I) TO WS-ROW(60:1)                                 
           MOVE LC-TYPE(WS-I) TO WS-ROW(62:1)                                   
           MOVE LC-NETWORK(WS-I) TO WS-ROW(64:2)                                
           MOVE LC-EXPIRY(WS-I) TO WS-ROW(67:6).                                
