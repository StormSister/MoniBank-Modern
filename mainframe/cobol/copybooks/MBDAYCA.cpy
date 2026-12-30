          05 DR-BUSINESS-DATE    PIC X(8).                                      
          05 DR-AFTER-CURRENCY   PIC X(3).                                      
          05 DR-RESULT-CODE      PIC X(4).                                      
          05 DR-RETURNED-COUNT   PIC 9(4) COMP.                                 
          05 DR-HAS-MORE         PIC X.                                         
          05 DR-NEXT-CURRENCY    PIC X(3).                                      
          05 DR-SQLCODE-TEXT     PIC X(12).                                     
          05 DR-ERROR-TEXT       PIC X(60).                                     
          05 DR-REPORTS OCCURS 5 TIMES.                                         
             10 DR-STATE        PIC X.                                          
             10 DR-CURRENCY     PIC X(3).                                       
             10 DR-OP-COUNT     PIC S9(9) COMP-5.                               
             10 DR-DP-COUNT     PIC S9(9) COMP-5.                               
             10 DR-WD-COUNT     PIC S9(9) COMP-5.                               
             10 DR-IN-COUNT     PIC S9(9) COMP-5.                               
             10 DR-CUST-COUNT   PIC S9(9) COMP-5.                               
             10 DR-ACTIVE-COUNT PIC S9(9) COMP-5.                               
             10 DR-INACT-COUNT  PIC S9(9) COMP-5.                               
             10 DR-NEW-COUNT    PIC S9(9) COMP-5.                               
             10 DR-DP-AMOUNT    PIC S9(13)V99 COMP-3.                           
             10 DR-WD-AMOUNT    PIC S9(13)V99 COMP-3.                           
             10 DR-IN-AMOUNT    PIC S9(13)V99 COMP-3.                           
             10 DR-REQUEST-ID   PIC X(8).                                       
             10 DR-CLOSED-AT    PIC X(26).                                      
             10 DR-RSLT-CODE    PIC X(12).                                      
