# MoniBank Modern — detailed reports and statements (frontend update)

## Installation

This archive contains the complete latest Modern React frontend, including the previous dashboard, account dropdowns and transaction posting updates. It contains no backend, mainframe, Legacy or configuration secrets.

1. Stop Vite.
2. Extract into the existing `MoniBank-Modern` directory, overlaying `monibank-frontend`. Keep your local environment configuration.
3. Keep the **previous updated Java backend** (the version that creates 8-character transaction request references). No Java changes were made in this update.
4. Start Vite from the frontend folder:

```powershell
npm.cmd ci
npm.cmd run dev
```

Open `http://localhost:5174/modern/dashboard`. Daily reports and Statements have dedicated pages.

## Daily reports

- Date input sends the selected date as YYYYMMDD to the existing GET /api/zos/reports/daily endpoint.
- Compare PLN, EUR and USD with clearly labelled posting counts and amounts, report state, batch result, closing time and batch reference.
- Total operations include each completed ledger posting (DP, WD, IN, TR), rather than counting a two-entry transfer as one posting. Transfer amounts are not separately exposed by the DAYRPT report.
- Customer metrics describe the global registry snapshot captured during the batch, not currency-specific customer counts. Consistent values are displayed once; differing snapshots are shown separately.
- Missing values are shown as dashes, not fabricated zeros. A missing report is shown explicitly.
- The complete original JSON is available under an expandable section, including the response envelope and fixed-length COBOL padding. No raw technical field names clutter the main view.
- This page only reads stored reports. It does not trigger batch jobs.

## Account selection and statements

The frontend reads the existing paginated account and customer lists. The interface joins account customer IDs to registry customer IDs, allowing case-insensitive, accent-insensitive search by first name, surname, account ID, IBAN, customer ID and currency. Names may be duplicated, so the operator always chooses the specific account ID. The same search works in the cash and transfer account dropdowns.

Statements read the existing GET /api/zos/accounts/{accountId}/statement endpoint, using an inclusive date range. Inactive accounts remain eligible for historical statements; only active accounts appear in posting selectors. The summary distinguishes opening balance, total credits, total debits and closing balance, and the number of completed credit/debit postings. The summary applies to the whole selected period, not only the current transaction page. The table shows up to ten completed records per page in newest-first order and follows the original timestamp + transaction ID cursor. Complete original JSON is available for inspection on each page.

When the customer registry is unavailable, real account IDs and IBANs remain usable with an explicit warning that names cannot be searched. A failed account-list request does not present a misleading partial directory.

## Posting receipts

The operator-facing labels are plain English. Successful posting receipts distinguish the Java-generated request reference from the actual ledger transaction IDs created by COBOL using Db2 sequences, and display the returned balances and transaction metadata. The previous transaction safeguards remain in place. The expandable result includes original envelope and original z/OS field names.

## Verification

- Vite production build succeeded.
- All 17 automated Node tests passed.
- Browser scenarios using intercepted API fixtures passed: report comparison and empty dates, raw JSON disclosures, searching customer names and inactive accounts, statement summaries and cursor navigation, account selector name search, withdrawals/transfers, read-only and error states.
- The Java backend is byte-for-byte identical to the preceding update, and the mainframe and Legacy remain unchanged. Actual integration with ZD&T must still be verified on the existing local installation. No live posting was performed by these tests.
