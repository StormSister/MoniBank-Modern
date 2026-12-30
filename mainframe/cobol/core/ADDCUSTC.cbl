       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. ADDCUSTC.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           EXEC SQL INCLUDE SQLCA END-EXEC.                                     
       01 WS-CUSTOMER-ID      PIC X(13).                                        
       01 WS-SEQ-NUM          PIC S9(12) COMP-3.                                
       01 WS-SEQ-DISPLAY      PIC 9(12).                                        
       01 WS-COUNTRY          PIC X(2).                                         
       01 WS-NATIONAL-ID      PIC X(11).                                        
       01 WS-FIRST-NAME       PIC X(30).                                        
       01 WS-LAST-NAME        PIC X(40).                                        
       01 WS-DATE-BIRTH       PIC X(10).                                        
       01 WS-SQLCODE-DISPLAY  PIC -ZZZZZZZZ9.                                   
       01 WS-CUSTOMER-RECORD.                                                   
          05 WS-CUSTOMER-STATUS      PIC X.                                     
          05 WS-CUSTOMER-DB2-ID      PIC X(13).                                 
          05 WS-CUSTOMER-COUNTRY     PIC X(2).                                  
          05 WS-CUSTOMER-NATIONAL-ID PIC X(11).                                 
          05 WS-CUSTOMER-FIRST-NAME.                                            
             49 WS-FIRST-NAME-LEN    PIC S9(4) COMP.                            
             49 WS-FIRST-NAME-TEXT   PIC X(30).                                 
          05 WS-CUSTOMER-LAST-NAME.                                             
             49 WS-LAST-NAME-LEN     PIC S9(4) COMP.                            
             49 WS-LAST-NAME-TEXT    PIC X(40).                                 
          05 WS-CUSTOMER-DATE-BIRTH  PIC X(10).                                 
          05 WS-CUSTOMER-CREATED-AT  PIC X(26).                                 
       LINKAGE SECTION.                                                         
       01 DFHCOMMAREA.                                                          
           COPY MBCUSTCA.                                                       
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           IF EIBCALEN NOT = 240                                                
              EXEC CICS RETURN END-EXEC                                         
           END-IF                                                               
           MOVE CA-COUNTRY TO WS-COUNTRY                                        
           MOVE CA-NATIONAL-ID TO WS-NATIONAL-ID                                
           MOVE CA-FIRST-NAME TO WS-FIRST-NAME                                  
           MOVE CA-LAST-NAME TO WS-LAST-NAME                                    
           MOVE CA-DATE-BIRTH TO WS-DATE-BIRTH                                  
           MOVE SPACES TO CA-REQUEST-ID                                         
                          CA-RESULT-CODE                                        
                          CA-CUSTOMER-ID                                        
                          CA-CUSTOMER-STATUS                                    
                          CA-CREATED-AT                                         
                          CA-SQLCODE-TEXT                                       
                          CA-ERROR-TEXT                                         
           EVALUATE TRUE                                                        
              WHEN WS-COUNTRY = SPACES                                          
                 MOVE '0004' TO CA-RESULT-CODE                                  
                 MOVE 'COUNTRY REQUIRED'                                        
                   TO CA-ERROR-TEXT                                             
              WHEN WS-NATIONAL-ID = SPACES                                      
                 MOVE '0004' TO CA-RESULT-CODE                                  
                 MOVE 'NATIONAL ID REQUIRED'                                    
                   TO CA-ERROR-TEXT                                             
              WHEN WS-FIRST-NAME = SPACES                                       
                 MOVE '0004' TO CA-RESULT-CODE                                  
                 MOVE 'FIRST NAME REQUIRED'                                     
                   TO CA-ERROR-TEXT                                             
              WHEN WS-LAST-NAME = SPACES                                        
                 MOVE '0004' TO CA-RESULT-CODE                                  
                 MOVE 'LAST NAME REQUIRED'                                      
                   TO CA-ERROR-TEXT                                             
              WHEN WS-DATE-BIRTH = SPACES                                       
                 MOVE '0004' TO CA-RESULT-CODE                                  
                 MOVE 'DATE OF BIRTH REQUIRED'                                  
                   TO CA-ERROR-TEXT                                             
              WHEN OTHER                                                        
                 PERFORM CREATE-CUSTOMER                                        
           END-EVALUATE                                                         
           EXEC CICS RETURN END-EXEC.                                           
       CREATE-CUSTOMER.                                                         
           EXEC SQL                                                             
              SET :WS-SEQ-NUM =                                                 
                  NEXT VALUE FOR MBANK.CUSTOMER_SEQ                             
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
              PERFORM DB2-ERROR                                                 
              EXIT PARAGRAPH                                                    
           END-IF                                                               
           MOVE WS-SEQ-NUM TO WS-SEQ-DISPLAY                                    
           MOVE 'C' TO WS-CUSTOMER-ID(1:1)                                      
           MOVE WS-SEQ-DISPLAY                                                  
             TO WS-CUSTOMER-ID(2:12)                                            
           MOVE WS-FIRST-NAME TO WS-FIRST-NAME-TEXT                             
           MOVE 30 TO WS-FIRST-NAME-LEN                                         
           PERFORM UNTIL WS-FIRST-NAME-LEN = 0                                  
              IF WS-FIRST-NAME-TEXT(WS-FIRST-NAME-LEN:1)                        
                 NOT = SPACE                                                    
                 EXIT PERFORM                                                   
              END-IF                                                            
              SUBTRACT 1 FROM WS-FIRST-NAME-LEN                                 
           END-PERFORM                                                          
           MOVE WS-LAST-NAME TO WS-LAST-NAME-TEXT                               
           MOVE 40 TO WS-LAST-NAME-LEN                                          
           PERFORM UNTIL WS-LAST-NAME-LEN = 0                                   
              IF WS-LAST-NAME-TEXT(WS-LAST-NAME-LEN:1)                          
                 NOT = SPACE                                                    
                 EXIT PERFORM                                                   
              END-IF                                                            
              SUBTRACT 1 FROM WS-LAST-NAME-LEN                                  
           END-PERFORM                                                          
           EXEC SQL                                                             
              INSERT INTO MBANK.CUSTOMERS                                       
                 (CUSTOMER_ID,                                                  
                  CUSTOMER_COUNTRY,                                             
                  CUSTOMER_NATIONAL_ID,                                         
                  CUSTOMER_FIRST_NAME,                                          
                  CUSTOMER_LAST_NAME,                                           
                  CUSTOMER_DATE_BIRTH,                                          
                  CUSTOMER_CREATED_AT)                                          
              VALUES                                                            
                 (:WS-CUSTOMER-ID,                                              
                  :WS-COUNTRY,                                                  
                  :WS-NATIONAL-ID,                                              
                  :WS-CUSTOMER-FIRST-NAME,                                      
                  :WS-CUSTOMER-LAST-NAME,                                       
                  DATE(:WS-DATE-BIRTH),                                         
                  CURRENT TIMESTAMP)                                            
           END-EXEC                                                             
           EVALUATE SQLCODE                                                     
              WHEN 0                                                            
                 PERFORM READ-CREATED-CUSTOMER                                  
              WHEN -803                                                         
                 MOVE '0004' TO CA-RESULT-CODE                                  
                 MOVE 'DUPLICATE CUSTOMER DATA'                                 
                   TO CA-ERROR-TEXT                                             
              WHEN -180                                                         
              WHEN -181                                                         
                 MOVE '0004' TO CA-RESULT-CODE                                  
                 MOVE 'INVALID DATE OF BIRTH'                                   
                   TO CA-ERROR-TEXT                                             
              WHEN OTHER                                                        
                 PERFORM DB2-ERROR                                              
           END-EVALUATE.                                                        
       READ-CREATED-CUSTOMER.                                                   
           EXEC SQL                                                             
              SELECT CUSTOMER_STATUS,                                           
                     CUSTOMER_ID,                                               
                     CUSTOMER_COUNTRY,                                          
                     CUSTOMER_NATIONAL_ID,                                      
                     CUSTOMER_FIRST_NAME,                                       
                     CUSTOMER_LAST_NAME,                                        
                     CHAR(CUSTOMER_DATE_BIRTH),                                 
                     CHAR(CUSTOMER_CREATED_AT)                                  
                INTO :WS-CUSTOMER-STATUS,                                       
                     :WS-CUSTOMER-DB2-ID,                                       
                     :WS-CUSTOMER-COUNTRY,                                      
                     :WS-CUSTOMER-NATIONAL-ID,                                  
                     :WS-CUSTOMER-FIRST-NAME,                                   
                     :WS-CUSTOMER-LAST-NAME,                                    
                     :WS-CUSTOMER-DATE-BIRTH,                                   
                     :WS-CUSTOMER-CREATED-AT                                    
                FROM MBANK.CUSTOMERS                                            
               WHERE CUSTOMER_ID = :WS-CUSTOMER-ID                              
           END-EXEC                                                             
           IF SQLCODE = 0                                                       
              MOVE '0000' TO CA-RESULT-CODE                                     
              MOVE WS-CUSTOMER-DB2-ID                                           
                TO CA-REQUEST-ID                                                
                   CA-CUSTOMER-ID                                               
              MOVE WS-CUSTOMER-STATUS                                           
                TO CA-CUSTOMER-STATUS                                           
              MOVE WS-CUSTOMER-COUNTRY                                          
                TO CA-COUNTRY                                                   
              MOVE WS-CUSTOMER-NATIONAL-ID                                      
                TO CA-NATIONAL-ID                                               
              MOVE WS-FIRST-NAME-TEXT                                           
                TO CA-FIRST-NAME                                                
              MOVE WS-LAST-NAME-TEXT                                            
                TO CA-LAST-NAME                                                 
              MOVE WS-CUSTOMER-DATE-BIRTH                                       
                TO CA-DATE-BIRTH                                                
              MOVE WS-CUSTOMER-CREATED-AT                                       
                TO CA-CREATED-AT                                                
           ELSE                                                                 
              PERFORM DB2-ERROR                                                 
              EXEC CICS SYNCPOINT ROLLBACK END-EXEC                             
           END-IF.                                                              
       DB2-ERROR.                                                               
           MOVE '9999' TO CA-RESULT-CODE                                        
           MOVE SQLCODE TO WS-SQLCODE-DISPLAY                                   
           MOVE WS-SQLCODE-DISPLAY                                              
             TO CA-SQLCODE-TEXT                                                 
           MOVE 'DB2 ERROR' TO CA-ERROR-TEXT.                                   
