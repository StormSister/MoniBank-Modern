       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. SETACUI.                                                     
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
       01 WS-RESP             PIC S9(8) COMP.                                   
       01 WS-RESP2            PIC S9(8) COMP.                                   
       01 WS-CA-LENGTH        PIC S9(4) COMP VALUE 249.                         
       01 WS-INPUT-ID         PIC X(13).                                        
       01 WS-NEW-STATUS       PIC X.                                            
       01 WS-AMOUNT           PIC Z(12)9.99-.                                   
       01 WS-STATE.                                                             
          05 WS-PHASE         PIC X.                                            
          05 WS-SAVED-ID      PIC X(13).                                        
       01 WS-CORE-CA.                                                           
          COPY MBACCTCA.                                                        
          COPY SETAMAP.                                                         
          COPY DFHAID.                                                          
       LINKAGE SECTION.                                                         
       01 DFHCOMMAREA         PIC X(14).                                        
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           MOVE ZERO TO WS-RESP WS-RESP2                                        
           IF EIBCALEN = 0                                                      
              MOVE '1' TO WS-PHASE                                              
              MOVE SPACES TO WS-SAVED-ID                                        
              MOVE LOW-VALUES TO SETACMO                                        
              MOVE 'ENTER ACCOUNT ID' TO MSGO                                   
              PERFORM SHOW-SCREEN                                               
              PERFORM WAIT-FOR-INPUT                                            
           END-IF                                                               
           IF EIBCALEN NOT = LENGTH OF WS-STATE                                 
              EXEC CICS RETURN END-EXEC                                         
           END-IF                                                               
           MOVE DFHCOMMAREA TO WS-STATE                                         
           MOVE LOW-VALUES TO SETACMI                                           
           EXEC CICS RECEIVE MAP('SETACM')                                      
                MAPSET('SETAMAP') INTO(SETACMI)                                 
                RESP(WS-RESP) RESP2(WS-RESP2)                                   
           END-EXEC                                                             
           IF EIBAID = DFHPF3                                                   
              EXEC CICS SEND CONTROL ERASE FREEKB END-EXEC                      
              EXEC CICS RETURN                                                  
                  TRANSID('MB00')                                               
                  IMMEDIATE                                                     
              END-EXEC                                                          
           END-IF                                                               
           MOVE SPACES TO WS-INPUT-ID WS-NEW-STATUS                             
           IF WS-RESP = DFHRESP(NORMAL)                                         
              IF ACCTIDL > 0                                                    
                 MOVE ACCTIDI TO WS-INPUT-ID                                    
              END-IF                                                            
              IF NEWSTATL > 0                                                   
                 MOVE NEWSTATI TO WS-NEW-STATUS                                 
              END-IF                                                            
           END-IF                                                               
           MOVE LOW-VALUES TO SETACMO                                           
           EVALUATE TRUE                                                        
              WHEN WS-RESP NOT = DFHRESP(NORMAL)                                
               AND WS-RESP NOT = DFHRESP(MAPFAIL)                               
                 MOVE 'BMS RECEIVE ERROR' TO MSGO                               
              WHEN EIBAID = DFHPF5                                              
                 PERFORM HANDLE-UPDATE                                          
              WHEN EIBAID = DFHENTER                                            
                 PERFORM HANDLE-LOOKUP                                          
              WHEN OTHER                                                        
                 MOVE 'ENTER=SEARCH PF5=UPDATE PF3=EXIT'                        
                   TO MSGO                                                      
           END-EVALUATE                                                         
           PERFORM SHOW-SCREEN                                                  
           PERFORM WAIT-FOR-INPUT.                                              
       HANDLE-LOOKUP.                                                           
           IF WS-INPUT-ID = SPACES                                              
              IF WS-PHASE = '2'                                                 
                 MOVE WS-SAVED-ID TO WS-INPUT-ID                                
              END-IF                                                            
           END-IF                                                               
           IF WS-INPUT-ID = SPACES                                              
              MOVE 'ACCOUNT ID REQUIRED' TO MSGO                                
              MOVE '1' TO WS-PHASE                                              
              MOVE SPACES TO WS-SAVED-ID                                        
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           MOVE '1' TO WS-PHASE                                                 
           MOVE SPACES TO WS-SAVED-ID                                           
           MOVE SPACES TO WS-CORE-CA                                            
           MOVE WS-INPUT-ID TO AA-REQUEST-ID                                    
           PERFORM LINK-GET                                                     
           IF WS-RESP NOT = DFHRESP(NORMAL)                                     
              MOVE 'CICS LINK ERROR' TO MSGO                                    
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           EVALUATE AA-RESULT-CODE                                              
              WHEN '0000'                                                       
                 MOVE '2' TO WS-PHASE                                           
                 MOVE AA-ACCOUNT-ID TO WS-SAVED-ID                              
                 PERFORM DISPLAY-ACCOUNT                                        
                 MOVE 'ENTER NEW STATUS, PF5 TO UPDATE'                         
                   TO MSGO                                                      
              WHEN '0100'                                                       
                 MOVE 'ACCOUNT NOT FOUND' TO MSGO                               
              WHEN OTHER                                                        
                 MOVE AA-SQLCODE-TEXT TO MSGO                                   
           END-EVALUATE.                                                        
       HANDLE-UPDATE.                                                           
           IF WS-PHASE NOT = '2'                                                
              MOVE 'SEARCH ACCOUNT FIRST' TO MSGO                               
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           IF WS-INPUT-ID NOT = SPACES                                          
              AND WS-INPUT-ID NOT = WS-SAVED-ID                                 
              MOVE 'ACCOUNT ID CHANGED - SEARCH FIRST'                          
                TO MSGO                                                         
              MOVE '1' TO WS-PHASE                                              
              MOVE SPACES TO WS-SAVED-ID                                        
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           IF WS-NEW-STATUS NOT = 'A'                                           
              AND WS-NEW-STATUS NOT = 'I'                                       
              MOVE 'NEW STATUS MUST BE A OR I' TO MSGO                          
              PERFORM RELOAD-ACCOUNT                                            
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           MOVE SPACES TO WS-CORE-CA                                            
           MOVE WS-SAVED-ID TO AA-REQUEST-ID                                    
           MOVE WS-NEW-STATUS TO AA-ACCOUNT-STATUS                              
           MOVE ZERO TO WS-RESP WS-RESP2                                        
           EXEC CICS LINK PROGRAM('SETACCTC')                                   
                COMMAREA(WS-CORE-CA)                                            
                LENGTH(WS-CA-LENGTH)                                            
                RESP(WS-RESP) RESP2(WS-RESP2)                                   
           END-EXEC                                                             
           IF WS-RESP NOT = DFHRESP(NORMAL)                                     
              MOVE 'CICS LINK ERROR' TO MSGO                                    
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           EXEC CICS LINK PROGRAM('SETACCTC')                                   
                COMMAREA(WS-CORE-CA)                                            
                LENGTH(WS-CA-LENGTH)                                            
                RESP(WS-RESP) RESP2(WS-RESP2)                                   
           END-EXEC                                                             
           IF WS-RESP NOT = DFHRESP(NORMAL)                                     
              MOVE 'CICS LINK ERROR' TO MSGO                                    
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           EVALUATE AA-RESULT-CODE                                              
              WHEN '0000'                                                       
                 PERFORM DISPLAY-ACCOUNT                                        
                 MOVE 'ACCOUNT STATUS UPDATED' TO MSGO                          
              WHEN OTHER                                                        
                 MOVE AA-ERROR-TEXT TO MSGO                                     
                 PERFORM RELOAD-ACCOUNT                                         
           END-EVALUATE.                                                        
       RELOAD-ACCOUNT.                                                          
           MOVE SPACES TO WS-CORE-CA                                            
           MOVE WS-SAVED-ID TO AA-REQUEST-ID                                    
           PERFORM LINK-GET                                                     
           IF WS-RESP = DFHRESP(NORMAL)                                         
              IF AA-RESULT-CODE = '0000'                                        
                 PERFORM DISPLAY-ACCOUNT                                        
              ELSE                                                              
                 MOVE '1' TO WS-PHASE                                           
                 MOVE SPACES TO WS-SAVED-ID                                     
              END-IF                                                            
           END-IF.                                                              
       LINK-GET.                                                                
           MOVE ZERO TO WS-RESP WS-RESP2                                        
           EXEC CICS LINK PROGRAM('GETACCTC')                                   
                COMMAREA(WS-CORE-CA)                                            
                LENGTH(WS-CA-LENGTH)                                            
                RESP(WS-RESP) RESP2(WS-RESP2)                                   
           END-EXEC.                                                            
       DISPLAY-ACCOUNT.                                                         
           MOVE AA-ACCOUNT-ID TO ACCTIDO                                        
           MOVE AA-ACCOUNT-STATUS TO STATO                                      
           MOVE AA-CUSTOMER-ID TO CUSTIDO                                       
           MOVE AA-IBAN TO IBANO                                                
           MOVE AA-ACCOUNT-TYPE TO ATYPEO                                       
           MOVE AA-CURRENCY TO CURRO                                            
           MOVE AA-BALANCE TO WS-AMOUNT                                         
           MOVE WS-AMOUNT TO BALO                                               
           MOVE AA-OVERDRAFT TO WS-AMOUNT                                       
           MOVE WS-AMOUNT TO OVERO                                              
           MOVE AA-BLOCKED TO WS-AMOUNT                                         
           MOVE WS-AMOUNT TO BLOCKO                                             
           MOVE AA-CREATED-AT TO CREATEDO                                       
           MOVE AA-UPDATED-AT TO UPDATEDO.                                      
       SHOW-SCREEN.                                                             
           MOVE ZERO TO WS-RESP WS-RESP2                                        
           EXEC CICS SEND MAP('SETACM')                                         
                MAPSET('SETAMAP') FROM(SETACMO)                                 
                ERASE FREEKB RESP(WS-RESP)                                      
                RESP2(WS-RESP2)                                                 
           END-EXEC.                                                            
       WAIT-FOR-INPUT.                                                          
           EXEC CICS RETURN TRANSID('MBC7')                                     
                COMMAREA(WS-STATE)                                              
                LENGTH(LENGTH OF WS-STATE)                                      
           END-EXEC.                                                            
