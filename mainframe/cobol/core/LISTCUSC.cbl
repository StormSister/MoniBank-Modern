       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. LISTCUSC.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           EXEC SQL                                                             
               INCLUDE SQLCA                                                    
           END-EXEC.                                                            
           COPY MBLISTCA.                                                       
       01  WS-START-ID          PIC X(13).                                      
       01  WS-FETCH-END         PIC X.                                          
       01  WS-CURSOR-OPEN       PIC X.                                          
       01  WS-SQLCODE-DISPLAY   PIC -ZZZZZZZZ9.                                 
       01  WS-CUSTOMER-RECORD.                                                  
           05 WS-CUSTOMER-ID    PIC X(13).                                      
           05 WS-COUNTRY        PIC X(2).                                       
           05 WS-FIRST-NAME.                                                    
              49 WS-FIRST-LEN  PIC S9(4) COMP.                                  
              49 WS-FIRST-TEXT PIC X(30).                                       
           05 WS-LAST-NAME.                                                     
              49 WS-LAST-LEN   PIC S9(4) COMP.                                  
              49 WS-LAST-TEXT  PIC X(40).                                       
           05 WS-STATUS        PIC X.                                           
       LINKAGE SECTION.                                                         
       01  DFHCOMMAREA         PIC X(983).                                      
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           IF EIBCALEN NOT = 983                                                
               EXEC CICS RETURN END-EXEC                                        
           END-IF                                                               
           MOVE DFHCOMMAREA TO MBLISTCA                                         
           MOVE ML-START-AFTER-ID TO WS-START-ID                                
           INITIALIZE ML-CUSTOMERS                                              
           MOVE '0000' TO ML-RESULT-CODE                                        
           MOVE ZERO TO ML-RETURNED-COUNT                                       
           MOVE 'N' TO ML-HAS-MORE                                              
           MOVE SPACES TO ML-NEXT-ID                                            
                          ML-ERROR-TEXT                                         
                          ML-SQLCODE-TEXT                                       
           MOVE 'N' TO WS-FETCH-END                                             
                       WS-CURSOR-OPEN                                           
           EXEC SQL                                                             
               DECLARE CUSTCUR CURSOR FOR                                       
                   SELECT CUSTOMER_ID,                                          
                          CUSTOMER_COUNTRY,                                     
                          CUSTOMER_FIRST_NAME,                                  
                          CUSTOMER_LAST_NAME,                                   
                          CUSTOMER_STATUS                                       
                     FROM MBANK.CUSTOMERS                                       
                    WHERE CUSTOMER_ID > :WS-START-ID                            
                    ORDER BY CUSTOMER_ID                                        
           END-EXEC                                                             
           EXEC SQL                                                             
               OPEN CUSTCUR                                                     
           END-EXEC                                                             
           IF SQLCODE NOT = ZERO                                                
               PERFORM DB2-ERROR                                                
               MOVE MBLISTCA TO DFHCOMMAREA                                     
               EXEC CICS RETURN END-EXEC                                        
           END-IF                                                               
           MOVE 'Y' TO WS-CURSOR-OPEN                                           
           PERFORM UNTIL WS-FETCH-END = 'Y'                                     
               MOVE SPACES TO WS-FIRST-TEXT                                     
                              WS-LAST-TEXT                                      
               MOVE ZERO TO WS-FIRST-LEN                                        
                            WS-LAST-LEN                                         
               EXEC SQL                                                         
                   FETCH CUSTCUR                                                
                    INTO :WS-CUSTOMER-ID,                                       
                         :WS-COUNTRY,                                           
                         :WS-FIRST-NAME,                                        
                         :WS-LAST-NAME,                                         
                         :WS-STATUS                                             
               END-EXEC                                                         
               EVALUATE SQLCODE                                                 
                   WHEN ZERO                                                    
                       PERFORM PROCESS-CUSTOMER                                 
                   WHEN 100                                                     
                       MOVE 'Y' TO WS-FETCH-END                                 
                   WHEN OTHER                                                   
                       PERFORM DB2-ERROR                                        
                       MOVE 'Y' TO WS-FETCH-END                                 
               END-EVALUATE                                                     
           END-PERFORM                                                          
           IF WS-CURSOR-OPEN = 'Y'                                              
               EXEC SQL                                                         
                   CLOSE CUSTCUR                                                
               END-EXEC                                                         
               IF SQLCODE NOT = ZERO                                            
                   AND ML-RESULT-CODE = '0000'                                  
                   PERFORM DB2-ERROR                                            
               END-IF                                                           
           END-IF                                                               
           MOVE MBLISTCA TO DFHCOMMAREA                                         
           EXEC CICS RETURN END-EXEC.                                           
       PROCESS-CUSTOMER.                                                        
           IF ML-RETURNED-COUNT < 10                                            
               ADD 1 TO ML-RETURNED-COUNT                                       
               MOVE WS-CUSTOMER-ID                                              
                 TO ML-CUSTOMER-ID(ML-RETURNED-COUNT)                           
               MOVE WS-COUNTRY                                                  
                 TO ML-COUNTRY(ML-RETURNED-COUNT)                               
               MOVE WS-FIRST-TEXT                                               
                 TO ML-FIRST-NAME(ML-RETURNED-COUNT)                            
               MOVE WS-LAST-TEXT                                                
                 TO ML-LAST-NAME(ML-RETURNED-COUNT)                             
               MOVE WS-STATUS                                                   
                 TO ML-STATUS(ML-RETURNED-COUNT)                                
               MOVE WS-CUSTOMER-ID                                              
                 TO ML-NEXT-ID                                                  
           ELSE                                                                 
               MOVE 'Y' TO ML-HAS-MORE                                          
               MOVE 'Y' TO WS-FETCH-END                                         
           END-IF.                                                              
       DB2-ERROR.                                                               
           MOVE '9999' TO ML-RESULT-CODE                                        
           MOVE SQLCODE TO WS-SQLCODE-DISPLAY                                   
           MOVE WS-SQLCODE-DISPLAY                                              
             TO ML-SQLCODE-TEXT                                                 
           MOVE 'DB2 ERROR IN LISTCUSC'                                         
             TO ML-ERROR-TEXT.                                                  
