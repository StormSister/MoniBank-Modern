       IDENTIFICATION DIVISION.
       PROGRAM-ID. GETCUSTC.

       DATA DIVISION.
       WORKING-STORAGE SECTION.

           EXEC SQL
               INCLUDE SQLCA
           END-EXEC.

       01  WS-RECEIVE-LENGTH          PIC S9(4) COMP VALUE 80.
       01  WS-INPUT                   PIC X(80).
       01  WS-CUSTOMER-ID-IN          PIC X(13).
       01  WS-SQLCODE-DISPLAY         PIC -ZZZZZZZZ9.

       01  WS-CUSTOMER-RECORD.
           05 WS-CUSTOMER-STATUS      PIC X.
           05 WS-CUSTOMER-ID          PIC X(13).
           05 WS-CUSTOMER-COUNTRY     PIC X(2).
           05 WS-CUSTOMER-NATIONAL-ID PIC X(11).
           05 WS-CUSTOMER-FIRST-NAME.
              49 WS-FIRST-NAME-LEN    PIC S9(4) COMP.
              49 WS-FIRST-NAME-TEXT   PIC X(30).
           05 WS-CUSTOMER-LAST-NAME.
              49 WS-LAST-NAME-LEN     PIC S9(4) COMP.
              49 WS-LAST-NAME-TEXT    PIC X(40).
           05 WS-CUSTOMER-DATE-BIRTH  PIC X(10).
           05 WS-CUSTOMER-CREATED-AT  PIC X(26).

       01  WS-OUTPUT.
           05 FILLER                   PIC X(10)
                                      VALUE 'CUSTOMER: '.
           05 WS-OUT-ID                PIC X(13).
           05 FILLER                   PIC X VALUE SPACE.
           05 FILLER                   PIC X(8)
                                      VALUE 'STATUS: '.
           05 WS-OUT-STATUS            PIC X.
           05 FILLER                   PIC X VALUE SPACE.
           05 FILLER                   PIC X(9)
                                      VALUE 'COUNTRY: '.
           05 WS-OUT-COUNTRY           PIC X(2).
           05 FILLER                   PIC X VALUE SPACE.
           05 FILLER                   PIC X(6)
                                      VALUE 'NAME: '.
           05 WS-OUT-FIRST             PIC X(30).
           05 FILLER                   PIC X VALUE SPACE.
           05 WS-OUT-LAST              PIC X(40).

       01  WS-ERROR-TEXT              PIC X(80).

       PROCEDURE DIVISION.

       MAIN-LOGIC.

           MOVE SPACES TO WS-INPUT

           EXEC CICS
               RECEIVE
               INTO(WS-INPUT)
               LENGTH(WS-RECEIVE-LENGTH)
           END-EXEC

           IF WS-INPUT(1:5) = 'MBC1 '
               MOVE WS-INPUT(6:13)
                 TO WS-CUSTOMER-ID-IN
           ELSE
               MOVE WS-INPUT(1:13)
                 TO WS-CUSTOMER-ID-IN
           END-IF

           IF WS-CUSTOMER-ID-IN = SPACES
               MOVE 'CUSTOMER ID REQUIRED'
                 TO WS-ERROR-TEXT

               EXEC CICS
                   SEND TEXT
                   FROM(WS-ERROR-TEXT)
                   LENGTH(80)
                   ERASE
               END-EXEC

               EXEC CICS RETURN END-EXEC
           END-IF

           EXEC SQL
               SELECT CUSTOMER_STATUS,
                      CUSTOMER_ID,
                      CUSTOMER_COUNTRY,
                      CUSTOMER_NATIONAL_ID,
                      CUSTOMER_FIRST_NAME,
                      CUSTOMER_LAST_NAME,
                      CHAR(CUSTOMER_DATE_BIRTH),
                      CHAR(CUSTOMER_CREATED_AT)
                 INTO :WS-CUSTOMER-STATUS,
                      :WS-CUSTOMER-ID,
                      :WS-CUSTOMER-COUNTRY,
                      :WS-CUSTOMER-NATIONAL-ID,
                      :WS-CUSTOMER-FIRST-NAME,
                      :WS-CUSTOMER-LAST-NAME,
                      :WS-CUSTOMER-DATE-BIRTH,
                      :WS-CUSTOMER-CREATED-AT
                 FROM MBANK.CUSTOMERS
                WHERE CUSTOMER_ID = :WS-CUSTOMER-ID-IN
           END-EXEC

           EVALUATE SQLCODE
               WHEN 0
                   MOVE WS-CUSTOMER-ID
                     TO WS-OUT-ID
                   MOVE WS-CUSTOMER-STATUS
                     TO WS-OUT-STATUS
                   MOVE WS-CUSTOMER-COUNTRY
                     TO WS-OUT-COUNTRY
                   MOVE WS-FIRST-NAME-TEXT
                     TO WS-OUT-FIRST
                   MOVE WS-LAST-NAME-TEXT
                     TO WS-OUT-LAST

                   EXEC CICS
                       SEND TEXT
                       FROM(WS-OUTPUT)
                       LENGTH(123)
                       ERASE
                   END-EXEC

               WHEN 100
                   MOVE 'CUSTOMER NOT FOUND'
                     TO WS-ERROR-TEXT

                   EXEC CICS
                       SEND TEXT
                       FROM(WS-ERROR-TEXT)
                       LENGTH(80)
                       ERASE
                   END-EXEC

               WHEN OTHER
                   MOVE SQLCODE
                     TO WS-SQLCODE-DISPLAY
                   MOVE SPACES TO WS-ERROR-TEXT

                   STRING
                       'DB2 ERROR SQLCODE: '
                       WS-SQLCODE-DISPLAY
                       DELIMITED BY SIZE
                       INTO WS-ERROR-TEXT
                   END-STRING

                   EXEC CICS
                       SEND TEXT
                       FROM(WS-ERROR-TEXT)
                       LENGTH(80)
                       ERASE
                   END-EXEC
           END-EVALUATE

           EXEC CICS
               RETURN
           END-EXEC.