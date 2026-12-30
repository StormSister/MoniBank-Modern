       01 MBATXNCA.                                                             
          05 AT-START-TS         PIC X(26).                                     
          05 AT-START-ID         PIC X(13).                                     
          05 AT-RESULT-CODE      PIC X(4).                                      
          05 AT-RETURNED-COUNT   PIC 9(4) COMP.                                 
          05 AT-HAS-MORE         PIC X.                                         
          05 AT-NEXT-TS          PIC X(26).                                     
          05 AT-NEXT-ID          PIC X(13).                                     
          05 AT-SQLCODE-TEXT     PIC X(12).                                     
          05 AT-ERROR-TEXT       PIC X(40).                                     
          05 AT-TRANSACTIONS OCCURS 10 TIMES.                                   
             10 AT-TXN-ID        PIC X(13).                                     
             10 AT-ACCOUNT-ID    PIC X(13).                                     
             10 AT-TXN-TYPE      PIC X(2).                                      
             10 AT-DIRECTION     PIC X.                                         
             10 AT-STATUS        PIC X.                                         
             10 AT-CURRENCY      PIC X(3).                                      
             10 AT-AMOUNT        PIC S9(13)V99 COMP-3.                          
             10 AT-BALANCE-AFTER PIC S9(13)V99 COMP-3.                          
             10 AT-DETAIL        PIC X(34).                                     
             10 AT-SOURCE-ID     PIC X(13).                                     
             10 AT-REQUEST-ID    PIC X(8).                                      
             10 AT-CREATED-AT    PIC X(26).                                     
