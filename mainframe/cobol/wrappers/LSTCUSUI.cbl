       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. LSTCUSUI.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           COPY DFHAID.                                                         
           COPY LSTMAPS.                                                        
           COPY MBLISTCA.                                                       
       01  WS-STATE.                                                            
           05 WS-CURSOR       PIC X(13).                                        
           05 WS-HIST-COUNT   PIC 99 COMP-3.                                    
           05 WS-HISTORY OCCURS 20 TIMES PIC X(13).                             
           05 WS-HAS-MORE     PIC X.                                            
           05 WS-NEXT-ID      PIC X(13).                                        
       01  WS-RESP            PIC S9(8) COMP.                                   
       01  WS-LINK-RESP       PIC S9(8) COMP.                                   
       01  WS-I               PIC 99 COMP.                                      
       01  WS-ROW.                                                              
           05 WS-R-ID         PIC X(13).                                        
           05 FILLER          PIC X.                                            
           05 WS-R-COUNTRY    PIC X(2).                                         
           05 FILLER          PIC X.                                            
           05 WS-R-FIRST      PIC X(20).                                        
           05 FILLER          PIC X.                                            
           05 WS-R-LAST       PIC X(30).                                        
           05 FILLER          PIC X.                                            
           05 WS-R-STATUS     PIC X.                                            
           05 FILLER          PIC X(5).                                         
       01  WS-INFO            PIC X(75).                                        
       LINKAGE SECTION.                                                         
       01  DFHCOMMAREA        PIC X(289).                                       
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           INITIALIZE WS-STATE                                                  
           MOVE SPACES TO WS-CURSOR WS-NEXT-ID                                  
           MOVE 'N' TO WS-HAS-MORE                                              
           IF EIBCALEN = LENGTH OF WS-STATE                                     
               MOVE DFHCOMMAREA TO WS-STATE                                     
               PERFORM PROCESS-INPUT                                            
           END-IF                                                               
           PERFORM FETCH-CUSTOMERS                                              
           PERFORM DISPLAY-CUSTOMERS                                            
           EXEC CICS RETURN                                                     
               TRANSID('MBC4')                                                  
               COMMAREA(WS-STATE)                                               
               LENGTH(LENGTH OF WS-STATE)                                       
           END-EXEC.                                                            
       PROCESS-INPUT.                                                           
           IF EIBAID = DFHPF3                                                   
               EXEC CICS RETURN                                                 
                   TRANSID('MB00')                                              
                   IMMEDIATE                                                    
               END-EXEC                                                         
           END-IF                                                               
           IF EIBAID = DFHPF8                                                   
               PERFORM NEXT-PAGE                                                
           ELSE                                                                 
               IF EIBAID = DFHPF7                                               
                   PERFORM PREVIOUS-PAGE                                        
               ELSE                                                             
                   IF EIBAID = DFHENTER                                         
                       PERFORM SEARCH-CUSTOMER                                  
                   END-IF                                                       
               END-IF                                                           
           END-IF.                                                              
       SEARCH-CUSTOMER.                                                         
           MOVE LOW-VALUES TO LSTCUSMI                                          
           EXEC CICS RECEIVE                                                    
               MAP('LSTCUSM')                                                   
               MAPSET('LSTMAPS')                                                
               INTO(LSTCUSMI)                                                   
               RESP(WS-RESP)                                                    
           END-EXEC                                                             
           IF WS-RESP = DFHRESP(NORMAL)                                         
               IF STARTL > ZERO                                                 
                   MOVE STARTI TO WS-CURSOR                                     
                   MOVE ZERO TO WS-HIST-COUNT                                   
                   MOVE 'N' TO WS-HAS-MORE                                      
               END-IF                                                           
           END-IF.                                                              
       NEXT-PAGE.                                                               
           IF WS-HAS-MORE = 'Y'                                                 
               IF WS-HIST-COUNT < 20                                            
                   ADD 1 TO WS-HIST-COUNT                                       
                   MOVE WS-CURSOR                                               
                     TO WS-HISTORY(WS-HIST-COUNT)                               
                   MOVE WS-NEXT-ID TO WS-CURSOR                                 
               END-IF                                                           
           END-IF.                                                              
       PREVIOUS-PAGE.                                                           
           IF WS-HIST-COUNT > ZERO                                              
               MOVE WS-HISTORY(WS-HIST-COUNT)                                   
                 TO WS-CURSOR                                                   
               SUBTRACT 1 FROM WS-HIST-COUNT                                    
           END-IF.                                                              
       FETCH-CUSTOMERS.                                                         
           INITIALIZE MBLISTCA                                                  
           MOVE WS-CURSOR TO ML-START-AFTER-ID                                  
           EXEC CICS LINK                                                       
               PROGRAM('LISTCUSC')                                              
               COMMAREA(MBLISTCA)                                               
               LENGTH(LENGTH OF MBLISTCA)                                       
               RESP(WS-LINK-RESP)                                               
           END-EXEC                                                             
           IF WS-LINK-RESP NOT = DFHRESP(NORMAL)                                
               MOVE '9999' TO ML-RESULT-CODE                                    
               MOVE 'CICS LINK ERROR' TO ML-ERROR-TEXT                          
           ELSE                                                                 
               IF ML-RESULT-CODE = '0000'                                       
                   MOVE ML-HAS-MORE TO WS-HAS-MORE                              
                   MOVE ML-NEXT-ID TO WS-NEXT-ID                                
               END-IF                                                           
           END-IF.                                                              
       DISPLAY-CUSTOMERS.                                                       
           MOVE LOW-VALUES TO LSTCUSMO                                          
           MOVE WS-CURSOR TO STARTO                                             
           MOVE SPACES TO WS-INFO                                               
           EVALUATE ML-RESULT-CODE                                              
               WHEN '0000'                                                      
                   PERFORM BUILD-ROWS                                           
                   IF ML-RETURNED-COUNT = ZERO                                  
                       MOVE 'NO CUSTOMERS FOUND'                                
                         TO WS-INFO                                             
                   ELSE                                                         
                       IF ML-HAS-MORE = 'Y'                                     
                           MOVE 'PF8=NEXT PAGE'                                 
                             TO WS-INFO                                         
                       ELSE                                                     
                           MOVE 'END OF LIST'                                   
                             TO WS-INFO                                         
                       END-IF                                                   
                   END-IF                                                       
               WHEN OTHER                                                       
                   MOVE ML-ERROR-TEXT TO WS-INFO                                
           END-EVALUATE                                                         
           MOVE WS-INFO TO INFOO                                                
           EXEC CICS SEND                                                       
               MAP('LSTCUSM')                                                   
               MAPSET('LSTMAPS')                                                
               FROM(LSTCUSMO)                                                   
               ERASE FREEKB                                                     
               RESP(WS-RESP)                                                    
           END-EXEC.                                                            
       BUILD-ROWS.                                                              
           PERFORM VARYING WS-I FROM 1 BY 1                                     
               UNTIL WS-I > ML-RETURNED-COUNT                                   
               MOVE SPACES TO WS-ROW                                            
               MOVE ML-CUSTOMER-ID(WS-I) TO WS-R-ID                             
               MOVE ML-COUNTRY(WS-I) TO WS-R-COUNTRY                            
               MOVE ML-FIRST-NAME(WS-I) TO WS-R-FIRST                           
               MOVE ML-LAST-NAME(WS-I) TO WS-R-LAST                             
               MOVE ML-STATUS(WS-I) TO WS-R-STATUS                              
               PERFORM PUT-ROW                                                  
           END-PERFORM.                                                         
       PUT-ROW.                                                                 
           EVALUATE WS-I                                                        
               WHEN 1 MOVE WS-ROW TO ROW01O                                     
               WHEN 2 MOVE WS-ROW TO ROW02O                                     
               WHEN 3 MOVE WS-ROW TO ROW03O                                     
               WHEN 4 MOVE WS-ROW TO ROW04O                                     
               WHEN 5 MOVE WS-ROW TO ROW05O                                     
               WHEN 6 MOVE WS-ROW TO ROW06O                                     
               WHEN 7 MOVE WS-ROW TO ROW07O                                     
               WHEN 8 MOVE WS-ROW TO ROW08O                                     
               WHEN 9 MOVE WS-ROW TO ROW09O                                     
               WHEN 10 MOVE WS-ROW TO ROW10O                                    
           END-EVALUATE.                                                        
