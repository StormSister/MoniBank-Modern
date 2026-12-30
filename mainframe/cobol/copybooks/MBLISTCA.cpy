       01 MBLISTCA.                                                             
          05 ML-RESULT-CODE     PIC X(4).                                       
          05 ML-START-AFTER-ID  PIC X(13).                                      
          05 ML-NEXT-ID         PIC X(13).                                      
          05 ML-RETURNED-COUNT  PIC 99.                                         
          05 ML-HAS-MORE        PIC X.                                          
          05 ML-ERROR-TEXT      PIC X(80).                                      
          05 ML-SQLCODE-TEXT    PIC X(10).                                      
          05 ML-CUSTOMERS.                                                      
             10 ML-CUSTOMER OCCURS 10 TIMES.                                    
                15 ML-CUSTOMER-ID       PIC X(13).                              
                15 ML-COUNTRY           PIC X(2).                               
                15 ML-FIRST-NAME        PIC X(30).                              
                15 ML-LAST-NAME         PIC X(40).                              
                15 ML-STATUS            PIC X.                                  
