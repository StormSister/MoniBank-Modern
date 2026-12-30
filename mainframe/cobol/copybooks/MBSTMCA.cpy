       01 MBSTMCA.                                                              
          05 SM-ACCOUNT-ID       PIC X(13).                                     
          05 SM-FROM-DATE        PIC X(10).                                     
          05 SM-TO-DATE          PIC X(10).                                     
          05 SM-START-TS         PIC X(26).                                     
          05 SM-START-ID         PIC X(13).                                     
          05 SM-RESULT-CODE      PIC X(4).                                      
          05 SM-RETURNED-COUNT   PIC 9(4) COMP.                                 
          05 SM-HAS-MORE         PIC X.                                         
          05 SM-NEXT-TS          PIC X(26).                                     
          05 SM-NEXT-ID          PIC X(13).                                     
          05 SM-CURRENCY         PIC X(3).                                      
          05 SM-ACCOUNT-STATUS   PIC X.                                         
          05 SM-CUSTOMER-ID      PIC X(13).                                     
          05 SM-IBAN             PIC X(34).                                     
          05 SM-OPENING-BAL      PIC S9(13)V99 COMP-3.                          
          05 SM-CREDIT-TOTAL     PIC S9(13)V99 COMP-3.                          
          05 SM-DEBIT-TOTAL      PIC S9(13)V99 COMP-3.                          
          05 SM-CLOSING-BAL      PIC S9(13)V99 COMP-3.                          
          05 SM-CREDIT-COUNT     PIC S9(9) COMP-5.                              
          05 SM-DEBIT-COUNT      PIC S9(9) COMP-5.                              
          05 SM-SQLCODE-TEXT     PIC X(12).                                     
          05 SM-ERROR-TEXT       PIC X(40).                                     
          05 SM-TRANSACTIONS OCCURS 10 TIMES.                                   
             10 SM-TXN-ID        PIC X(13).                                     
             10 SM-TXN-TYPE      PIC X(2).                                      
             10 SM-DIRECTION     PIC X.                                         
             10 SM-STATUS        PIC X.                                         
             10 SM-TXN-CURRENCY  PIC X(3).                                      
             10 SM-AMOUNT        PIC S9(13)V99 COMP-3.                          
             10 SM-BALANCE-AFTER PIC S9(13)V99 COMP-3.                          
             10 SM-DETAIL        PIC X(34).                                     
             10 SM-SOURCE-ID     PIC X(13).                                     
             10 SM-REQUEST-ID    PIC X(8).                                      
             10 SM-CREATED-AT    PIC X(26).                                     
