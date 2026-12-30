-- MoniBank Modern | Db2 12 for z/OS | fresh installation only
-- Column definitions from the deployed catalog.
-- Unicode is inherited from the explicit Unicode table spaces.
-- Keys are added after their enforcing indexes in the next script.

CREATE TABLE MBANK.CUSTOMERS (
    CUSTOMER_STATUS          CHAR(1)         NOT NULL WITH DEFAULT 'A',
    CUSTOMER_ID              CHAR(13)        NOT NULL,
    CUSTOMER_COUNTRY         CHAR(2)         NOT NULL,
    CUSTOMER_NATIONAL_ID     CHAR(11)        NOT NULL,
    CUSTOMER_FIRST_NAME      VARCHAR(30)     NOT NULL,
    CUSTOMER_LAST_NAME       VARCHAR(40)     NOT NULL,
    CUSTOMER_DATE_BIRTH      DATE            NOT NULL,
    CUSTOMER_CREATED_AT      TIMESTAMP(6)    NOT NULL
) IN MBANK.CUSTTS;

CREATE TABLE MBANK.ACCOUNTS (
    ACCOUNT_STATUS           CHAR(1)         NOT NULL WITH DEFAULT 'A',
    ACCOUNT_ID               CHAR(13)        NOT NULL,
    ACCOUNT_CUSTOMER_ID      CHAR(13)        NOT NULL,
    ACCOUNT_IBAN             CHAR(34)        NOT NULL,
    ACCOUNT_TYPE             CHAR(2)         NOT NULL,
    ACCOUNT_CURRENCY         CHAR(3)         NOT NULL,
    ACCOUNT_BALANCE          DECIMAL(15,2)   NOT NULL,
    ACCOUNT_OVERDRAFT        DECIMAL(15,2)   NOT NULL,
    ACCOUNT_BLOCKED          DECIMAL(15,2)   NOT NULL,
    ACCOUNT_CREATED_AT       TIMESTAMP(6)    NOT NULL,
    ACCOUNT_UPDATED_AT       TIMESTAMP(6)    NOT NULL
) IN MBANK.ACCTTS;

CREATE TABLE MBANK.CARDS (
    CARD_STATUS              CHAR(1)         NOT NULL,
    CARD_ID                  CHAR(13)        NOT NULL,
    CARD_ACCOUNT_ID          CHAR(13)        NOT NULL,
    CARD_CUSTOMER_ID         CHAR(13)        NOT NULL,
    CARD_NUMBER              CHAR(16)        NOT NULL,
    CARD_TYPE                CHAR(1)         NOT NULL,
    CARD_NETWORK             CHAR(2)         NOT NULL,
    CARD_EXPIRY              CHAR(6)         NOT NULL,
    CARD_DAILY_LIMIT         DECIMAL(15,2)   NOT NULL,
    CARD_DAILY_SPENT         DECIMAL(15,2)   NOT NULL,
    CARD_SPENT_DATE          DATE            NOT NULL,
    CARD_CREATED_AT          TIMESTAMP(6)    NOT NULL,
    CARD_UPDATED_AT          TIMESTAMP(6)    NOT NULL
) IN MBANK.CARDTS;

CREATE TABLE MBANK.TRANSACTIONS (
    TXN_STATUS               CHAR(1)         NOT NULL,
    TXN_ACCOUNT_ID           CHAR(13)        NOT NULL,
    TXN_ID                   CHAR(13)        NOT NULL,
    TXN_DIRECTION            CHAR(1)         NOT NULL,
    TXN_TYPE                 CHAR(2)         NOT NULL,
    TXN_CURRENCY             CHAR(3)         NOT NULL,
    TXN_AMOUNT               DECIMAL(15,2)   NOT NULL,
    TXN_BALANCE_AFTER        DECIMAL(15,2)   NOT NULL,
    TXN_DETAIL               CHAR(34)        NOT NULL,
    TXN_SOURCE_ID            CHAR(13)        NOT NULL,
    TXN_REQUEST_ID           CHAR(8)         NOT NULL,
    TXN_CREATED_AT           TIMESTAMP(6)    NOT NULL
) IN MBANK.TXNTS;

CREATE TABLE MBANK.DAILY_REPORTS (
    RPT_STATE                CHAR(1)         NOT NULL,
    RPT_BUSINESS_DATE        DATE            NOT NULL,
    RPT_CURRENCY             CHAR(3)         NOT NULL,
    RPT_OPERATION_COUNT      INTEGER         NOT NULL,
    RPT_DEPOSIT_COUNT        INTEGER         NOT NULL,
    RPT_WITHDRAWAL_COUNT     INTEGER         NOT NULL,
    RPT_INTEREST_COUNT       INTEGER         NOT NULL,
    RPT_CUSTOMER_COUNT       INTEGER         NOT NULL,
    RPT_ACTIVE_COUNT         INTEGER         NOT NULL,
    RPT_INACTIVE_COUNT       INTEGER         NOT NULL,
    RPT_NEW_COUNT            INTEGER         NOT NULL,
    RPT_DEPOSIT_AMOUNT       DECIMAL(15,2)   NOT NULL,
    RPT_WITHDRAWAL_AMOUNT    DECIMAL(15,2)   NOT NULL,
    RPT_INTEREST_AMOUNT      DECIMAL(15,2)   NOT NULL,
    RPT_REQUEST_ID           CHAR(8)         NOT NULL,
    RPT_CLOSED_AT            TIMESTAMP(6)    NOT NULL,
    RPT_RESULT_CODE          CHAR(12)        NOT NULL
) IN MBANK.RPTTS;

CREATE TABLE MBANK.INTEREST_STATE (
    ACCOUNT_ID               CHAR(13)        NOT NULL,
    STATE_CURRENCY           CHAR(3)         NOT NULL,
    LAST_ACCRUAL_DATE        DATE            NOT NULL,
    CARRY_AMOUNT             DECIMAL(25,12)  NOT NULL WITH DEFAULT 0
) IN MBANK.INTSTTS;

COMMIT;
