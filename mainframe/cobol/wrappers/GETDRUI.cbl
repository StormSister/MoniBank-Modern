       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. GETDRUI.                                                     
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           COPY DFHAID.                                                         
           COPY DRMAPS.                                                         
       01  WS-DAY-CA.                                                           
           COPY MBDAYCA.                                                        
       01  WS-SESSION         PIC X VALUE 'Y'.                                  
       01  WS-SESSION-LEN     PIC S9(4) COMP VALUE 1.                           
       01  WS-CA-LEN          PIC S9(4) COMP VALUE 623.                         
       01  WS-RESP            PIC S9(9) COMP-5.                                 
       01  WS-DATE            PIC X(8) VALUE SPACES.                            
       01  WS-FILTER          PIC X(3) VALUE SPACES.                            
       01  WS-MESSAGE         PIC X(76) VALUE SPACES.                           
       01  WS-I               PIC 9(4) COMP.                                    
       01  WS-FOUND           PIC 9(4) COMP VALUE ZERO.                         
       01  WS-CUST-SET        PIC X VALUE 'N'.                                  
       01  WS-CURRENCY        PIC X(3).                                         
       01  WS-COUNT-ROW.                                                        
           05 WS-COUNT-CUR    PIC X(3).                                         
           05 FILLER          PIC X(5) VALUE SPACES.                            
           05 WS-COUNT-OP     PIC Z(8)9.                                        
           05 FILLER          PIC X(4) VALUE SPACES.                            
           05 WS-COUNT-DP     PIC Z(8)9.                                        
           05 FILLER          PIC X(4) VALUE SPACES.                            
           05 WS-COUNT-WD     PIC Z(8)9.                                        
           05 FILLER          PIC X(4) VALUE SPACES.                            
           05 WS-COUNT-IN     PIC Z(8)9.                                        
       01  WS-AMOUNT-ROW.                                                       
           05 WS-AMOUNT-CUR   PIC X(3).                                         
           05 FILLER          PIC X(5) VALUE SPACES.                            
           05 WS-AMOUNT-DP    PIC Z(12)9.99.                                    
           05 FILLER          PIC X(3) VALUE SPACES.                            
           05 WS-AMOUNT-WD    PIC Z(12)9.99.                                    
           05 FILLER          PIC X(3) VALUE SPACES.                            
           05 WS-AMOUNT-IN    PIC Z(12)9.99.                                    
       01  WS-CUST-TEXT       PIC Z(8)9.                                        
       01  WS-ACTIVE-TEXT     PIC Z(8)9.                                        
       01  WS-INACT-TEXT      PIC Z(8)9.                                        
       01  WS-NEW-TEXT        PIC Z(8)9.                                        
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           IF EIBCALEN = ZERO                                                   
               MOVE LOW-VALUES TO DRMAPO                                        
               MOVE 'ENTER BUSINESS DATE YYYYMMDD'                              
                 TO WS-MESSAGE                                                  
               PERFORM SEND-SCREEN                                              
           END-IF                                                               
           IF EIBAID = DFHPF3                                                   
               EXEC CICS RETURN                                                 
                   TRANSID('MB00')                                              
                   IMMEDIATE                                                    
               END-EXEC                                                         
           END-IF                                                               
           IF EIBAID = DFHCLEAR                                                 
               EXEC CICS SEND CONTROL ERASE FREEKB                              
               END-EXEC                                                         
               EXEC CICS RETURN END-EXEC                                        
           END-IF                                                               
           IF EIBAID NOT = DFHENTER                                             
               MOVE LOW-VALUES TO DRMAPO                                        
               MOVE 'PRESS ENTER OR PF3 TO EXIT'                                
                 TO WS-MESSAGE                                                  
               PERFORM SEND-SCREEN                                              
           END-IF                                                               
           PERFORM RECEIVE-SCREEN                                               
           EXEC CICS RETURN END-EXEC.                                           
       RECEIVE-SCREEN.                                                          
           MOVE LOW-VALUES TO DRMAPI                                            
           EXEC CICS RECEIVE                                                    
               MAP('DRMAP')                                                     
               MAPSET('DRMAPS')                                                 
               INTO(DRMAPI)                                                     
               RESP(WS-RESP)                                                    
           END-EXEC                                                             
           IF WS-RESP = DFHRESP(MAPFAIL)                                        
               MOVE LOW-VALUES TO DRMAPO                                        
               MOVE 'ENTER DATE AND PRESS ENTER'                                
                 TO WS-MESSAGE                                                  
               PERFORM SEND-SCREEN                                              
           END-IF                                                               
           IF WS-RESP NOT = DFHRESP(NORMAL)                                     
               MOVE LOW-VALUES TO DRMAPO                                        
               MOVE 'CICS RECEIVE FAILED'                                       
                 TO WS-MESSAGE                                                  
               PERFORM SEND-SCREEN                                              
           END-IF                                                               
           MOVE DTEI TO WS-DATE                                                 
           MOVE CURI TO WS-FILTER                                               
           INSPECT WS-DATE                                                      
               REPLACING ALL X'00' BY SPACE                                     
           INSPECT WS-FILTER                                                    
               REPLACING ALL X'00' BY SPACE                                     
           MOVE LOW-VALUES TO DRMAPO                                            
           MOVE SPACES TO WS-MESSAGE                                            
           IF WS-DATE IS NOT NUMERIC                                            
               MOVE 'DATE MUST BE YYYYMMDD'                                     
                 TO WS-MESSAGE                                                  
               PERFORM SEND-SCREEN                                              
           END-IF                                                               
           IF WS-FILTER NOT = SPACES AND                                        
              WS-FILTER NOT = 'PLN' AND                                         
              WS-FILTER NOT = 'EUR' AND                                         
              WS-FILTER NOT = 'USD'                                             
               MOVE 'USE PLN EUR USD OR BLANK'                                  
                 TO WS-MESSAGE                                                  
               PERFORM SEND-SCREEN                                              
           END-IF                                                               
           PERFORM READ-REPORTS                                                 
           PERFORM SEND-SCREEN.                                                 
        READ-REPORTS.                                                           
           PERFORM INIT-ROWS                                                    
           INITIALIZE WS-DAY-CA                                                 
           MOVE WS-DATE TO DR-BUSINESS-DATE                                     
           MOVE SPACES TO DR-AFTER-CURRENCY                                     
           EXEC CICS LINK                                                       
               PROGRAM('GETDAYRP')                                              
               COMMAREA(WS-DAY-CA)                                              
               LENGTH(WS-CA-LEN)                                                
               RESP(WS-RESP)                                                    
           END-EXEC                                                             
           IF WS-RESP NOT = DFHRESP(NORMAL)                                     
               MOVE 'CICS LINK GETDAYRP FAILED'                                 
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF DR-RESULT-CODE NOT = '0000'                                       
               MOVE DR-ERROR-TEXT TO WS-MESSAGE                                 
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF DR-RETURNED-COUNT > 5                                             
               MOVE 'INVALID REPORT COUNT'                                      
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE ZERO TO WS-FOUND                                                
           MOVE 'N' TO WS-CUST-SET                                              
           PERFORM VARYING WS-I FROM 1 BY 1                                     
               UNTIL WS-I > DR-RETURNED-COUNT                                   
               MOVE DR-CURRENCY(WS-I) TO WS-CURRENCY                            
               IF WS-FILTER = SPACES OR                                         
                  WS-FILTER = WS-CURRENCY                                       
                   IF WS-CURRENCY = 'PLN' OR                                    
                      WS-CURRENCY = 'EUR' OR                                    
                      WS-CURRENCY = 'USD'                                       
                       PERFORM FORMAT-REPORT                                    
                       ADD 1 TO WS-FOUND                                        
                       IF WS-CUST-SET = 'N'                                     
                           PERFORM FORMAT-CUSTOMERS                             
                           MOVE 'Y' TO WS-CUST-SET                              
                       END-IF                                                   
                   END-IF                                                       
               END-IF                                                           
           END-PERFORM                                                          
           IF WS-FOUND = ZERO                                                   
               MOVE 'NO REPORT FOR DATE / CURRENCY'                             
                 TO WS-MESSAGE                                                  
           ELSE                                                                 
               MOVE 'REPORTS LOADED FROM DB2'                                   
                 TO WS-MESSAGE                                                  
           END-IF                                                               
           IF DR-HAS-MORE = 'Y'                                                 
               MOVE 'MORE REPORTS EXIST'                                        
                 TO WS-MESSAGE                                                  
           END-IF.                                                              
        INIT-ROWS.                                                              
           MOVE 'PLN  NO REPORT' TO L1O A1O                                     
           MOVE 'EUR  NO REPORT' TO L2O A2O                                     
           MOVE 'USD  NO REPORT' TO L3O A3O                                     
           IF WS-FILTER NOT = SPACES                                            
               MOVE 'PLN  NOT SELECTED' TO L1O A1O                              
               MOVE 'EUR  NOT SELECTED' TO L2O A2O                              
               MOVE 'USD  NOT SELECTED' TO L3O A3O                              
               EVALUATE WS-FILTER                                               
                   WHEN 'PLN'                                                   
                       MOVE 'PLN  NO REPORT' TO L1O A1O                         
                   WHEN 'EUR'                                                   
                       MOVE 'EUR  NO REPORT' TO L2O A2O                         
                   WHEN 'USD'                                                   
                       MOVE 'USD  NO REPORT' TO L3O A3O                         
               END-EVALUATE                                                     
           END-IF.                                                              
        FORMAT-REPORT.                                                          
           MOVE WS-CURRENCY TO WS-COUNT-CUR                                     
           MOVE DR-OP-COUNT(WS-I) TO WS-COUNT-OP                                
           MOVE DR-DP-COUNT(WS-I) TO WS-COUNT-DP                                
           MOVE DR-WD-COUNT(WS-I) TO WS-COUNT-WD                                
           MOVE DR-IN-COUNT(WS-I) TO WS-COUNT-IN                                
           MOVE WS-CURRENCY TO WS-AMOUNT-CUR                                    
           MOVE DR-DP-AMOUNT(WS-I) TO WS-AMOUNT-DP                              
           MOVE DR-WD-AMOUNT(WS-I) TO WS-AMOUNT-WD                              
           MOVE DR-IN-AMOUNT(WS-I) TO WS-AMOUNT-IN                              
           EVALUATE WS-CURRENCY                                                 
               WHEN 'PLN'                                                       
                   MOVE WS-COUNT-ROW TO L1O                                     
                   MOVE WS-AMOUNT-ROW TO A1O                                    
               WHEN 'EUR'                                                       
                   MOVE WS-COUNT-ROW TO L2O                                     
                   MOVE WS-AMOUNT-ROW TO A2O                                    
               WHEN 'USD'                                                       
                   MOVE WS-COUNT-ROW TO L3O                                     
                   MOVE WS-AMOUNT-ROW TO A3O                                    
           END-EVALUATE.                                                        
        FORMAT-CUSTOMERS.                                                       
           MOVE DR-CUST-COUNT(WS-I) TO WS-CUST-TEXT                             
           MOVE DR-ACTIVE-COUNT(WS-I) TO WS-ACTIVE-TEXT                         
           MOVE DR-INACT-COUNT(WS-I) TO WS-INACT-TEXT                           
           MOVE DR-NEW-COUNT(WS-I) TO WS-NEW-TEXT                               
           MOVE SPACES TO CUSTO                                                 
           STRING                                                               
               'TOTAL=' WS-CUST-TEXT                                            
               ' ACTIVE=' WS-ACTIVE-TEXT                                        
               ' INACTIVE=' WS-INACT-TEXT                                       
               ' NEW=' WS-NEW-TEXT                                              
               DELIMITED BY SIZE                                                
               INTO CUSTO                                                       
           END-STRING.                                                          
       SEND-SCREEN.                                                             
           MOVE WS-DATE TO DTEO                                                 
           MOVE WS-FILTER TO CURO                                               
           MOVE WS-MESSAGE TO MSGO                                              
           EXEC CICS SEND                                                       
               MAP('DRMAP')                                                     
               MAPSET('DRMAPS')                                                 
               FROM(DRMAPO)                                                     
               ERASE                                                            
               FREEKB                                                           
               RESP(WS-RESP)                                                    
           END-EXEC                                                             
           EXEC CICS RETURN                                                     
               TRANSID('MBCF')                                                  
               COMMAREA(WS-SESSION)                                             
               LENGTH(WS-SESSION-LEN)                                           
           END-EXEC.                                                            
