       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. ADDCARUI.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           COPY DFHAID.                                                         
           COPY CRDMAPS.                                                        
       01 WS-CARD-CA.                                                           
           COPY MBCRDCA.                                                        
       01 WS-STATE.                                                             
          05 ST-MAGIC          PIC X(4).                                        
          05 ST-ACCOUNT        PIC X(13).                                       
          05 ST-TYPE           PIC X.                                           
          05 ST-NETWORK        PIC X(2).                                        
          05 ST-EXPIRY         PIC X(6).                                        
          05 ST-LIMIT-TEXT     PIC X(16).                                       
       01 WS-STATE-LEN         PIC S9(4) COMP VALUE 42.                         
       01 WS-RECV-RESP         PIC S9(8) COMP.                                  
       01 WS-SEND-RESP         PIC S9(8) COMP.                                  
       01 WS-LINK-RESP         PIC S9(8) COMP.                                  
       01 WS-MESSAGE           PIC X(78).                                       
       01 WS-INFO              PIC X(78).                                       
       01 WS-STATUS            PIC X(78).                                       
       01 WS-LIMIT-NUM         PIC S9(15)V99 COMP-3.                            
       01 WS-LIMIT-EDIT        PIC Z(12)9.99.                                   
       LINKAGE SECTION.                                                         
       01 DFHCOMMAREA          PIC X(42).                                       
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           MOVE SPACES TO WS-MESSAGE WS-INFO WS-STATUS                          
           INITIALIZE WS-STATE                                                  
           IF EIBCALEN = WS-STATE-LEN                                           
               MOVE DFHCOMMAREA TO WS-STATE                                     
               IF ST-MAGIC NOT = 'CRD1'                                         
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
                       MOVE 'ENTER=ISSUE CARD  PF3=EXIT'                        
                         TO WS-MESSAGE                                          
               END-EVALUATE                                                     
           ELSE                                                                 
               PERFORM RESET-FORM                                               
           END-IF                                                               
           PERFORM DISPLAY-FORM                                                 
           EXEC CICS RETURN                                                     
                TRANSID('MBCB')                                                 
                COMMAREA(WS-STATE)                                              
                LENGTH(WS-STATE-LEN)                                            
           END-EXEC.                                                            
       RESET-FORM.                                                              
           INITIALIZE WS-STATE                                                  
           MOVE 'CRD1' TO ST-MAGIC                                              
           MOVE SPACES TO ST-ACCOUNT ST-TYPE                                    
                          ST-NETWORK ST-EXPIRY                                  
                          ST-LIMIT-TEXT.                                        
       READ-FORM.                                                               
           MOVE LOW-VALUES TO ADDCARMI                                          
           EXEC CICS RECEIVE                                                    
                MAP('ADDCARM')                                                  
                MAPSET('CRDMAPS')                                               
                INTO(ADDCARMI)                                                  
                RESP(WS-RECV-RESP)                                              
           END-EXEC                                                             
           IF WS-RECV-RESP NOT = DFHRESP(NORMAL)                                
               MOVE 'ENTER ALL CARD DETAILS'                                    
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE ACCTI TO ST-ACCOUNT                                             
           MOVE CTYPI TO ST-TYPE                                                
           MOVE NETWI TO ST-NETWORK                                             
           MOVE EXPRI TO ST-EXPIRY                                              
           MOVE DLIMI TO ST-LIMIT-TEXT                                          
           INSPECT ST-ACCOUNT                                                   
               REPLACING ALL X'00' BY SPACE                                     
           INSPECT ST-TYPE                                                      
               REPLACING ALL X'00' BY SPACE                                     
           INSPECT ST-NETWORK                                                   
               REPLACING ALL X'00' BY SPACE                                     
           INSPECT ST-EXPIRY                                                    
               REPLACING ALL X'00' BY SPACE                                     
           INSPECT ST-LIMIT-TEXT                                                
               REPLACING ALL X'00' BY SPACE                                     
           IF ST-ACCOUNT = SPACES OR ST-TYPE = SPACES                           
               OR ST-NETWORK = SPACES OR ST-EXPIRY = SPACES                     
               OR ST-LIMIT-TEXT = SPACES                                        
               MOVE 'ACCOUNT TYPE NETWORK EXPIRY LIMIT REQUIRED'                
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF FUNCTION TEST-NUMVAL(ST-LIMIT-TEXT) NOT = ZERO                    
               MOVE 'INVALID LIMIT (EXAMPLE: 1000.00)'                          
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
           PERFORM ISSUE-CARD.                                                  
       ISSUE-CARD.                                                              
           INITIALIZE WS-CARD-CA                                                
           MOVE ST-ACCOUNT TO CA-ACCOUNT-ID                                     
           MOVE ST-TYPE TO CA-CARD-TYPE                                         
           MOVE ST-NETWORK TO CA-NETWORK                                        
           MOVE ST-EXPIRY TO CA-EXPIRY                                          
           MOVE WS-LIMIT-NUM TO CA-DAILY-LIMIT                                  
           EXEC CICS LINK                                                       
                PROGRAM('ADDCARDC')                                             
                COMMAREA(WS-CARD-CA)                                            
                LENGTH(199)                                                     
                RESP(WS-LINK-RESP)                                              
           END-EXEC                                                             
           IF WS-LINK-RESP NOT = DFHRESP(NORMAL)                                
               MOVE 'CICS LINK TO ADDCARDC FAILED'                              
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           IF CA-RESULT-CODE NOT = '0000'                                       
               MOVE CA-ERROR-TEXT TO WS-MESSAGE                                 
               IF WS-MESSAGE = SPACES                                           
                   MOVE 'CARD CREATION FAILED'                                  
                     TO WS-MESSAGE                                              
               END-IF                                                           
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           MOVE 'CARD ISSUED - INITIAL STATUS INACTIVE'                         
             TO WS-MESSAGE                                                      
           MOVE SPACES TO WS-INFO WS-STATUS                                     
           MOVE 'CARD ID:' TO WS-INFO(1:8)                                      
           MOVE CA-CARD-ID TO WS-INFO(10:13)                                    
           MOVE 'MASKED:' TO WS-INFO(26:7)                                      
           MOVE CA-MASKED-NUMBER TO WS-INFO(34:16)                              
           MOVE 'CUSTOMER:' TO WS-STATUS(1:9)                                   
           MOVE CA-CUSTOMER-ID TO WS-STATUS(11:13)                              
           MOVE 'STATUS:' TO WS-STATUS(28:7)                                    
           MOVE CA-CARD-STATUS TO WS-STATUS(36:1).                              
       DISPLAY-FORM.                                                            
           MOVE LOW-VALUES TO ADDCARMO                                          
           MOVE 'MONIBANK - ISSUE PAYMENT CARD' TO TITLO                        
           MOVE 'EX: A000000000003 D VI 202911 1000.00'                         
             TO HELPO                                                           
           MOVE 'ACCOUNT:' TO LAB1O                                             
           MOVE 'TYPE (D/C):' TO LAB2O                                          
           MOVE 'NETWORK:' TO LAB3O                                             
           MOVE 'EXPIRY:' TO LAB4O                                              
           MOVE 'DAILY LIMIT:' TO LAB5O                                         
           MOVE 'NEW CARD' TO HEDRO                                             
           MOVE ST-ACCOUNT TO ACCTO                                             
           MOVE ST-TYPE TO CTYPO                                                
           MOVE ST-NETWORK TO NETWO                                             
           MOVE ST-EXPIRY TO EXPRO                                              
           MOVE ST-LIMIT-TEXT TO DLIMO                                          
           MOVE WS-INFO TO INFOO                                                
           MOVE WS-STATUS TO STATO                                              
           MOVE WS-MESSAGE TO MSGO                                              
           MOVE 'ENTER=ISSUE CARD    PF3=EXIT'                                  
             TO FOOTO                                                           
           EXEC CICS SEND                                                       
                MAP('ADDCARM')                                                  
                MAPSET('CRDMAPS')                                               
                FROM(ADDCARMO)                                                  
                ERASE                                                           
                RESP(WS-SEND-RESP)                                              
           END-EXEC                                                             
           IF WS-SEND-RESP NOT = DFHRESP(NORMAL)                                
               EXEC CICS RETURN END-EXEC                                        
           END-IF.                                                              
