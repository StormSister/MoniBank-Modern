       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. POSTTRUI.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           COPY DFHAID.                                                         
           COPY TRFMAPS.                                                        
       01 WS-TRANSFER-CA.                                                       
           COPY MBTRFCA.                                                        
       01 WS-STATE.                                                             
          05 ST-MAGIC          PIC X(4).                                        
          05 ST-REQUEST-ID     PIC X(8).                                        
          05 ST-FROM-ACCOUNT   PIC X(13).                                       
          05 ST-TO-ACCOUNT     PIC X(13).                                       
          05 ST-AMOUNT-TEXT    PIC X(20).                                       
          05 ST-DETAIL         PIC X(34).                                       
       01 WS-STATE-LEN         PIC S9(4) COMP VALUE 92.                         
       01 WS-RECV-RESP         PIC S9(8) COMP.                                  
       01 WS-SEND-RESP         PIC S9(8) COMP.                                  
       01 WS-LINK-RESP         PIC S9(8) COMP.                                  
       01 WS-MESSAGE           PIC X(78).                                       
       01 WS-INFO1             PIC X(78).                                       
       01 WS-INFO2             PIC X(78).                                       
       01 WS-INFO3             PIC X(78).                                       
       01 WS-AMOUNT            PIC S9(13)V99 COMP-3.                            
       01 WS-FROM-EDIT         PIC Z(12)9.99.                                   
       01 WS-TO-EDIT           PIC Z(12)9.99.                                   
       LINKAGE SECTION.                                                         
       01 DFHCOMMAREA          PIC X(92).                                       
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           MOVE SPACES TO WS-MESSAGE                                            
                          WS-INFO1 WS-INFO2 WS-INFO3                            
           IF EIBCALEN = WS-STATE-LEN                                           
               MOVE DFHCOMMAREA TO WS-STATE                                     
               IF ST-MAGIC NOT = 'TRF1'                                         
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
                       MOVE 'ENTER=TRANSFER  PF3=EXIT'                          
                         TO WS-MESSAGE                                          
               END-EVALUATE                                                     
           ELSE                                                                 
               PERFORM RESET-FORM                                               
           END-IF                                                               
           PERFORM DISPLAY-FORM                                                 
           EXEC CICS RETURN                                                     
                TRANSID('MBCE')                                                 
                COMMAREA(WS-STATE)                                              
                LENGTH(WS-STATE-LEN)                                            
           END-EXEC.                                                            
       RESET-FORM.                                                              
           INITIALIZE WS-STATE                                                  
           MOVE 'TRF1' TO ST-MAGIC                                              
           MOVE SPACES TO ST-REQUEST-ID                                         
                          ST-FROM-ACCOUNT ST-TO-ACCOUNT                         
                          ST-AMOUNT-TEXT ST-DETAIL.                             
       READ-FORM.                                                               
           MOVE LOW-VALUES TO TRFMAPI                                           
           EXEC CICS RECEIVE                                                    
                MAP('TRFMAP')                                                   
                MAPSET('TRFMAPS')                                               
                INTO(TRFMAPI)                                                   
                RESP(WS-RECV-RESP)                                              
           END-EXEC                                                             
           IF WS-RECV-RESP NOT = DFHRESP(NORMAL)                                
               MOVE 'ENTER TRANSFER DATA'                                       
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE REQI TO ST-REQUEST-ID                                           
           MOVE FROMAI TO ST-FROM-ACCOUNT                                       
           MOVE TOAI TO ST-TO-ACCOUNT                                           
           MOVE AMTI TO ST-AMOUNT-TEXT                                          
           MOVE DETI TO ST-DETAIL                                               
           INSPECT ST-REQUEST-ID                                                
               REPLACING ALL X'00' BY SPACE                                     
           INSPECT ST-FROM-ACCOUNT                                              
               REPLACING ALL X'00' BY SPACE                                     
           INSPECT ST-TO-ACCOUNT                                                
               REPLACING ALL X'00' BY SPACE                                     
           INSPECT ST-AMOUNT-TEXT                                               
               REPLACING ALL X'00' BY SPACE                                     
           INSPECT ST-DETAIL                                                    
               REPLACING ALL X'00' BY SPACE                                     
           EVALUATE TRUE                                                        
               WHEN ST-REQUEST-ID = SPACES                                      
                   MOVE 'REQUEST ID REQUIRED' TO WS-MESSAGE                     
               WHEN ST-FROM-ACCOUNT = SPACES                                    
                   MOVE 'SOURCE ACCOUNT REQUIRED'                               
                     TO WS-MESSAGE                                              
               WHEN ST-TO-ACCOUNT = SPACES                                      
                   MOVE 'TARGET ACCOUNT REQUIRED'                               
                     TO WS-MESSAGE                                              
               WHEN ST-FROM-ACCOUNT = ST-TO-ACCOUNT                             
                   MOVE 'SOURCE AND TARGET MUST DIFFER'                         
                     TO WS-MESSAGE                                              
               WHEN ST-AMOUNT-TEXT = SPACES                                     
                   MOVE 'AMOUNT REQUIRED' TO WS-MESSAGE                         
               WHEN OTHER                                                       
                   PERFORM VALIDATE-AMOUNT                                      
           END-EVALUATE.                                                        
       VALIDATE-AMOUNT.                                                         
           IF FUNCTION TEST-NUMVAL(ST-AMOUNT-TEXT)                              
               NOT = ZERO                                                       
               MOVE 'INVALID AMOUNT (EX: 5.00)'                                 
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF FUNCTION NUMVAL(ST-AMOUNT-TEXT) <= ZERO                           
               OR FUNCTION NUMVAL(ST-AMOUNT-TEXT)                               
                    > 9999999999999.99                                          
               MOVE 'AMOUNT OUT OF RANGE'                                       
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           COMPUTE WS-AMOUNT =                                                  
               FUNCTION NUMVAL(ST-AMOUNT-TEXT)                                  
           PERFORM EXECUTE-TRANSFER.                                            
       EXECUTE-TRANSFER.                                                        
           INITIALIZE WS-TRANSFER-CA                                            
           MOVE ST-REQUEST-ID TO TF-REQUEST-ID                                  
           MOVE ST-FROM-ACCOUNT TO TF-FROM-ACCOUNT                              
           MOVE ST-TO-ACCOUNT TO TF-TO-ACCOUNT                                  
           MOVE WS-AMOUNT TO TF-AMOUNT                                          
           MOVE ST-DETAIL TO TF-DETAIL                                          
           EXEC CICS LINK                                                       
                PROGRAM('POSTTRFC')                                             
                COMMAREA(WS-TRANSFER-CA)                                        
                LENGTH(203)                                                     
                RESP(WS-LINK-RESP)                                              
           END-EXEC                                                             
           IF WS-LINK-RESP NOT = DFHRESP(NORMAL)                                
               MOVE 'CICS LINK TO POSTTRFC FAILED'                              
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF TF-RESULT-CODE NOT = '0000'                                       
               MOVE TF-ERROR-TEXT TO WS-MESSAGE                                 
               IF WS-MESSAGE = SPACES                                           
                   MOVE 'TRANSFER FAILED' TO WS-MESSAGE                         
               END-IF                                                           
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE 'TRANSFER COMPLETED' TO WS-MESSAGE                              
           MOVE 'DEBIT TXN:' TO WS-INFO1(1:10)                                  
           MOVE TF-DEBIT-TXN-ID TO WS-INFO1(12:13)                              
           MOVE 'CREDIT TXN:' TO WS-INFO1(29:11)                                
           MOVE TF-CREDIT-TXN-ID TO WS-INFO1(41:13)                             
           MOVE 'FROM BALANCE:' TO WS-INFO2(1:13)                               
           MOVE TF-FROM-BALANCE TO WS-FROM-EDIT                                 
           MOVE WS-FROM-EDIT TO WS-INFO2(16:16)                                 
           MOVE 'TO BALANCE:' TO WS-INFO2(35:11)                                
           MOVE TF-TO-BALANCE TO WS-TO-EDIT                                     
           MOVE WS-TO-EDIT TO WS-INFO2(48:16)                                   
           MOVE TF-CURRENCY TO WS-INFO2(66:3)                                   
           MOVE 'REQUEST:' TO WS-INFO3(1:8)                                     
           MOVE TF-REQUEST-ID TO WS-INFO3(10:8)                                 
           MOVE 'CREATED:' TO WS-INFO3(22:8)                                    
           MOVE TF-CREATED-AT TO WS-INFO3(32:26).                               
       DISPLAY-FORM.                                                            
           MOVE LOW-VALUES TO TRFMAPO                                           
           MOVE 'MONIBANK - ACCOUNT TRANSFER' TO TITLO                          
           MOVE 'EX: TRF00003 A000000000003 A000000000005'                      
             TO HELPO                                                           
           MOVE 'REQUEST ID:' TO LAB1O                                          
           MOVE 'FROM ACCOUNT:' TO LAB2O                                        
           MOVE 'TO ACCOUNT:' TO LAB3O                                          
           MOVE 'AMOUNT:' TO LAB4O                                              
           MOVE 'DETAIL:' TO LAB5O                                              
           MOVE 'TRANSFER RESULT' TO HEDRO                                      
           MOVE ST-REQUEST-ID TO REQO                                           
           MOVE ST-FROM-ACCOUNT TO FROMAO                                       
           MOVE ST-TO-ACCOUNT TO TOAO                                           
           MOVE ST-AMOUNT-TEXT TO AMTO                                          
           MOVE ST-DETAIL TO DETO                                               
           MOVE WS-INFO1 TO INFO1O                                              
           MOVE WS-INFO2 TO INFO2O                                              
           MOVE WS-INFO3 TO INFO3O                                              
           MOVE WS-MESSAGE TO MSGO                                              
           MOVE 'ENTER=TRANSFER    PF3=EXIT' TO FOOTO                           
           EXEC CICS SEND                                                       
                MAP('TRFMAP')                                                   
                MAPSET('TRFMAPS')                                               
                FROM(TRFMAPO)                                                   
                ERASE                                                           
                RESP(WS-SEND-RESP)                                              
           END-EXEC                                                             
           IF WS-SEND-RESP NOT = DFHRESP(NORMAL)                                
               EXEC CICS RETURN END-EXEC                                        
           END-IF.                                                              
