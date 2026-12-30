       IDENTIFICATION DIVISION.                                                 
       PROGRAM-ID. LISTACC.                                                     
       DATA DIVISION.                                                           
       WORKING-STORAGE SECTION.                                                 
           EXEC SQL INCLUDE SQLCA END-EXEC.                                     
           COPY MBLACCCA.                                                       
       01  WS-START-ID        PIC X(13).                                        
       01  WS-ACCOUNT-ID      PIC X(13).                                        
       01  WS-CUSTOMER-ID     PIC X(13).                                        
       01  WS-IBAN            PIC X(34).                                        
       01  WS-TYPE            PIC X(2).                                         
       01  WS-CURRENCY        PIC X(3).                                         
       01  WS-STATUS          PIC X.                                            
       01  WS-BALANCE         PIC S9(13)V99 COMP-3.                             
       01  WS-OVERDRAFT       PIC S9(13)V99 COMP-3.                             
       01  WS-BLOCKED         PIC S9(13)V99 COMP-3.                             
       01  WS-I               PIC 99 COMP.                                      
       01  WS-SQLCODE-DISPLAY PIC -ZZZZZZZZ9.                                   
       LINKAGE SECTION.                                                         
       01  DFHCOMMAREA        PIC X(1003).                                      
       PROCEDURE DIVISION.                                                      
       MAIN-LOGIC.                                                              
           IF EIBCALEN NOT = LENGTH OF MBLACCCA                                 
               EXEC CICS RETURN END-EXEC                                        
           END-IF                                                               
           MOVE DFHCOMMAREA TO MBLACCCA                                         
           MOVE MA-START-AFTER-ID TO WS-START-ID                                
           INITIALIZE MBLACCCA                                                  
           MOVE WS-START-ID TO MA-START-AFTER-ID                                
           MOVE '0000' TO MA-RESULT-CODE                                        
           MOVE 'N' TO MA-HAS-MORE                                              
           EXEC SQL                                                             
               DECLARE ACCTCUR CURSOR FOR                                       
               SELECT ACCOUNT_ID,                                               
                      ACCOUNT_CUSTOMER_ID,                                      
                      ACCOUNT_IBAN,                                             
                      ACCOUNT_TYPE,                                             
                      ACCOUNT_CURRENCY,                                         
                      ACCOUNT_STATUS,                                           
                      ACCOUNT_BALANCE,                                          
                      ACCOUNT_OVERDRAFT,                                        
                      ACCOUNT_BLOCKED                                           
                 FROM MBANK.ACCOUNTS                                            
                WHERE ACCOUNT_ID > :WS-START-ID                                 
                ORDER BY ACCOUNT_ID                                             
           END-EXEC                                                             
           EXEC SQL                                                             
               OPEN ACCTCUR                                                     
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
               PERFORM DB2-ERROR                                                
               PERFORM RETURN-RESULT                                            
           END-IF                                                               
           PERFORM FETCH-ACCOUNTS                                               
           EXEC SQL                                                             
               CLOSE ACCTCUR                                                    
           END-EXEC                                                             
           IF SQLCODE NOT = 0                                                   
               PERFORM DB2-ERROR                                                
           END-IF                                                               
           PERFORM RETURN-RESULT.                                               
       FETCH-ACCOUNTS.                                                          
           PERFORM UNTIL MA-RETURNED-COUNT >= 10                                
               PERFORM FETCH-ONE                                                
               EVALUATE SQLCODE                                                 
                   WHEN 0                                                       
                       ADD 1 TO MA-RETURNED-COUNT                               
                       MOVE MA-RETURNED-COUNT TO WS-I                           
                       MOVE WS-ACCOUNT-ID                                       
                         TO MA-ACCOUNT-ID(WS-I)                                 
                       MOVE WS-CUSTOMER-ID                                      
                         TO MA-CUSTOMER-ID(WS-I)                                
                       MOVE WS-IBAN                                             
                         TO MA-IBAN(WS-I)                                       
                       MOVE WS-TYPE                                             
                         TO MA-TYPE(WS-I)                                       
                       MOVE WS-CURRENCY                                         
                         TO MA-CURRENCY(WS-I)                                   
                       MOVE WS-STATUS                                           
                         TO MA-STATUS(WS-I)                                     
                       MOVE WS-BALANCE                                          
                         TO MA-BALANCE(WS-I)                                    
                       MOVE WS-OVERDRAFT                                        
                         TO MA-OVERDRAFT(WS-I)                                  
                       MOVE WS-BLOCKED                                          
                         TO MA-BLOCKED(WS-I)                                    
                       MOVE WS-ACCOUNT-ID TO MA-NEXT-ID                         
                   WHEN 100                                                     
                       EXIT PERFORM                                             
                   WHEN OTHER                                                   
                       PERFORM DB2-ERROR                                        
                       EXIT PERFORM                                             
               END-EVALUATE                                                     
           END-PERFORM                                                          
           IF MA-RESULT-CODE = '0000'                                           
               AND MA-RETURNED-COUNT = 10                                       
               PERFORM FETCH-ONE                                                
               EVALUATE SQLCODE                                                 
                   WHEN 0                                                       
                       MOVE 'Y' TO MA-HAS-MORE                                  
                   WHEN 100                                                     
                       MOVE 'N' TO MA-HAS-MORE                                  
                   WHEN OTHER                                                   
                       PERFORM DB2-ERROR                                        
               END-EVALUATE                                                     
           END-IF.                                                              
       FETCH-ONE.                                                               
           MOVE SPACES TO WS-ACCOUNT-ID                                         
                          WS-CUSTOMER-ID                                        
                          WS-IBAN                                               
                          WS-TYPE                                               
                          WS-CURRENCY                                           
                          WS-STATUS                                             
           MOVE ZERO TO WS-BALANCE                                              
                        WS-OVERDRAFT                                            
                        WS-BLOCKED                                              
           EXEC SQL                                                             
               FETCH ACCTCUR                                                    
                INTO :WS-ACCOUNT-ID,                                            
                     :WS-CUSTOMER-ID,                                           
                     :WS-IBAN,                                                  
                     :WS-TYPE,                                                  
                     :WS-CURRENCY,                                              
                     :WS-STATUS,                                                
                     :WS-BALANCE,                                               
                     :WS-OVERDRAFT,                                             
                     :WS-BLOCKED                                                
           END-EXEC.                                                            
       DB2-ERROR.                                                               
           MOVE '9999' TO MA-RESULT-CODE                                        
           MOVE SQLCODE TO WS-SQLCODE-DISPLAY                                   
           MOVE WS-SQLCODE-DISPLAY                                              
             TO MA-SQLCODE-TEXT                                                 
           MOVE 'DB2 ERROR' TO MA-ERROR-TEXT                                    
           MOVE ZERO TO MA-RETURNED-COUNT                                       
           MOVE 'N' TO MA-HAS-MORE                                              
           MOVE SPACES TO MA-NEXT-ID                                            
           PERFORM VARYING WS-I FROM 1 BY 1                                     
               UNTIL WS-I > 10                                                  
               INITIALIZE MA-ACCOUNTS(WS-I)                                     
           END-PERFORM.                                                         
       RETURN-RESULT.                                                           
           MOVE MBLACCCA TO DFHCOMMAREA                                         
           EXEC CICS RETURN END-EXEC.                                           
