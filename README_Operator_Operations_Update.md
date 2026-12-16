# MoniBank Modern — operator operations update (16 December 2026)

This update includes the previous Modern dashboard improvements plus searchable account dropdowns and server-owned request references. It changes only the standalone Modern frontend and Java gateway. Legacy, COBOL, BMS, z/OS Connect Swagger, RACF, CICS, Db2 and JCL are unchanged.

## Install locally

1. Stop Vite and Spring Boot.
2. Extract this archive into the existing `MoniBank-Modern` root, allowing the two module directories to overlay the existing source. Do not remove the root project or the mainframe directory.
3. Preserve actual `.env` files, IntelliJ run configuration, existing MBKAPI credentials, TLS truststore and other local secrets. None are packaged.
4. Restart the **updated Java backend** first, using the existing working IntelliJ configuration (port 8081, TLS truststore, service account, integration enabled). For read-only testing, keep writes disabled. The two modules must be updated together because transaction request IDs are now server-owned.
5. In PowerShell, from the frontend directory:

```powershell
npm.cmd ci
npm.cmd run dev
```

Open `http://localhost:5174/modern/dashboard`. Use Transactions and Transfers in the sidebar.

## Account selection

- The operator selects an active account from `GET /api/zos/accounts`.
- All pages are followed via LISTACC's `MA_NEXT_ID` cursor and `MA_HAS_MORE` flag. Blank padded records and inactive accounts are excluded. Both the Swagger array and the observed COBOL-group response shape are supported. A pagination error blocks the entire selector rather than showing a misleading partial list.
- Search by account ID, IBAN, customer ID, or currency. There is no preselected account.
- Transfer destinations must be different from the source and use the same currency. This matches the business validation implemented by POSTTRFC. The destination resets when no longer eligible.
- No balance figures are invented; the checked-in LISTACC Swagger does not expose balance/overdraft/blocked fields even if a newer COBOL snapshot populates them.
- `writesEnabled` continues to guard posting. Db2/CICS are the authoritative state and still validate transactions.

## Request reference versus ledger transaction ID

| Layer | Responsibility |
| --- | --- |
| React | Sends operator choices: account(s), operation, amount, optional detail. Never generates or accepts a mainframe request ID. |
| Spring Boot | Generates an 8-character uppercase alphanumeric request reference with Java `SecureRandom` and adds it to the original request envelope. Also defaults the required cash desk source field to `CASHDESK00001`. This is a channel reference, not an operator login. |
| z/OS Connect | Passes through the existing Swagger-defined request and response. |
| CICS/COBOL | POSTTXNC or POSTTRFC checks the account, amount, currency and duplicate request reference. |
| Db2 | `MBANK.TRANSACTION_SEQ` supplies the sequence from which COBOL constructs the final ledger transaction ID(s). |

POSTTXNC returns `CA_TXN_ID`; POSTTRFC returns `TF_DEBIT_TXN_ID` and `TF_CREDIT_TXN_ID`. A successful operation displays the real ID(s) and clears the amount so the next posting must be deliberate. The checked-in z/OS Connect API contract itself is unchanged.

Example **browser-to-Spring** cash request:

```json
{"MBTXNCA":{"CA_ACCOUNT_ID":"A000000000001","CA_TXN_TYPE":"DP","CA_TXN_AMOUNT":12.34,"CA_TXN_DETAIL":"DEMO"}}
```

Spring adds `CA_REQUEST_ID` and `CA_TXN_SOURCE_ID`, then validates the complete body before calling z/OS Connect. The transfer operation similarly receives `TF_REQUEST_ID` from Spring. Clients calling Spring must omit the request ID fields; legacy Modern browser versions that send them must be updated. Direct callers of z/OS Connect still use its unchanged original API contract.

### Retry and accounting limitations

A new Spring POST gets a new reference; random references are not guaranteed globally unique. Db2/COBOL duplicate checking remains the final safeguard. This update does **not** implement a durable API idempotency journal shared across requests, browser reloads or backend restarts. On an uncertain transport failure or duplicate response, the frontend stops the current form from posting again and asks the operator to check transaction history first. A new HTTP POST is not a safe automatic retry. Errors returned by the gateway after generating a reference include that reference when available, for reconciliation. The operators must verify actual ledger state before submitting a fresh operation. Do not enable public writes until appropriate authorization and durable idempotency are in place.

## Local verification and remaining checks

- Frontend production build: passed.
- Node tests: 12 passed (dashboard + account parsing, pagination, status and currency tests).
- Browser test using intercepted API fixtures: passed for multi-page dropdowns, active status, currency filtering, withdrawal and transfer payloads without request IDs, receipt and amount reset, error guard and read-only state.
- Java JUnit tests for server-generated references, unchanged original envelope, cash source default, existing Swagger validation and rejection of manually supplied references are included. The execution environment could not download Maven, so backend build/test must be run on the Windows development machine.

```powershell
cd C:\Users\momika\Desktop\MoniBank-Modern\monibank-backend
.\mvnw.cmd test
```

Then run the backend as before. Use the existing demonstration accounts and perform an authorized small demo deposit/withdrawal and same-currency transfer only after read-only validation. Verify actual returned ledger transaction IDs and balances against the mainframe. No live financial postings were made during this update.
