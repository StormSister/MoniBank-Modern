       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. LISTCARC.                                                    
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           EXEC SQL INCLUDE SQLCA END-EXEC.                                     
           COPY MBLCARCA.                                                       
       01 WS-START-TS         PIC X(26).                                        
       01 WS-START-ID         PIC X(13).                                        
       01 WS-FIRST-PAGE       PIC S9(4) COMP.                                   
       01 WS-CARD-ID          PIC X(13).                                        
       01 WS-ACCOUNT-ID       PIC X(13).                                        
       01 WS-CUSTOMER-ID      PIC X(13).                                        
       01 WS-CARD-NUMBER      PIC X(16).                                        
       01 WS-STATUS           PIC X.                                            
       01 WS-TYPE             PIC X.                                            
       01 WS-NETWORK          PIC X(2).                                         
       01 WS-EXPIRY           PIC X(6).                                         
       01 WS-DAILY-LIMIT      PIC S9(13)V99 COMP-3.                             
       01 WS-DAILY-SPENT      PIC S9(13)V99 COMP-3.                             
       01 WS-SPENT-DATE       PIC X(10).                                        
       01 WS-CREATED-AT       PIC X(26).                                        
       01 WS-UPDATED-AT       PIC X(26).                                        
       01 WS-I                PIC 9(4) COMP.                                    
       01 WS-SQLCODE-DISPLAY  PIC -ZZZZZZZZ9.                                   
       LINKAGE SECTION.                                                         
       01 DFHCOMMAREA         PIC X(1567).                                      
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           IF EIBCALEN NOT = LENGTH OF MBLCARCA                                 
               EXEC CICS RETURN END-EXEC                                        
           END-IF                                                               
           MOVE DFHCOMMAREA TO MBLCARCA                                         
           MOVE LC-START-TS TO WS-START-TS                                      
           MOVE LC-START-ID TO WS-START-ID                                      
           INSPECT WS-START-TS                                                  
               REPLACING ALL X'00' BY SPACE                                     
           INSPECT WS-START-ID                                                  
               REPLACING ALL X'00' BY SPACE                                     
           MOVE ZERO TO WS-FIRST-PAGE                                           
           IF WS-START-TS = SPACES                                              
               AND WS-START-ID = SPACES                                         
               MOVE 1 TO WS-FIRST-PAGE                                          
           END-IF                                                               
           INITIALIZE MBLCARCA                                                  
           MOVE '0000' TO LC-RESULT-CODE                                        
           MOVE 'N' TO LC-HAS-MORE                                              
           IF WS-FIRST-PAGE = ZERO                                              
               IF WS-START-TS = SPACES                                          
                   OR WS-START-ID = SPACES                                      
                   MOVE '0004' TO LC-RESULT-CODE                                
                   MOVE 'INVALID PAGE CURSOR'                                   
                     TO LC-ERROR-TEXT                                           
                   PERFORM RETURN-RESULT                                        
               END-IF                                                           
           END-IF                                                               
           EXEC SQL                                                             
               DECLARE CARDCUR CURSOR FOR                                       
               SELECT CARD_ID,                                                  
                      CARD_ACCOUNT_ID,                                          
                      CARD_CUSTOMER_ID,                                         
                      CARD_NUMBER,                                              
                      CARD_STATUS,                                              
                      CARD_TYPE,                                                
                      CARD_NETWORK,                                             
                      CARD_EXPIRY,                                              
                      CARD_DAILY_LIMIT,                                         
                      CARD_DAILY_SPENT,                                         
                      CHAR(CARD_SPENT_DATE),                                    
                      CHAR(CARD_CREATED_AT),                                    
                      CHAR(CARD_UPDATED_AT)                                     
                 FROM MBANK.CARDS                                               
                WHERE (                                                         
                    :WS-FIRST-PAGE = 1                                          
                    OR CHAR(CARD_CREATED_AT) < :WS-START-TS                     
                    OR (                                                        
                      CHAR(CARD_CREATED_AT) = :WS-START-TS                      
                      AND CARD_ID < :WS-START-ID                                
                    )                                                           
                  )                                                             
                ORDER BY CARD_CREATED_AT DESC, CARD_ID DESC                     
           END-EXEC                                                             
           EXEC SQL                                                             
               OPEN CARDCUR                                                     
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
               PERFORM DB2-ERROR                                                
               PERFORM RETURN-RESULT                                            
           END-IF                                                               
           PERFORM FETCH-CARDS                                                  
           EXEC SQL                                                             
               CLOSE CARDCUR                                                    
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
               PERFORM DB2-ERROR                                                
           END-IF                                                               
           PERFORM RETURN-RESULT.                                               
       FETCH-CARDS.                                                             
           PERFORM UNTIL LC-RETURNED-COUNT >= 10                                
               PERFORM FETCH-ONE                                                
               EVALUATE SQLCODE                                                 
                   WHEN 0                                                       
                       ADD 1 TO LC-RETURNED-COUNT                               
                       MOVE LC-RETURNED-COUNT TO WS-I                           
                       MOVE WS-CARD-ID TO LC-CARD-ID(WS-I)                      
                       MOVE WS-ACCOUNT-ID                                       
                         TO LC-ACCOUNT-ID(WS-I)                                 
                       MOVE WS-CUSTOMER-ID                                      
                         TO LC-CUSTOMER-ID(WS-I)                                
                       MOVE 'XXXXXXXXXXXX'                                      
                         TO LC-MASKED-NUMBER(WS-I)(1:12)                        
                       MOVE WS-CARD-NUMBER(13:4)                                
                         TO LC-MASKED-NUMBER(WS-I)(13:4)                        
                       MOVE WS-STATUS TO LC-STATUS(WS-I)                        
                       MOVE WS-TYPE TO LC-TYPE(WS-I)                            
                       MOVE WS-NETWORK TO LC-NETWORK(WS-I)                      
                       MOVE WS-EXPIRY TO LC-EXPIRY(WS-I)                        
                       MOVE WS-DAILY-LIMIT                                      
                         TO LC-DAILY-LIMIT(WS-I)                                
                       MOVE WS-DAILY-SPENT                                      
                         TO LC-DAILY-SPENT(WS-I)                                
                       MOVE WS-SPENT-DATE                                       
                         TO LC-SPENT-DATE(WS-I)                                 
                       MOVE WS-CREATED-AT                                       
                         TO LC-CREATED-AT(WS-I)                                 
                       MOVE WS-UPDATED-AT                                       
                         TO LC-UPDATED-AT(WS-I)                                 
                       MOVE WS-CREATED-AT TO LC-NEXT-TS                         
                       MOVE WS-CARD-ID TO LC-NEXT-ID                            
                   WHEN 100                                                     
                       EXIT PERFORM                                             
                   WHEN OTHER                                                   
                       PERFORM DB2-ERROR                                        
                       EXIT PERFORM                                             
               END-EVALUATE                                                     
           END-PERFORM                                                          
           IF LC-RESULT-CODE = '0000'                                           
               AND LC-RETURNED-COUNT = 10                                       
               PERFORM FETCH-ONE                                                
               EVALUATE SQLCODE                                                 
                   WHEN 0                                                       
                       MOVE 'Y' TO LC-HAS-MORE                                  
                   WHEN 100                                                     
                       MOVE 'N' TO LC-HAS-MORE                                  
                   WHEN OTHER                                                   
                       PERFORM DB2-ERROR                                        
               END-EVALUATE                                                     
           END-IF.                                                              
       FETCH-ONE.                                                               
           MOVE SPACES TO WS-CARD-ID                                            
                          WS-ACCOUNT-ID                                         
                          WS-CUSTOMER-ID                                        
                          WS-CARD-NUMBER                                        
                          WS-STATUS                                             
                          WS-TYPE                                               
                          WS-NETWORK                                            
                          WS-EXPIRY                                             
                          WS-SPENT-DATE                                         
                          WS-CREATED-AT                                         
                          WS-UPDATED-AT                                         
           MOVE ZERO TO WS-DAILY-LIMIT WS-DAILY-SPENT                           
           EXEC SQL                                                             
               FETCH CARDCUR                                                    
                INTO :WS-CARD-ID,                                               
                     :WS-ACCOUNT-ID,                                            
                     :WS-CUSTOMER-ID,                                           
                     :WS-CARD-NUMBER,                                           
                     :WS-STATUS,                                                
                     :WS-TYPE,                                                  
                     :WS-NETWORK,                                               
                     :WS-EXPIRY,                                                
                     :WS-DAILY-LIMIT,                                           
                     :WS-DAILY-SPENT,                                           
                     :WS-SPENT-DATE,                                            
                     :WS-CREATED-AT,                                            
                     :WS-UPDATED-AT                                             
           END-EXEC.                                                            
       DB2-ERROR.                                                               
           MOVE '9999' TO LC-RESULT-CODE                                        
           MOVE SQLCODE TO WS-SQLCODE-DISPLAY                                   
           MOVE WS-SQLCODE-DISPLAY TO LC-SQLCODE-TEXT                           
           MOVE 'DB2 ERROR' TO LC-ERROR-TEXT                                    
           MOVE ZERO TO LC-RETURNED-COUNT                                       
           MOVE 'N' TO LC-HAS-MORE                                              
           MOVE SPACES TO LC-NEXT-TS LC-NEXT-ID                                 
           PERFORM VARYING WS-I FROM 1 BY 1                                     
               UNTIL WS-I > 10                                                  
               INITIALIZE LC-CARDS(WS-I)                                        
           END-PERFORM.                                                         
       RETURN-RESULT.                                                           
           MOVE MBLCARCA TO DFHCOMMAREA                                         
           EXEC CICS RETURN END-EXEC.                                           
