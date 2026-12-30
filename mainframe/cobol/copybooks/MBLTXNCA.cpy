       01 MBLTXNCA.                                                             
           05 LT-ACCOUNT-ID       PIC X(13).                                    
           05 LT-START-TS         PIC X(26).                                    
           05 LT-START-ID         PIC X(13).                                    
           05 LT-RESULT-CODE      PIC X(4).                                     
           05 LT-RETURNED-COUNT   PIC 9(4) COMP.                                
           05 LT-HAS-MORE         PIC X.                                        
           05 LT-NEXT-TS          PIC X(26).                                    
           05 LT-NEXT-ID          PIC X(13).                                    
           05 LT-SQLCODE-TEXT     PIC X(12).                                    
           05 LT-ERROR-TEXT       PIC X(40).                                    
           05 LT-TRANSACTIONS OCCURS 10 TIMES.                                  
              10 LT-TXN-ID        PIC X(13).                                    
              10 LT-TXN-TYPE      PIC X(2).                                     
              10 LT-DIRECTION     PIC X.                                        
              10 LT-STATUS        PIC X.                                        
              10 LT-CURRENCY      PIC X(3).                                     
              10 LT-AMOUNT        PIC S9(13)V99 COMP-3.                         
              10 LT-BALANCE-AFTER PIC S9(13)V99 COMP-3.                         
              10 LT-DETAIL        PIC X(34).                                    
              10 LT-SOURCE-ID     PIC X(13).                                    
              10 LT-REQUEST-ID    PIC X(8).                                     
              10 LT-CREATED-AT    PIC X(26).                                    
