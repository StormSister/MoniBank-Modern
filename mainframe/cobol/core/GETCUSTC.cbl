000100 IDENTIFICATION DIVISION.                                         00010006
000200 PROGRAM-ID. GETCUSTC.                                            00020006
000300 DATA DIVISION.                                                   00030006
000400 WORKING-STORAGE SECTION.                                         00040006
000500     EXEC SQL                                                     00050006
000600         INCLUDE SQLCA                                            00060006
000700     END-EXEC.                                                    00070006
000800 01  WS-REQUEST-ID              PIC X(13).                        00080006
000900 01  WS-SQLCODE-DISPLAY         PIC -ZZZZZZZZ9.                   00090006
001000 01  WS-CUSTOMER-RECORD.                                          00100006
001100     05 WS-CUSTOMER-STATUS      PIC X.                            00110006
001200     05 WS-CUSTOMER-ID          PIC X(13).                        00120006
001300     05 WS-CUSTOMER-COUNTRY     PIC X(2).                         00130006
001400     05 WS-CUSTOMER-NATIONAL-ID PIC X(11).                        00140006
001500     05 WS-CUSTOMER-FIRST-NAME.                                   00150006
001600        49 WS-FIRST-NAME-LEN    PIC S9(4) COMP.                   00160006
001700        49 WS-FIRST-NAME-TEXT   PIC X(30).                        00170006
001800     05 WS-CUSTOMER-LAST-NAME.                                    00180006
001900        49 WS-LAST-NAME-LEN     PIC S9(4) COMP.                   00190006
002000        49 WS-LAST-NAME-TEXT    PIC X(40).                        00200006
002100     05 WS-CUSTOMER-DATE-BIRTH  PIC X(10).                        00210006
002200     05 WS-CUSTOMER-CREATED-AT  PIC X(26).                        00220006
002300 LINKAGE SECTION.                                                 00230006
002400 01  DFHCOMMAREA.                                                 00240006
002500     COPY MBCUSTCA.                                               00250006
002600 PROCEDURE DIVISION.                                              00260008
002700 MAIN-LOGIC.                                                      00270006
002800     IF EIBCALEN NOT = 240                                        00280006
002900         EXEC CICS                                                00290006
003000             RETURN                                               00300006
003100         END-EXEC                                                 00310006
003200     END-IF                                                       00320006
003300     MOVE CA-REQUEST-ID                                           00330006
003400       TO WS-REQUEST-ID                                           00340006
003500     MOVE SPACES                                                  00350006
003600       TO CA-RESULT-CODE                                          00360006
003700          CA-CUSTOMER-STATUS                                      00370006
003800          CA-CUSTOMER-ID                                          00380006
003900          CA-COUNTRY                                              00390006
004000          CA-NATIONAL-ID                                          00400006
004100          CA-FIRST-NAME                                           00410006
004200          CA-LAST-NAME                                            00420006
004300          CA-DATE-BIRTH                                           00430006
004400          CA-CREATED-AT                                           00440006
004500          CA-SQLCODE-TEXT                                         00450006
004600          CA-ERROR-TEXT                                           00460006
004700     IF WS-REQUEST-ID = SPACES                                    00470006
004800         MOVE '0004'                                              00480006
004900           TO CA-RESULT-CODE                                      00490006
005000         MOVE 'CUSTOMER ID REQUIRED'                              00500006
005100           TO CA-ERROR-TEXT                                       00510006
005200     ELSE                                                         00520006
005300         IF WS-REQUEST-ID(1:1) NOT = 'C'                          00530006
005400             MOVE '0004'                                          00540006
005500               TO CA-RESULT-CODE                                  00550006
005600             MOVE 'INVALID CUSTOMER ID'                           00560006
005700               TO CA-ERROR-TEXT                                   00570006
005800         ELSE                                                     00580006
005900             IF WS-REQUEST-ID(2:12) IS NOT NUMERIC                00590006
006000                 MOVE '0004'                                      00600006
006100                   TO CA-RESULT-CODE                              00610006
006200                 MOVE 'INVALID CUSTOMER ID'                       00620006
006300                   TO CA-ERROR-TEXT                               00630006
006400             ELSE                                                 00640006
006500                 EXEC SQL                                         00650006
006600                     SELECT CUSTOMER_STATUS,                      00660006
006700                            CUSTOMER_ID,                          00670006
006800                            CUSTOMER_COUNTRY,                     00680006
006900                            CUSTOMER_NATIONAL_ID,                 00690006
007000                            CUSTOMER_FIRST_NAME,                  00700006
007100                            CUSTOMER_LAST_NAME,                   00710006
007200                            CHAR(CUSTOMER_DATE_BIRTH),            00720006
007300                            CHAR(CUSTOMER_CREATED_AT)             00730006
007400                       INTO :WS-CUSTOMER-STATUS,                  00740006
007500                            :WS-CUSTOMER-ID,                      00750006
007600                            :WS-CUSTOMER-COUNTRY,                 00760006
007700                            :WS-CUSTOMER-NATIONAL-ID,             00770006
007800                            :WS-CUSTOMER-FIRST-NAME,              00780006
007900                            :WS-CUSTOMER-LAST-NAME,               00790006
008000                            :WS-CUSTOMER-DATE-BIRTH,              00800006
008100                            :WS-CUSTOMER-CREATED-AT               00810006
008200                       FROM MBANK.CUSTOMERS                       00820006
008300                      WHERE CUSTOMER_ID =                         00830006
008400                            :WS-REQUEST-ID                        00840006
008500                 END-EXEC                                         00850006
008600                 EVALUATE SQLCODE                                 00860006
008700                     WHEN 0                                       00870006
008800                         MOVE '0000'                              00880006
008900                           TO CA-RESULT-CODE                      00890006
009000                         MOVE WS-CUSTOMER-STATUS                  00900006
009100                           TO CA-CUSTOMER-STATUS                  00910006
009200                         MOVE WS-CUSTOMER-ID                      00920006
009300                          TO CA-CUSTOMER-ID                       00930006
009400                         MOVE WS-CUSTOMER-COUNTRY                 00940006
009500                           TO CA-COUNTRY                          00950006
009600                         MOVE WS-CUSTOMER-NATIONAL-ID             00960006
009700                           TO CA-NATIONAL-ID                      00970006
009800                         MOVE WS-FIRST-NAME-TEXT                  00980006
009900                           TO CA-FIRST-NAME                       00990006
010000                       MOVE WS-LAST-NAME-TEXT                     01000006
010100                           TO CA-LAST-NAME                        01010006
010200                         MOVE WS-CUSTOMER-DATE-BIRTH              01020006
010300                           TO CA-DATE-BIRTH                       01030006
010400                         MOVE WS-CUSTOMER-CREATED-AT              01040006
010500                           TO CA-CREATED-AT                       01050006
010600                     WHEN 100                                     01060006
010700                         MOVE '0100'                              01070006
010800                           TO CA-RESULT-CODE                      01080006
010900                         MOVE 'CUSTOMER NOT FOUND'                01090006
011000                           TO CA-ERROR-TEXT                       01100006
011100                     WHEN OTHER                                   01110006
011200                         MOVE '9999'                              01120006
011300                           TO CA-RESULT-CODE                      01130006
011400                         MOVE SQLCODE                             01140006
011500                           TO WS-SQLCODE-DISPLAY                  01150006
011600                         MOVE WS-SQLCODE-DISPLAY                  01160006
011700                           TO CA-SQLCODE-TEXT                     01170006
011800                         MOVE 'DB2 ERROR'                         01180006
011900                           TO CA-ERROR-TEXT                       01190006
012000                 END-EVALUATE                                     01200006
012100             END-IF                                               01210006
012200         END-IF                                                   01220006
012300     END-IF                                                       01230006
012400     EXEC CICS                                                    01240006
012500         RETURN                                                   01250006
012600     END-EXEC.                                                    01260006
