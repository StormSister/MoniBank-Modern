       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. SETCARUI.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           COPY DFHAID.                                                         
           COPY SCMAPS.                                                         
       01 WS-CARD-CA.                                                           
           COPY MBSCARCA.                                                       
       01 WS-STATE.                                                             
          05 ST-MAGIC          PIC X(4).                                        
          05 ST-CARD-ID        PIC X(13).                                       
          05 ST-CHANGE-STATUS  PIC X.                                           
          05 ST-NEW-STATUS     PIC X.                                           
          05 ST-CHANGE-LIMIT   PIC X.                                           
          05 ST-RESERVED       PIC X.                                           
          05 ST-LIMIT-TEXT     PIC X(16).                                       
       01 WS-STATE-LEN         PIC S9(4) COMP VALUE 37.                         
       01 WS-RECV-RESP         PIC S9(8) COMP.                                  
       01 WS-SEND-RESP         PIC S9(8) COMP.                                  
       01 WS-LINK-RESP         PIC S9(8) COMP.                                  
       01 WS-MESSAGE           PIC X(78).                                       
       01 WS-INFO              PIC X(78).                                       
       01 WS-STATUS            PIC X(78).                                       
       01 WS-LIMIT-NUM         PIC S9(16)V99 COMP-3.                            
       01 WS-LIMIT-EDIT        PIC Z(12)9.99.                                   
       LINKAGE SECTION.                                                         
       01 DFHCOMMAREA          PIC X(37).                                       
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           MOVE SPACES TO WS-MESSAGE WS-INFO WS-STATUS                          
           INITIALIZE WS-STATE                                                  
           IF EIBCALEN = WS-STATE-LEN                                           
               MOVE DFHCOMMAREA TO WS-STATE                                     
               IF ST-MAGIC NOT = 'SCR1'                                         
                   PERFORM RESET-FORM                                           
               END-IF                                                           
               EVALUATE EIBAID                                                  
                   WHEN DFHPF3                                                  
                       EXEC CICS RETURN                                         
                       TRANSID('MB00')                                          
                       IMMEDIATE                                                
                   END-EXEC                                                     
                   WHEN DFHENTER                                                
                       PERFORM READ-FORM                                        
                   WHEN OTHER                                                   
                       MOVE 'ENTER=UPDATE CARD  PF3=EXIT'                       
                         TO WS-MESSAGE                                          
               END-EVALUATE                                                     
           ELSE                                                                 
               PERFORM RESET-FORM                                               
           END-IF                                                               
           PERFORM DISPLAY-FORM                                                 
           EXEC CICS RETURN                                                     
                TRANSID('MBCD')                                                 
                COMMAREA(WS-STATE)                                              
                LENGTH(WS-STATE-LEN)                                            
           END-EXEC.                                                            
       RESET-FORM.                                                              
           INITIALIZE WS-STATE                                                  
           MOVE 'SCR1' TO ST-MAGIC                                              
           MOVE SPACES TO ST-CARD-ID                                            
                          ST-NEW-STATUS ST-LIMIT-TEXT                           
           MOVE 'N' TO ST-CHANGE-STATUS ST-CHANGE-LIMIT.                        
       READ-FORM.                                                               
           MOVE LOW-VALUES TO SETCMI                                            
           EXEC CICS RECEIVE                                                    
                MAP('SETCM')                                                    
                MAPSET('SCMAPS')                                                
                INTO(SETCMI)                                                    
                RESP(WS-RECV-RESP)                                              
           END-EXEC                                                             
           IF WS-RECV-RESP NOT = DFHRESP(NORMAL)                                
               MOVE 'ENTER CARD DATA TO UPDATE'                                 
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE CARDI TO ST-CARD-ID                                             
           MOVE CSTAI TO ST-CHANGE-STATUS                                       
           MOVE NSTAI TO ST-NEW-STATUS                                          
           MOVE CLIMI TO ST-CHANGE-LIMIT                                        
           MOVE NLIMI TO ST-LIMIT-TEXT                                          
           INSPECT ST-CARD-ID                                                   
               REPLACING ALL X'00' BY SPACE                                     
           INSPECT ST-CHANGE-STATUS                                             
               REPLACING ALL X'00' BY SPACE                                     
           INSPECT ST-NEW-STATUS                                                
               REPLACING ALL X'00' BY SPACE                                     
           INSPECT ST-CHANGE-LIMIT                                              
               REPLACING ALL X'00' BY SPACE                                     
           INSPECT ST-LIMIT-TEXT                                                
               REPLACING ALL X'00' BY SPACE                                     
           IF ST-CARD-ID = SPACES                                               
               MOVE 'CARD ID REQUIRED' TO WS-MESSAGE                            
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF ST-CHANGE-STATUS NOT = 'Y'                                        
               AND ST-CHANGE-STATUS NOT = 'N'                                   
               MOVE 'CHANGE STATUS MUST BE Y OR N'                              
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF ST-CHANGE-LIMIT NOT = 'Y'                                         
               AND ST-CHANGE-LIMIT NOT = 'N'                                    
               MOVE 'CHANGE LIMIT MUST BE Y OR N'                               
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF ST-CHANGE-STATUS = 'N'                                            
               AND ST-CHANGE-LIMIT = 'N'                                        
               MOVE 'SELECT STATUS AND/OR LIMIT CHANGE'                         
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF ST-CHANGE-STATUS = 'Y'                                            
               IF ST-NEW-STATUS NOT = 'A'                                       
                   AND ST-NEW-STATUS NOT = 'I'                                  
                   AND ST-NEW-STATUS NOT = 'B'                                  
                   AND ST-NEW-STATUS NOT = 'C'                                  
                   MOVE 'STATUS MUST BE A I B OR C'                             
                     TO WS-MESSAGE                                              
                   EXIT PARAGRAPH                                               
               END-IF                                                           
           END-IF                                                               
           MOVE ZERO TO WS-LIMIT-NUM                                            
           IF ST-CHANGE-LIMIT = 'Y'                                             
               IF ST-LIMIT-TEXT = SPACES                                        
                   MOVE 'NEW LIMIT REQUIRED'                                    
                     TO WS-MESSAGE                                              
                   EXIT PARAGRAPH                                               
               END-IF                                                           
               IF FUNCTION TEST-NUMVAL(ST-LIMIT-TEXT)                           
                   NOT = ZERO                                                   
                   MOVE 'INVALID LIMIT (EX: 1500.00)'                           
                     TO WS-MESSAGE                                              
                   EXIT PARAGRAPH                                               
               END-IF                                                           
               COMPUTE WS-LIMIT-NUM =                                           
                   FUNCTION NUMVAL(ST-LIMIT-TEXT)                               
               IF WS-LIMIT-NUM < ZERO                                           
                   OR WS-LIMIT-NUM > 9999999999999.99                           
                   MOVE 'LIMIT OUT OF RANGE'                                    
                     TO WS-MESSAGE                                              
                   EXIT PARAGRAPH                                               
               END-IF                                                           
           END-IF                                                               
           PERFORM UPDATE-CARD.                                                 
       UPDATE-CARD.                                                             
           INITIALIZE WS-CARD-CA                                                
           MOVE ST-CARD-ID TO SC-CARD-ID                                        
           MOVE ST-CHANGE-STATUS TO SC-CHANGE-STATUS                            
           MOVE ST-NEW-STATUS TO SC-NEW-STATUS                                  
           MOVE ST-CHANGE-LIMIT TO SC-CHANGE-LIMIT                              
           MOVE WS-LIMIT-NUM TO SC-NEW-LIMIT                                    
           EXEC CICS LINK                                                       
                PROGRAM('SETCARDC')                                             
                COMMAREA(WS-CARD-CA)                                            
                LENGTH(210)                                                     
                RESP(WS-LINK-RESP)                                              
           END-EXEC                                                             
           IF WS-LINK-RESP NOT = DFHRESP(NORMAL)                                
               MOVE 'CICS LINK TO SETCARDC FAILED'                              
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF SC-RESULT-CODE NOT = '0000'                                       
               MOVE SC-ERROR-TEXT TO WS-MESSAGE                                 
               IF WS-MESSAGE = SPACES                                           
                   MOVE 'CARD UPDATE FAILED'                                    
                     TO WS-MESSAGE                                              
               END-IF                                                           
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE 'CARD UPDATED' TO WS-MESSAGE                                    
           MOVE SPACES TO WS-INFO WS-STATUS                                     
           MOVE 'CARD:' TO WS-INFO(1:5)                                         
           MOVE SC-CARD-ID TO WS-INFO(7:13)                                     
           MOVE 'MASKED:' TO WS-INFO(23:7)                                      
           MOVE SC-MASKED-NUMBER TO WS-INFO(31:16)                              
           MOVE 'ACCOUNT:' TO WS-STATUS(1:8)                                    
           MOVE SC-ACCOUNT-ID TO WS-STATUS(10:13)                               
           MOVE 'STATUS:' TO WS-STATUS(27:7)                                    
           MOVE SC-CARD-STATUS TO WS-STATUS(35:1)                               
           MOVE 'LIMIT:' TO WS-STATUS(39:6)                                     
           MOVE SC-DAILY-LIMIT TO WS-LIMIT-EDIT                                 
           MOVE WS-LIMIT-EDIT TO WS-STATUS(46:16).                              
       DISPLAY-FORM.                                                            
           MOVE LOW-VALUES TO SETCMO                                            
           MOVE 'MONIBANK - UPDATE PAYMENT CARD' TO TITLO                       
           MOVE 'EX: K000000000001 Y A Y 1500.00'                               
             TO HELPO                                                           
           MOVE 'CARD ID:' TO LAB1O                                             
           MOVE 'CHANGE STATUS:' TO LAB2O                                       
           MOVE 'NEW STATUS:' TO LAB3O                                          
           MOVE 'CHANGE LIMIT:' TO LAB4O                                        
           MOVE 'NEW LIMIT:' TO LAB5O                                           
           MOVE 'UPDATED CARD' TO HEDRO                                         
           MOVE ST-CARD-ID TO CARDO                                             
           MOVE ST-CHANGE-STATUS TO CSTAO                                       
           MOVE ST-NEW-STATUS TO NSTAO                                          
           MOVE ST-CHANGE-LIMIT TO CLIMO                                        
           MOVE ST-LIMIT-TEXT TO NLIMO                                          
           MOVE WS-INFO TO INFOO                                                
           MOVE WS-STATUS TO STATO                                              
           MOVE WS-MESSAGE TO MSGO                                              
           MOVE 'ENTER=UPDATE CARD    PF3=EXIT'                                 
             TO FOOTO                                                           
           EXEC CICS SEND                                                       
                MAP('SETCM')                                                    
                MAPSET('SCMAPS')                                                
                FROM(SETCMO)                                                    
                ERASE                                                           
                RESP(WS-SEND-RESP)                                              
           END-EXEC                                                             
           IF WS-SEND-RESP NOT = DFHRESP(NORMAL)                                
               EXEC CICS RETURN END-EXEC                                        
           END-IF.                                                              
