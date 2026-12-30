000100 IDENTIFICATION DIVISION.                                         00010000
000200 PROGRAM-ID. GETCUSUI.                                            00020000
000300 DATA DIVISION.                                                   00030000
000400 WORKING-STORAGE SECTION.                                         00040000
000500 01  WS-RESP                 PIC S9(8) COMP VALUE 0.              00050000
000600 01  WS-RESP2                PIC S9(8) COMP VALUE 0.              00060000
000700 01  WS-CA-LENGTH            PIC S9(4) COMP VALUE 240.            00070000
000800 01  WS-UI-STATE             PIC X VALUE '1'.                     00080000
000810 01  WS-INPUT-LENGTH          PIC S9(4) COMP VALUE 0.             00081003
000820 01  WS-INPUT-ID              PIC X(13).                          00082003
000900 01  WS-CORE-CA.                                                  00090000
001000     COPY MBCUSTCA.                                               00100000
001100     COPY MBMAPS.                                                 00110001
001110     COPY DFHAID.                                                 00111004
001200 LINKAGE SECTION.                                                 00120000
001300 01  DFHCOMMAREA             PIC X.                               00130000
001400 PROCEDURE DIVISION.                                              00140000
001500 MAIN-LOGIC.                                                      00150000
001600     IF EIBCALEN = 0                                              00160000
001700         MOVE LOW-VALUES TO GETCUSMO                              00170000
001800         MOVE 'ENTER CUSTOMER ID'                                 00180000
001900           TO MSGO                                                00190000
002000         EXEC CICS                                                00200000
002100             SEND MAP('GETCUSM')                                  00210000
002200             MAPSET('MBMAPS')                                     00220000
002300             FROM(GETCUSMO)                                       00230000
002400             ERASE                                                00240000
002500             FREEKB                                               00250000
002600             RESP(WS-RESP)                                        00260000
002700             RESP2(WS-RESP2)                                      00270000
002800         END-EXEC                                                 00280000
002900         EXEC CICS                                                00290000
003000             RETURN                                               00300000
003100             TRANSID('MBC1')                                      00310000
003200             COMMAREA(WS-UI-STATE)                                00320000
003300             LENGTH(1)                                            00330000
003400         END-EXEC                                                 00340000
003500     END-IF                                                       00350000
003600     MOVE LOW-VALUES TO GETCUSMI                                  00360000
003700     MOVE 0 TO WS-RESP WS-RESP2                                   00370000
003800     EXEC CICS                                                    00380000
003900         RECEIVE MAP('GETCUSM')                                   00390000
004000         MAPSET('MBMAPS')                                         00400000
004100         INTO(GETCUSMI)                                           00410000
004200         RESP(WS-RESP)                                            00420000
004300         RESP2(WS-RESP2)                                          00430000
004400     END-EXEC                                                     00440000
004410     IF EIBAID = DFHPF3                                           00441006
004420         EXEC CICS                                                00442006
004421             SEND CONTROL                                         00442106
004422             FREEKB                                               00442206
004423             ERASE                                                00442306
004424         END-EXEC                                                 00442406
004425         EXEC CICS                                                00442506
004426             RETURN                                               00442606
004427             TRANSID('MB00')                                      00442706
004428             IMMEDIATE                                            00442806
004429         END-EXEC                                                 00442906
004430     END-IF                                                       00443006
004431     MOVE CUSTIDL TO WS-INPUT-LENGTH                              00443105
004440     MOVE CUSTIDI TO WS-INPUT-ID                                  00444003
004500     MOVE LOW-VALUES TO GETCUSMO                                  00450003
004600     IF WS-RESP = DFHRESP(MAPFAIL)                                00460000
004700         MOVE 'CUSTOMER ID REQUIRED'                              00470000
004800           TO MSGO                                                00480000
004900     ELSE                                                         00490000
005000         IF WS-RESP NOT = DFHRESP(NORMAL)                         00500000
005100             MOVE 'BMS RECEIVE ERROR'                             00510000
005200               TO MSGO                                            00520000
005300         ELSE                                                     00530000
005400             IF WS-INPUT-LENGTH < 13                              00540003
005500                 MOVE 'CUSTOMER ID REQUIRED'                      00550000
005600                   TO MSGO                                        00560000
005700             ELSE                                                 00570000
005800                 MOVE SPACES TO WS-CORE-CA                        00580000
005900                 MOVE WS-INPUT-ID                                 00590003
006000                   TO CA-REQUEST-ID                               00600000
006100                 MOVE LENGTH OF WS-CORE-CA                        00610000
006200                   TO WS-CA-LENGTH                                00620000
006300                 MOVE 0 TO WS-RESP WS-RESP2                       00630000
006400                 EXEC CICS                                        00640000
006500                     LINK                                         00650000
006600                     PROGRAM('GETCUSTC')                          00660000
006700                     COMMAREA(WS-CORE-CA)                         00670000
006800                     LENGTH(WS-CA-LENGTH)                         00680000
006900                     RESP(WS-RESP)                                00690000
007000                     RESP2(WS-RESP2)                              00700000
007100                 END-EXEC                                         00710000
007200               IF WS-RESP NOT = DFHRESP(NORMAL)                   00720000
007300                     MOVE 'CICS LINK ERROR'                       00730000
007400                       TO MSGO                                    00740002
007500                 ELSE                                             00750000
007600                     EVALUATE CA-RESULT-CODE                      00760000
007700                         WHEN '0000'                              00770000
007800                             MOVE CA-CUSTOMER-ID                  00780000
007900                               TO CUSTIDO                         00790000
008000                             MOVE CA-CUSTOMER-STATUS              00800000
008100                               TO STATO                           00810000
008200                             MOVE CA-COUNTRY                      00820000
008300                               TO CNTRYO                          00830000
008400                             MOVE CA-FIRST-NAME                   00840000
008500                               TO FNAMEO                          00850000
008600                             MOVE CA-LAST-NAME                    00860000
008700                               TO LNAMEO                          00870000
008800                             MOVE CA-DATE-BIRTH                   00880000
008900                               TO DOBO                            00890000
009000                             MOVE 'CUSTOMER FOUND'                00900000
009100                               TO MSGO                            00910000
009200                         WHEN '0100'                              00920000
009300                             MOVE 'CUSTOMER NOT FOUND'            00930000
009400                               TO MSGO                            00940000
009500                        WHEN OTHER                                00950000
009600                             MOVE CA-ERROR-TEXT                   00960000
009700                               TO MSGO                            00970000
009800                     END-EVALUATE                                 00980000
009900                 END-IF                                           00990000
010000             END-IF                                               01000000
010100         END-IF                                                   01010000
010200     END-IF                                                       01020000
010300     EXEC CICS                                                    01030000
010400         SEND MAP('GETCUSM')                                      01040000
010500         MAPSET('MBMAPS')                                         01050000
010600         FROM(GETCUSMO)                                           01060000
010700         ERASE                                                    01070000
010800         FREEKB                                                   01080000
010900         RESP(WS-RESP)                                            01090000
011000         RESP2(WS-RESP2)                                          01100000
011100     END-EXEC                                                     01110000
011200     EXEC CICS                                                    01120000
011300         RETURN                                                   01130000
011400         TRANSID('MBC1')                                          01140000
011500         COMMAREA(WS-UI-STATE)                                    01150000
011600         LENGTH(1)                                                01160000
011700     END-EXEC.                                                    01170000
