
       IDENTIFICATION DIVISION.
       PROGRAM-ID. SETCUSTC.

       DATA DIVISION.
       WORKING-STORAGE SECTION.

           EXEC SQL INCLUDE SQLCA END-EXEC.

       01 WS-REQUEST-ID       PIC X(13).
       01 WS-NEW-STATUS       PIC X.
       01 WS-SQLCODE-DISPLAY  PIC -ZZZZZZZZ9.

       01 WS-CUSTOMER-RECORD.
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

       LINKAGE SECTION.
       01 DFHCOMMAREA.
           COPY MBCUSTCA.

       PROCEDURE DIVISION.
       MAIN-LOGIC.

           IF EIBCALEN NOT = 240
              EXEC CICS RETURN END-EXEC
           END-IF

           MOVE CA-REQUEST-ID TO WS-REQUEST-ID
           MOVE CA-CUSTOMER-STATUS TO WS-NEW-STATUS

           MOVE SPACES TO CA-RESULT-CODE
                          CA-CUSTOMER-ID
                          CA-COUNTRY
                          CA-NATIONAL-ID
                          CA-FIRST-NAME
                          CA-LAST-NAME
                          CA-DATE-BIRTH
                          CA-CREATED-AT
                          CA-SQLCODE-TEXT
                          CA-ERROR-TEXT

           EVALUATE TRUE
              WHEN WS-REQUEST-ID(1:1) NOT = 'C'
              WHEN WS-REQUEST-ID(2:12) IS NOT NUMERIC
                 MOVE '0004' TO CA-RESULT-CODE
                 MOVE 'INVALID CUSTOMER ID'
                   TO CA-ERROR-TEXT

              WHEN WS-NEW-STATUS NOT = 'A'
               AND WS-NEW-STATUS NOT = 'I'
                 MOVE '0004' TO CA-RESULT-CODE
                 MOVE 'INVALID CUSTOMER STATUS'
                   TO CA-ERROR-TEXT

              WHEN OTHER
                 PERFORM READ-CUSTOMER
           END-EVALUATE

           EXEC CICS RETURN END-EXEC.

       READ-CUSTOMER.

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
               WHERE CUSTOMER_ID = :WS-REQUEST-ID
           END-EXEC

           EVALUATE SQLCODE
              WHEN 0
                 PERFORM UPDATE-CUSTOMER
              WHEN 100
                 MOVE '0100' TO CA-RESULT-CODE
                 MOVE 'CUSTOMER NOT FOUND'
                   TO CA-ERROR-TEXT
              WHEN OTHER
                 PERFORM DB2-ERROR
           END-EVALUATE.

       UPDATE-CUSTOMER.

           EXEC SQL
              UPDATE MBANK.CUSTOMERS
                 SET CUSTOMER_STATUS = :WS-NEW-STATUS
               WHERE CUSTOMER_ID = :WS-REQUEST-ID
                 AND CUSTOMER_STATUS = :WS-CUSTOMER-STATUS
           END-EXEC

           EVALUATE TRUE
              WHEN SQLCODE = 0
               AND SQLERRD(3) = 1
                 MOVE '0000' TO CA-RESULT-CODE
                 MOVE WS-NEW-STATUS
                   TO CA-CUSTOMER-STATUS
                 MOVE WS-CUSTOMER-ID
                   TO CA-CUSTOMER-ID
                 MOVE WS-CUSTOMER-COUNTRY
                   TO CA-COUNTRY
                 MOVE WS-CUSTOMER-NATIONAL-ID
                   TO CA-NATIONAL-ID
                 MOVE WS-FIRST-NAME-TEXT
                   TO CA-FIRST-NAME
                 MOVE WS-LAST-NAME-TEXT
                   TO CA-LAST-NAME
                 MOVE WS-CUSTOMER-DATE-BIRTH
                   TO CA-DATE-BIRTH
                 MOVE WS-CUSTOMER-CREATED-AT
                   TO CA-CREATED-AT

              WHEN SQLCODE = 0
               AND SQLERRD(3) = 0
                 MOVE '9999' TO CA-RESULT-CODE
                 MOVE 'CUSTOMER STATUS CHANGED'
                   TO CA-ERROR-TEXT

              WHEN OTHER
                 PERFORM DB2-ERROR
           END-EVALUATE.

       DB2-ERROR.

           MOVE '9999' TO CA-RESULT-CODE
           MOVE SQLCODE TO WS-SQLCODE-DISPLAY
           MOVE WS-SQLCODE-DISPLAY
             TO CA-SQLCODE-TEXT
           MOVE 'DB2 ERROR' TO CA-ERROR-TEXT.
