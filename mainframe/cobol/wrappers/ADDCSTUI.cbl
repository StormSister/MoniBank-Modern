       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. ADDCSTUI.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
       COPY DFHAID.                                                             
       COPY ADDMAPS.                                                            
       01 WS-RESP          PIC S9(8) COMP.                                      
       01 WS-STATE         PIC X VALUE 'Y'.                                     
       01 WS-MESSAGE       PIC X(60).                                           
       01 WS-CA.                                                                
          05 CA-REQUEST-ID       PIC X(13).                                     
          05 CA-RESULT-CODE      PIC X(4).                                      
          05 CA-CUSTOMER-STATUS  PIC X.                                         
          05 CA-CUSTOMER-ID      PIC X(13).                                     
          05 CA-COUNTRY          PIC X(2).                                      
          05 CA-NATIONAL-ID      PIC X(11).                                     
          05 CA-FIRST-NAME      PIC X(30).                                      
          05 CA-LAST-NAME       PIC X(40).                                      
          05 CA-DATE-BIRTH      PIC X(10).                                      
          05 CA-CREATED-AT      PIC X(26).                                      
          05 CA-SQLCODE-TEXT    PIC X(10).                                      
          05 CA-ERROR-TEXT      PIC X(80).                                      
       PROCEDURE DIVISION.                                                      
       MAIN-PARA.                                                               
           IF EIBCALEN = ZERO                                                   
               PERFORM SHOW-EMPTY                                               
           ELSE                                                                 
               EVALUATE EIBAID                                                  
                   WHEN DFHPF3                                                  
                       EXEC CICS RETURN                                         
                           TRANSID('MB00')                                      
                           IMMEDIATE                                            
                       END-EXEC                                                 
                   WHEN DFHPF5                                                  
                       PERFORM SHOW-EMPTY                                       
                   WHEN DFHENTER                                                
                       PERFORM PROCESS-ENTER                                    
                   WHEN OTHER                                                   
                       PERFORM SHOW-EMPTY                                       
               END-EVALUATE                                                     
           END-IF                                                               
           EXEC CICS RETURN                                                     
               TRANSID('MBC3')                                                  
               COMMAREA(WS-STATE)                                               
               LENGTH(1)                                                        
           END-EXEC.                                                            
       SHOW-EMPTY.                                                              
           MOVE LOW-VALUES TO ADDCUSMO                                          
           MOVE 'ENTER CUSTOMER DETAILS'                                        
             TO MSGO                                                            
           PERFORM SEND-SCREEN.                                                 
       PROCESS-ENTER.                                                           
           MOVE SPACES TO WS-CA                                                 
           MOVE LOW-VALUES TO ADDCUSMI                                          
           EXEC CICS RECEIVE                                                    
               MAP('ADDCUSM')                                                   
               MAPSET('ADDMAPS')                                                
               INTO(ADDCUSMI)                                                   
               RESP(WS-RESP)                                                    
           END-EXEC                                                             
           EVALUATE WS-RESP                                                     
               WHEN DFHRESP(NORMAL)                                             
                   PERFORM READ-FIELDS                                          
                   PERFORM CREATE-CUSTOMER                                      
               WHEN DFHRESP(MAPFAIL)                                            
                   MOVE 'ENTER CUSTOMER DATA'                                   
                     TO WS-MESSAGE                                              
               WHEN OTHER                                                       
                   MOVE 'ERROR RECEIVING SCREEN'                                
                     TO WS-MESSAGE                                              
           END-EVALUATE                                                         
           PERFORM SHOW-RESULT.                                                 
       READ-FIELDS.                                                             
           MOVE CNTRYI TO CA-COUNTRY                                            
           MOVE NATIDI TO CA-NATIONAL-ID                                        
           MOVE FNAMEI TO CA-FIRST-NAME                                         
           MOVE LNAMEI TO CA-LAST-NAME                                          
           MOVE DOBI TO CA-DATE-BIRTH.                                          
       CREATE-CUSTOMER.                                                         
           MOVE SPACES TO WS-MESSAGE                                            
           IF CA-COUNTRY = SPACES                                               
             OR CA-NATIONAL-ID = SPACES                                         
             OR CA-FIRST-NAME = SPACES                                          
             OR CA-LAST-NAME = SPACES                                           
             OR CA-DATE-BIRTH = SPACES                                          
               MOVE 'ALL INPUT FIELDS ARE REQUIRED'                             
                 TO WS-MESSAGE                                                  
               EXIT PARAGRAPH                                                   
           END-IF                                                               
           EXEC CICS LINK                                                       
               PROGRAM('ADDCUSTC')                                              
               COMMAREA(WS-CA)                                                  
               LENGTH(LENGTH OF WS-CA)                                          
               RESP(WS-RESP)                                                    
           END-EXEC                                                             
           IF WS-RESP NOT = DFHRESP(NORMAL)                                     
               MOVE 'CICS LINK TO ADDCUSTC FAILED'                              
                 TO WS-MESSAGE                                                  
           ELSE                                                                 
               IF CA-RESULT-CODE = '0000'                                       
                   MOVE 'CUSTOMER CREATED SUCCESSFULLY'                         
                     TO WS-MESSAGE                                              
               ELSE                                                             
                   MOVE SPACES TO WS-MESSAGE                                    
                   STRING                                                       
                       'SQLCODE='                                               
                           DELIMITED BY SIZE                                    
                       FUNCTION TRIM(CA-SQLCODE-TEXT)                           
                           DELIMITED BY SIZE                                    
                       ' '                                                      
                           DELIMITED BY SIZE                                    
                       FUNCTION TRIM(CA-ERROR-TEXT)                             
                           DELIMITED BY SIZE                                    
                       INTO WS-MESSAGE                                          
                   END-STRING                                                   
               END-IF                                                           
           END-IF.                                                              
       SHOW-RESULT.                                                             
           MOVE LOW-VALUES TO ADDCUSMO                                          
           MOVE CA-COUNTRY TO CNTRYO                                            
           MOVE CA-NATIONAL-ID TO NATIDO                                        
           MOVE CA-FIRST-NAME TO FNAMEO                                         
           MOVE CA-LAST-NAME TO LNAMEO                                          
           MOVE CA-DATE-BIRTH TO DOBO                                           
           IF CA-RESULT-CODE = '0000'                                           
               MOVE CA-CUSTOMER-ID TO CUSTIDO                                   
               MOVE CA-CUSTOMER-STATUS TO STATO                                 
               MOVE CA-CREATED-AT TO CREATEDO                                   
           END-IF                                                               
           MOVE WS-MESSAGE TO MSGO                                              
           PERFORM SEND-SCREEN.                                                 
       SEND-SCREEN.                                                             
           EXEC CICS SEND                                                       
               MAP('ADDCUSM')                                                   
               MAPSET('ADDMAPS')                                                
               FROM(ADDCUSMO)                                                   
               ERASE                                                            
               RESP(WS-RESP)                                                    
           END-EXEC.                                                            
