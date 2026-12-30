       01 MBLCARCA.                                                             
           05 LC-START-TS         PIC X(26).                                    
           05 LC-START-ID         PIC X(13).                                    
           05 LC-RESULT-CODE      PIC X(4).                                     
           05 LC-RETURNED-COUNT   PIC 9(4) COMP.                                
           05 LC-HAS-MORE         PIC X.                                        
           05 LC-NEXT-TS          PIC X(26).                                    
           05 LC-NEXT-ID          PIC X(13).                                    
           05 LC-SQLCODE-TEXT     PIC X(12).                                    
           05 LC-ERROR-TEXT       PIC X(40).                                    
           05 LC-CARDS OCCURS 10 TIMES.                                         
              10 LC-CARD-ID       PIC X(13).                                    
              10 LC-ACCOUNT-ID    PIC X(13).                                    
              10 LC-CUSTOMER-ID   PIC X(13).                                    
              10 LC-MASKED-NUMBER PIC X(16).                                    
              10 LC-STATUS        PIC X.                                        
              10 LC-TYPE          PIC X.                                        
              10 LC-NETWORK       PIC X(2).                                     
              10 LC-EXPIRY        PIC X(6).                                     
              10 LC-DAILY-LIMIT   PIC S9(13)V99 COMP-3.                         
              10 LC-DAILY-SPENT   PIC S9(13)V99 COMP-3.                         
              10 LC-SPENT-DATE    PIC X(10).                                    
              10 LC-CREATED-AT    PIC X(26).                                    
              10 LC-UPDATED-AT    PIC X(26).                                    
