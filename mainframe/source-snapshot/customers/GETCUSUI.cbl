       IDENTIFICATION DIVISION.
       PROGRAM-ID. GETCUSUI.

       DATA DIVISION.

       WORKING-STORAGE SECTION.

       01  WS-RESP                 PIC S9(8) COMP VALUE 0.
       01  WS-RESP2                PIC S9(8) COMP VALUE 0.
       01  WS-CA-LENGTH            PIC S9(4) COMP VALUE 240.
       01  WS-UI-STATE             PIC X VALUE '1'.

       01  WS-CORE-CA.
           COPY MBCUSTCA.

           COPY GETCUSM.

       LINKAGE SECTION.

       01  DFHCOMMAREA             PIC X.

       PROCEDURE DIVISION.

       MAIN-LOGIC.

           IF EIBCALEN = 0

               MOVE LOW-VALUES TO GETCUSMO
               MOVE 'ENTER CUSTOMER ID'
                 TO MSGO

               EXEC CICS
                   SEND MAP('GETCUSM')
                   MAPSET('MBMAPS')
                   FROM(GETCUSMO)
                   ERASE
                   FREEKB
                   RESP(WS-RESP)
                   RESP2(WS-RESP2)
               END-EXEC

               EXEC CICS
                   RETURN
                   TRANSID('MBC1')
                   COMMAREA(WS-UI-STATE)
                   LENGTH(1)
               END-EXEC

           END-IF

           MOVE LOW-VALUES TO GETCUSMI
           MOVE 0 TO WS-RESP WS-RESP2

           EXEC CICS
               RECEIVE MAP('GETCUSM')
               MAPSET('MBMAPS')
               INTO(GETCUSMI)
               RESP(WS-RESP)
               RESP2(WS-RESP2)
           END-EXEC

           MOVE LOW-VALUES TO GETCUSMO

           IF WS-RESP = DFHRESP(MAPFAIL)

               MOVE 'CUSTOMER ID REQUIRED'
                 TO MSGO

           ELSE
               IF WS-RESP NOT = DFHRESP(NORMAL)

                   MOVE 'BMS RECEIVE ERROR'
                     TO MSGO

               ELSE
                   IF CUSTIDL < 13

                       MOVE 'CUSTOMER ID REQUIRED'
                         TO MSGO

                   ELSE

                       MOVE SPACES TO WS-CORE-CA

                       MOVE CUSTIDI
                         TO CA-REQUEST-ID

                       MOVE LENGTH OF WS-CORE-CA
                         TO WS-CA-LENGTH

                       MOVE 0 TO WS-RESP WS-RESP2

                       EXEC CICS
                           LINK
                           PROGRAM('GETCUSTC')
                           COMMAREA(WS-CORE-CA)
                           LENGTH(WS-CA-LENGTH)
                           RESP(WS-RESP)
                           RESP2(WS-RESP2)
                       END-EXEC

                      IF WS-RESP NOT = DFHRESP(NORMAL)

                           MOVE 'CICS LINK ERROR'
                             TO M SGO

                       ELSE

                           EVALUATE CA-RESULT-CODE

                               WHEN '0000'
                                   MOVE CA-CUSTOMER-ID
                                     TO CUSTIDO
                                   MOVE CA-CUSTOMER-STATUS
                                     TO STATO
                                   MOVE CA-COUNTRY
                                     TO CNTRYO
                                   MOVE CA-FIRST-NAME
                                     TO FNAMEO
                                   MOVE CA-LAST-NAME
                                     TO LNAMEO
                                   MOVE CA-DATE-BIRTH
                                     TO DOBO
                                   MOVE 'CUSTOMER FOUND'
                                     TO MSGO

                               WHEN '0100'
                                   MOVE 'CUSTOMER NOT FOUND'
                                     TO MSGO

                               WHEN OTHER
                                   MOVE CA-ERROR-TEXT
                                     TO MSGO

                           END-EVALUATE

                       END-IF
                   END-IF
               END-IF
           END-IF

           EXEC CICS
               SEND MAP('GETCUSM')
               MAPSET('MBMAPS')
               FROM(GETCUSMO)
               ERASE
               FREEKB
               RESP(WS-RESP)
               RESP2(WS-RESP2)
           END-EXEC

           EXEC CICS
               RETURN
               TRANSID('MBC1')
               COMMAREA(WS-UI-STATE)
               LENGTH(1)
           END-EXEC.