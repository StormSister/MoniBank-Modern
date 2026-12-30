       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. MBMENU.                                                      
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           COPY DFHAID.                                                         
           COPY MBMENUS.                                                        
       01  WS-SESSION         PIC X VALUE 'Y'.                                  
       01  WS-SESSION-LEN     PIC S9(4) COMP VALUE 1.                           
       01  WS-RESP            PIC S9(9) COMP-5.                                 
       01  WS-OPTION          PIC X(2) VALUE SPACES.                            
       01  WS-MESSAGE         PIC X(76) VALUE SPACES.                           
       01  WS-TARGET          PIC X(4) VALUE SPACES.                            
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           IF EIBCALEN = ZERO                                                   
               MOVE LOW-VALUES TO MBMENUO                                       
               MOVE 'SELECT AN OPTION AND PRESS ENTER'                          
                 TO WS-MESSAGE                                                  
               PERFORM SEND-MENU                                                
           END-IF                                                               
           IF EIBAID = DFHPF3 OR EIBAID = DFHCLEAR                              
               EXEC CICS SEND CONTROL ERASE FREEKB                              
               END-EXEC                                                         
               EXEC CICS RETURN END-EXEC                                        
           END-IF                                                               
           IF EIBAID NOT = DFHENTER                                             
               MOVE LOW-VALUES TO MBMENUO                                       
               MOVE 'PRESS ENTER OR PF3 TO EXIT'                                
                 TO WS-MESSAGE                                                  
               PERFORM SEND-MENU                                                
           END-IF                                                               
           PERFORM RECEIVE-MENU                                                 
           EXEC CICS RETURN END-EXEC.                                           
       RECEIVE-MENU.                                                            
           MOVE LOW-VALUES TO MBMENUI                                           
           EXEC CICS RECEIVE                                                    
               MAP('MBMENU')                                                    
               MAPSET('MBMENUS')                                                
               INTO(MBMENUI)                                                    
               RESP(WS-RESP)                                                    
           END-EXEC                                                             
           IF WS-RESP = DFHRESP(MAPFAIL)                                        
               MOVE LOW-VALUES TO MBMENUO                                       
               MOVE 'ENTER AN OPTION FROM 01 TO 15'                             
                 TO WS-MESSAGE                                                  
               PERFORM SEND-MENU                                                
           END-IF                                                               
           IF WS-RESP NOT = DFHRESP(NORMAL)                                     
               MOVE LOW-VALUES TO MBMENUO                                       
               MOVE 'CICS RECEIVE FAILED'                                       
                 TO WS-MESSAGE                                                  
               PERFORM SEND-MENU                                                
           END-IF                                                               
           MOVE OPTI TO WS-OPTION                                               
           INSPECT WS-OPTION                                                    
               REPLACING ALL X'00' BY SPACE                                     
           IF WS-OPTION(1:1) >= '1' AND                                         
              WS-OPTION(1:1) <= '9' AND                                         
              WS-OPTION(2:1) = SPACE                                            
               MOVE WS-OPTION(1:1) TO WS-OPTION(2:1)                            
               MOVE '0' TO WS-OPTION(1:1)                                       
           END-IF                                                               
           MOVE LOW-VALUES TO MBMENUO                                           
           MOVE SPACES TO WS-MESSAGE WS-TARGET                                  
           PERFORM SELECT-TRANSACTION                                           
           IF WS-TARGET NOT = SPACES                                            
              EXEC CICS RETURN                                                  
                   TRANSID(WS-TARGET)                                           
                   IMMEDIATE                                                    
               END-EXEC                                                         
           END-IF                                                               
           PERFORM SEND-MENU.                                                   
       SELECT-TRANSACTION.                                                      
           EVALUATE WS-OPTION                                                   
               WHEN '01'                                                        
                   MOVE 'MBC3' TO WS-TARGET                                     
               WHEN '02'                                                        
                   MOVE 'MBC1' TO WS-TARGET                                     
               WHEN '03'                                                        
                   MOVE 'MBC2' TO WS-TARGET                                     
               WHEN '04'                                                        
                   MOVE 'MBC4' TO WS-TARGET                                     
               WHEN '05'                                                        
                   MOVE 'MBC5' TO WS-TARGET                                     
               WHEN '06'                                                        
                   MOVE 'MBC7' TO WS-TARGET                                     
               WHEN '07'                                                        
                   MOVE 'MBC6' TO WS-TARGET                                     
               WHEN '08'                                                        
                   MOVE 'MBCB' TO WS-TARGET                                     
               WHEN '09'                                                        
                   MOVE 'MBCD' TO WS-TARGET                                     
               WHEN '10'                                                        
                   MOVE 'MBCC' TO WS-TARGET                                     
               WHEN '11'                                                        
                   MOVE 'MBC8' TO WS-TARGET                                     
               WHEN '12'                                                        
                   MOVE 'MBCE' TO WS-TARGET                                     
               WHEN '13'                                                        
                   MOVE 'MBC9' TO WS-TARGET                                     
               WHEN '14'                                                        
                   MOVE 'MBCA' TO WS-TARGET                                     
               WHEN '15'                                                        
                   MOVE 'MBCF' TO WS-TARGET                                     
               WHEN OTHER                                                       
                   MOVE 'INVALID OPTION - USE 01 TO 15'                         
                     TO WS-MESSAGE                                              
           END-EVALUATE.                                                        
       SEND-MENU.                                                               
           MOVE WS-OPTION TO OPTO                                               
           MOVE WS-MESSAGE TO MSGO                                              
           EXEC CICS SEND                                                       
               MAP('MBMENU')                                                    
               MAPSET('MBMENUS')                                                
               FROM(MBMENUO)                                                    
               ERASE                                                            
               FREEKB                                                           
               RESP(WS-RESP)                                                    
           END-EXEC                                                             
           EXEC CICS RETURN                                                     
               TRANSID('MB00')                                                  
               COMMAREA(WS-SESSION)                                             
               LENGTH(WS-SESSION-LEN)                                           
           END-EXEC.                                                            
