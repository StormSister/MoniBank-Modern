       01  MBLACCCA.                                                            
           05 MA-START-AFTER-ID PIC X(13).                                      
           05 MA-RESULT-CODE    PIC X(4).                                       
           05 MA-RETURNED-COUNT PIC 99.                                         
           05 MA-HAS-MORE       PIC X.                                          
           05 MA-NEXT-ID        PIC X(13).                                      
           05 MA-SQLCODE-TEXT   PIC X(10).                                      
           05 MA-ERROR-TEXT     PIC X(60).                                      
           05 MA-ACCOUNTS OCCURS 10 TIMES.                                      
              10 MA-ACCOUNT-ID PIC X(13).                                       
              10 MA-CUSTOMER-ID PIC X(13).                                      
              10 MA-IBAN        PIC X(34).                                      
              10 MA-TYPE        PIC X(2).                                       
              10 MA-CURRENCY    PIC X(3).                                       
              10 MA-STATUS      PIC X.                                          
              10 MA-BALANCE                                                     
                 PIC S9(13)V99 COMP-3.                                          
              10 MA-OVERDRAFT                                                   
                 PIC S9(13)V99 COMP-3.                                          
              10 MA-BLOCKED                                                     
                 PIC S9(13)V99 COMP-3.                                          
