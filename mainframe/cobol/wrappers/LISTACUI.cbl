       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. LISTACUI.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           COPY DFHAID.                                                         
           COPY LACMAPS.                                                        
           COPY MBLACCCA.                                                       
       01  WS-STATE.                                                            
           05 WS-CURSOR       PIC X(13).                                        
           05 WS-HIST-COUNT   PIC 99 COMP-3.                                    
           05 WS-HISTORY OCCURS 20 TIMES PIC X(13).                             
           05 WS-HAS-MORE     PIC X.                                            
           05 WS-NEXT-ID      PIC X(13).                                        
       01  WS-RESP            PIC S9(8) COMP.                                   
       01  WS-LINK-RESP       PIC S9(8) COMP.                                   
       01  WS-I               PIC 99 COMP.                                      
       01  WS-BALANCE-EDIT    PIC Z(12)9.99-.                                   
       01  WS-ROW.                                                              
           05 WS-R-ID         PIC X(13).                                        
           05 FILLER          PIC X.                                            
           05 WS-R-CUSTOMER   PIC X(13).                                        
           05 FILLER          PIC X.                                            
           05 WS-R-BALANCE    PIC X(17).                                        
           05 FILLER          PIC X.                                            
           05 WS-R-CURRENCY   PIC X(3).                                         
           05 FILLER          PIC X.                                            
           05 WS-R-STATUS     PIC X.                                            
           05 FILLER          PIC X(24).                                        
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
           PERFORM FETCH-ACCOUNTS                                               
           PERFORM DISPLAY-ACCOUNTS                                             
           EXEC CICS RETURN                                                     
               TRANSID('MBC6')                                                  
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
                       PERFORM SEARCH-ACCOUNT                                   
                   END-IF                                                       
               END-IF                                                           
           END-IF.                                                              
       SEARCH-ACCOUNT.                                                          
           MOVE LOW-VALUES TO LISTACMI                                          
           EXEC CICS RECEIVE                                                    
               MAP('LISTACM')                                                   
               MAPSET('LACMAPS')                                                
               INTO(LISTACMI)                                                   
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
       FETCH-ACCOUNTS.                                                          
           INITIALIZE MBLACCCA                                                  
           MOVE WS-CURSOR TO MA-START-AFTER-ID                                  
           EXEC CICS LINK                                                       
               PROGRAM('LISTACC')                                               
               COMMAREA(MBLACCCA)                                               
               LENGTH(LENGTH OF MBLACCCA)                                       
               RESP(WS-LINK-RESP)                                               
           END-EXEC                                                             
           IF WS-LINK-RESP NOT = DFHRESP(NORMAL)                                
               MOVE '9999' TO MA-RESULT-CODE                                    
               MOVE 'CICS LINK ERROR' TO MA-ERROR-TEXT                          
           ELSE                                                                 
               IF MA-RESULT-CODE = '0000'                                       
                   MOVE MA-HAS-MORE TO WS-HAS-MORE                              
                   MOVE MA-NEXT-ID TO WS-NEXT-ID                                
               END-IF                                                           
           END-IF.                                                              
       DISPLAY-ACCOUNTS.                                                        
           MOVE LOW-VALUES TO LISTACMO                                          
           MOVE WS-CURSOR TO STARTO                                             
           MOVE SPACES TO WS-INFO                                               
           EVALUATE MA-RESULT-CODE                                              
               WHEN '0000'                                                      
                   PERFORM BUILD-ROWS                                           
                   IF MA-RETURNED-COUNT = ZERO                                  
                       MOVE 'NO ACCOUNTS FOUND'                                 
                         TO WS-INFO                                             
                   ELSE                                                         
                       IF MA-HAS-MORE = 'Y'                                     
                           MOVE 'PF8=NEXT PAGE'                                 
                             TO WS-INFO                                         
                       ELSE                                                     
                           MOVE 'END OF LIST'                                   
                             TO WS-INFO                                         
                       END-IF                                                   
                   END-IF                                                       
               WHEN OTHER                                                       
                   MOVE MA-ERROR-TEXT TO WS-INFO                                
           END-EVALUATE                                                         
           MOVE WS-INFO TO INFOO                                                
           EXEC CICS SEND                                                       
               MAP('LISTACM')                                                   
               MAPSET('LACMAPS')                                                
               FROM(LISTACMO)                                                   
               ERASE FREEKB                                                     
               RESP(WS-RESP)                                                    
           END-EXEC.                                                            
       BUILD-ROWS.                                                              
           PERFORM VARYING WS-I FROM 1 BY 1                                     
               UNTIL WS-I > MA-RETURNED-COUNT                                   
               MOVE SPACES TO WS-ROW                                            
               MOVE MA-ACCOUNT-ID(WS-I) TO WS-R-ID                              
               MOVE MA-CUSTOMER-ID(WS-I) TO WS-R-CUSTOMER                       
               MOVE MA-BALANCE(WS-I)                                            
                 TO WS-BALANCE-EDIT                                             
               MOVE WS-BALANCE-EDIT                                             
                 TO WS-R-BALANCE                                                
               MOVE MA-CURRENCY(WS-I) TO WS-R-CURRENCY                          
               MOVE MA-STATUS(WS-I) TO WS-R-STATUS                              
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
