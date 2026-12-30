       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. SETCUSUI.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
       01 WS-RESP             PIC S9(8) COMP.                                   
       01 WS-RESP2            PIC S9(8) COMP.                                   
       01 WS-CA-LENGTH        PIC S9(4) COMP VALUE 240.                         
       01 WS-INPUT-ID         PIC X(13).                                        
       01 WS-NEW-STATUS       PIC X.                                            
       01 WS-STATE.                                                             
          05 WS-PHASE         PIC X.                                            
          05 WS-SAVED-ID      PIC X(13).                                        
       01 WS-CORE-CA.                                                           
          COPY MBCUSTCA.                                                        
          COPY SETMAPS.                                                         
          COPY DFHAID.                                                          
       LINKAGE SECTION.                                                         
       01 DFHCOMMAREA         PIC X(14).                                        
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           MOVE ZERO TO WS-RESP WS-RESP2                                        
           IF EIBCALEN = 0                                                      
              MOVE '1' TO WS-PHASE                                              
              MOVE SPACES TO WS-SAVED-ID                                        
              MOVE LOW-VALUES TO SETCUSMO                                       
              MOVE 'ENTER CUSTOMER ID' TO MSGO                                  
              PERFORM SHOW-SCREEN                                               
              PERFORM WAIT-FOR-INPUT                                            
           END-IF                                                               
           IF EIBCALEN NOT = LENGTH OF WS-STATE                                 
              EXEC CICS RETURN END-EXEC                                         
           END-IF                                                               
           MOVE DFHCOMMAREA TO WS-STATE                                         
           MOVE LOW-VALUES TO SETCUSMI                                          
           EXEC CICS RECEIVE MAP('SETCUSM')                                     
                MAPSET('SETMAPS') INTO(SETCUSMI)                                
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
              IF CUSTIDL > 0                                                    
                 MOVE CUSTIDI TO WS-INPUT-ID                                    
              END-IF                                                            
              IF NEWSTATL > 0                                                   
                 MOVE NEWSTATI TO WS-NEW-STATUS                                 
              END-IF                                                            
           END-IF                                                               
           MOVE LOW-VALUES TO SETCUSMO                                          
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
              MOVE 'CUSTOMER ID REQUIRED' TO MSGO                               
              MOVE '1' TO WS-PHASE                                              
              MOVE SPACES TO WS-SAVED-ID                                        
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           MOVE '1' TO WS-PHASE                                                 
           MOVE SPACES TO WS-SAVED-ID                                           
           MOVE SPACES TO WS-CORE-CA                                            
           MOVE WS-INPUT-ID TO CA-REQUEST-ID                                    
           PERFORM LINK-GET                                                     
           IF WS-RESP NOT = DFHRESP(NORMAL)                                     
              MOVE 'CICS LINK ERROR' TO MSGO                                    
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           EVALUATE CA-RESULT-CODE                                              
              WHEN '0000'                                                       
                 MOVE '2' TO WS-PHASE                                           
                 MOVE CA-CUSTOMER-ID TO WS-SAVED-ID                             
                 PERFORM DISPLAY-CUSTOMER                                       
                 MOVE 'ENTER NEW STATUS, PF5 TO UPDATE'                         
                   TO MSGO                                                      
              WHEN '0100'                                                       
                 MOVE 'CUSTOMER NOT FOUND' TO MSGO                              
              WHEN OTHER                                                        
                 MOVE CA-ERROR-TEXT TO MSGO                                     
           END-EVALUATE.                                                        
       HANDLE-UPDATE.                                                           
           IF WS-PHASE NOT = '2'                                                
              MOVE 'SEARCH CUSTOMER FIRST' TO MSGO                              
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           IF WS-INPUT-ID NOT = SPACES                                          
              AND WS-INPUT-ID NOT = WS-SAVED-ID                                 
              MOVE 'CUSTOMER ID CHANGED - SEARCH FIRST'                         
                TO MSGO                                                         
              MOVE '1' TO WS-PHASE                                              
              MOVE SPACES TO WS-SAVED-ID                                        
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           IF WS-NEW-STATUS NOT = 'A'                                           
              AND WS-NEW-STATUS NOT = 'I'                                       
              MOVE 'NEW STATUS MUST BE A OR I' TO MSGO                          
              PERFORM RELOAD-CUSTOMER                                           
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           MOVE SPACES TO WS-CORE-CA                                            
           MOVE WS-SAVED-ID TO CA-REQUEST-ID                                    
           MOVE WS-NEW-STATUS TO CA-CUSTOMER-STATUS                             
           MOVE ZERO TO WS-RESP WS-RESP2                                        
           EXEC CICS LINK PROGRAM('SETCUSTC')                                   
                COMMAREA(WS-CORE-CA)                                            
                LENGTH(WS-CA-LENGTH)                                            
                RESP(WS-RESP) RESP2(WS-RESP2)                                   
           END-EXEC                                                             
           IF WS-RESP NOT = DFHRESP(NORMAL)                                     
              MOVE 'CICS LINK ERROR' TO MSGO                                    
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           EVALUATE CA-RESULT-CODE                                              
              WHEN '0000'                                                       
                 PERFORM DISPLAY-CUSTOMER                                       
                 MOVE 'CUSTOMER STATUS UPDATED' TO MSGO                         
              WHEN OTHER                                                        
                 MOVE CA-ERROR-TEXT TO MSGO                                     
                 PERFORM RELOAD-CUSTOMER                                        
           END-EVALUATE.                                                        
       RELOAD-CUSTOMER.                                                         
           MOVE SPACES TO WS-CORE-CA                                            
           MOVE WS-SAVED-ID TO CA-REQUEST-ID                                    
           PERFORM LINK-GET                                                     
           IF WS-RESP = DFHRESP(NORMAL)                                         
              IF CA-RESULT-CODE = '0000'                                        
                 PERFORM DISPLAY-CUSTOMER                                       
              ELSE                                                              
                 MOVE '1' TO WS-PHASE                                           
                 MOVE SPACES TO WS-SAVED-ID                                     
              END-IF.                                                           
       LINK-GET.                                                                
           MOVE ZERO TO WS-RESP WS-RESP2                                        
           EXEC CICS LINK PROGRAM('GETCUSTC')                                   
                COMMAREA(WS-CORE-CA)                                            
                LENGTH(WS-CA-LENGTH)                                            
                RESP(WS-RESP) RESP2(WS-RESP2)                                   
           END-EXEC.                                                            
       DISPLAY-CUSTOMER.                                                        
           MOVE CA-CUSTOMER-ID TO CUSTIDO                                       
           MOVE CA-CUSTOMER-STATUS TO STATO                                     
           MOVE CA-COUNTRY TO CNTRYO                                            
           MOVE CA-FIRST-NAME TO FNAMEO                                         
           MOVE CA-LAST-NAME TO LNAMEO                                          
           MOVE CA-DATE-BIRTH TO DOBO.                                          
       SHOW-SCREEN.                                                             
           MOVE ZERO TO WS-RESP WS-RESP2                                        
           EXEC CICS SEND MAP('SETCUSM')                                        
                MAPSET('SETMAPS') FROM(SETCUSMO)                                
                ERASE FREEKB RESP(WS-RESP)                                      
                RESP2(WS-RESP2)                                                 
           END-EXEC.                                                            
       WAIT-FOR-INPUT.                                                          
           EXEC CICS RETURN TRANSID('MBC2')                                     
                COMMAREA(WS-STATE)                                              
                LENGTH(LENGTH OF WS-STATE)                                      
           END-EXEC.                                                            
