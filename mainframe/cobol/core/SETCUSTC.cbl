000100 IDENTIFICATION DIVISION.                                         00010000
000200 PROGRAM-ID. SETCUSTC.                                            00020000
000300 DATA DIVISION.                                                   00030000
000400 WORKING-STORAGE SECTION.                                         00040000
000500     EXEC SQL INCLUDE SQLCA END-EXEC.                             00050000
000600 01 WS-REQUEST-ID       PIC X(13).                                00060000
000700 01 WS-NEW-STATUS       PIC X.                                    00070000
000800 01 WS-SQLCODE-DISPLAY  PIC -ZZZZZZZZ9.                           00080000
000900 01 WS-CUSTOMER-RECORD.                                           00090000
001000    05 WS-CUSTOMER-STATUS      PIC X.                             00100000
001100    05 WS-CUSTOMER-ID          PIC X(13).                         00110000
001200    05 WS-CUSTOMER-COUNTRY     PIC X(2).                          00120000
001300    05 WS-CUSTOMER-NATIONAL-ID PIC X(11).                         00130000
001400    05 WS-CUSTOMER-FIRST-NAME.                                    00140000
001500       49 WS-FIRST-NAME-LEN    PIC S9(4) COMP.                    00150000
001600       49 WS-FIRST-NAME-TEXT   PIC X(30).                         00160000
001700    05 WS-CUSTOMER-LAST-NAME.                                     00170000
001800       49 WS-LAST-NAME-LEN     PIC S9(4) COMP.                    00180000
001900       49 WS-LAST-NAME-TEXT    PIC X(40).                         00190000
002000    05 WS-CUSTOMER-DATE-BIRTH  PIC X(10).                         00200000
002100    05 WS-CUSTOMER-CREATED-AT  PIC X(26).                         00210000
002200 LINKAGE SECTION.                                                 00220000
002300 01 DFHCOMMAREA.                                                  00230000
002400     COPY MBCUSTCA.                                               00240000
002500 PROCEDURE DIVISION.                                              00250000
002600 MAIN-LOGIC.                                                      00260000
002700     IF EIBCALEN NOT = 240                                        00270000
002800        EXEC CICS RETURN END-EXEC                                 00280000
002900     END-IF                                                       00290000
003000     MOVE CA-REQUEST-ID TO WS-REQUEST-ID                          00300000
003100     MOVE CA-CUSTOMER-STATUS TO WS-NEW-STATUS                     00310000
003200     MOVE SPACES TO CA-RESULT-CODE                                00320000
003300                    CA-CUSTOMER-ID                                00330000
003400                    CA-COUNTRY                                    00340000
003500                    CA-NATIONAL-ID                                00350000
003600                    CA-FIRST-NAME                                 00360000
003700                    CA-LAST-NAME                                  00370000
003800                    CA-DATE-BIRTH                                 00380000
003900                    CA-CREATED-AT                                 00390000
004000                    CA-SQLCODE-TEXT                               00400000
004100                    CA-ERROR-TEXT                                 00410000
004200     EVALUATE TRUE                                                00420000
004300        WHEN WS-REQUEST-ID(1:1) NOT = 'C'                         00430000
004400        WHEN WS-REQUEST-ID(2:12) IS NOT NUMERIC                   00440000
004500           MOVE '0004' TO CA-RESULT-CODE                          00450000
004600           MOVE 'INVALID CUSTOMER ID'                             00460000
004700             TO CA-ERROR-TEXT                                     00470000
004800        WHEN WS-NEW-STATUS NOT = 'A'                              00480000
004900         AND WS-NEW-STATUS NOT = 'I'                              00490000
005000           MOVE '0004' TO CA-RESULT-CODE                          00500000
005100           MOVE 'INVALID CUSTOMER STATUS'                         00510000
005200             TO CA-ERROR-TEXT                                     00520000
005300        WHEN OTHER                                                00530000
005400           PERFORM READ-CUSTOMER                                  00540000
005500     END-EVALUATE                                                 00550000
005600     EXEC CICS RETURN END-EXEC.                                   00560000
005700 READ-CUSTOMER.                                                   00570000
005800     EXEC SQL                                                     00580000
005900        SELECT CUSTOMER_STATUS,                                   00590000
006000               CUSTOMER_ID,                                       00600000
006100               CUSTOMER_COUNTRY,                                  00610000
006200               CUSTOMER_NATIONAL_ID,                              00620000
006300               CUSTOMER_FIRST_NAME,                               00630000
006400               CUSTOMER_LAST_NAME,                                00640000
006500               CHAR(CUSTOMER_DATE_BIRTH),                         00650000
006600               CHAR(CUSTOMER_CREATED_AT)                          00660000
006700          INTO :WS-CUSTOMER-STATUS,                               00670000
006800               :WS-CUSTOMER-ID,                                   00680000
006900               :WS-CUSTOMER-COUNTRY,                              00690000
007000               :WS-CUSTOMER-NATIONAL-ID,                          00700000
007100               :WS-CUSTOMER-FIRST-NAME,                           00710000
007200               :WS-CUSTOMER-LAST-NAME,                            00720000
007300               :WS-CUSTOMER-DATE-BIRTH,                           00730000
007400               :WS-CUSTOMER-CREATED-AT                            00740000
007500          FROM MBANK.CUSTOMERS                                    00750000
007600         WHERE CUSTOMER_ID = :WS-REQUEST-ID                       00760000
007700     END-EXEC                                                     00770000
007800     EVALUATE SQLCODE                                             00780000
007900        WHEN 0                                                    00790000
008000           PERFORM UPDATE-CUSTOMER                                00800000
008100        WHEN 100                                                  00810000
008200           MOVE '0100' TO CA-RESULT-CODE                          00820000
008300           MOVE 'CUSTOMER NOT FOUND'                              00830000
008400             TO CA-ERROR-TEXT                                     00840000
008500        WHEN OTHER                                                00850000
008600           PERFORM DB2-ERROR                                      00860000
008700     END-EVALUATE.                                                00870000
008800 UPDATE-CUSTOMER.                                                 00880000
008900     EXEC SQL                                                     00890000
009000        UPDATE MBANK.CUSTOMERS                                    00900000
009100           SET CUSTOMER_STATUS = :WS-NEW-STATUS                   00910000
009200         WHERE CUSTOMER_ID = :WS-REQUEST-ID                       00920000
009300           AND CUSTOMER_STATUS = :WS-CUSTOMER-STATUS              00930000
009400     END-EXEC                                                     00940000
009500     EVALUATE TRUE                                                00950000
009600        WHEN SQLCODE = 0                                          00960000
009700         AND SQLERRD(3) = 1                                       00970000
009800           MOVE '0000' TO CA-RESULT-CODE                          00980000
009900           MOVE WS-NEW-STATUS                                     00990000
010000             TO CA-CUSTOMER-STATUS                                01000000
010100           MOVE WS-CUSTOMER-ID                                    01010000
010200             TO CA-CUSTOMER-ID                                    01020000
010300           MOVE WS-CUSTOMER-COUNTRY                               01030000
010400             TO CA-COUNTRY                                        01040000
010500           MOVE WS-CUSTOMER-NATIONAL-ID                           01050000
010600             TO CA-NATIONAL-ID                                    01060000
010700           MOVE WS-FIRST-NAME-TEXT                                01070000
010800             TO CA-FIRST-NAME                                     01080000
010900           MOVE WS-LAST-NAME-TEXT                                 01090000
011000             TO CA-LAST-NAME                                      01100000
011100           MOVE WS-CUSTOMER-DATE-BIRTH                            01110000
011200             TO CA-DATE-BIRTH                                     01120000
011300           MOVE WS-CUSTOMER-CREATED-AT                            01130000
011400             TO CA-CREATED-AT                                     01140000
011500        WHEN SQLCODE = 0                                          01150000
011600         AND SQLERRD(3) = 0                                       01160000
011700           MOVE '9999' TO CA-RESULT-CODE                          01170000
011800           MOVE 'CUSTOMER STATUS CHANGED'                         01180000
011900             TO CA-ERROR-TEXT                                     01190000
012000        WHEN OTHER                                                01200000
012100           PERFORM DB2-ERROR                                      01210000
012200     END-EVALUATE.                                                01220000
012300 DB2-ERROR.                                                       01230000
012400     MOVE '9999' TO CA-RESULT-CODE                                01240000
012500     MOVE SQLCODE TO WS-SQLCODE-DISPLAY                           01250000
012600     MOVE WS-SQLCODE-DISPLAY                                      01260000
012700       TO CA-SQLCODE-TEXT                                         01270000
012800     MOVE 'DB2 ERROR' TO CA-ERROR-TEXT.                           01280000
