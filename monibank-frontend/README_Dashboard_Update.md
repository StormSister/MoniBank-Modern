# MoniBank Modern — frontend dashboard update (16 December 2026)

This frontend-only update preserves the standalone Modern application's existing navigation, original MoniBank branding and Legacy-inspired Lucide icons. No backend, CICS, COBOL, Db2, RACF or Legacy files have changed.

## Install on the existing local project

Stop the Vite frontend with Ctrl+C. Extract the archive at the existing `MoniBank-Modern` project root so `monibank-frontend/src` overlays the existing frontend source. Keep private `.env` files and the backend's IntelliJ run configuration and truststore unchanged. The archive intentionally excludes `node_modules`, build output, actual environment files, truststores, certificates and credentials.

If dependencies are already installed, start the frontend as before in PowerShell:

```powershell
cd C:\Users\momika\Desktop\MoniBank-Modern\monibank-frontend
npm.cmd run dev
```

If required, first run `npm.cmd ci`. Then open `http://localhost:5174/modern/dashboard`. Spring Boot must already be running on port 8081 with `MONIBANK_ZOS_ENABLED=true`. Keep the Java write flag false for read-only verification.

## Data contract

- `GET /api/zos/transactions`: the saved LISTTXNA program sorts by timestamp and transaction ID descending, returning at most ten records in its first page. The dashboard renders at most five returned records and uses `AT_RETURNED_COUNT` to ignore unused COBOL slots. It does not retrieve the full ledger or follow subsequent transaction pages. A visible-tab automatic refresh occurs once every 60 seconds; manual refresh is also available.
- `GET /api/zos/reports/daily?date=YYYYMMDD`: displays the separate PLN, EUR and USD report rows (default previous local calendar day; date can be changed). The five-row report page currently accommodates all three currencies. The code only follows a valid report cursor if needed; it caps pagination and rejects repeated cursors. No currency conversion or fabricated figures. `DR_OP_COUNT` is completed ledger postings, including transfer postings, not a count of unique transfer requests.
- Customer counts from DAYRPT are global snapshots recorded by the batch and repeated in each currency report. The dashboard displays those counts once when consistent, never adds them together. The new-customer count is for the selected business date. Active/inactive counts are snapshots at report generation, not guaranteed historical as-of counts.
- API HTTP success alone does not establish a successful COBOL result. Non-0000 result codes and SQL errors are presented independently for each section. Empty report rows are shown as missing, not as zero. Last successful transaction/report results remain visible with a warning if a refresh fails. If integration is disabled, no upstream dashboard reads are attempted.

## Local verification performed

- `npm ci` and `npm run build`: passed.
- `node --test tests/dashboard-data.test.mjs`: all eight tests passed. Tests include raw/wrapped COBOL arrays, count/padding, mainframe business errors, reports and cursor/date handling, global customer counts, and Db2 timestamps.
- Desktop (1440px) and mobile (390px) browser regression with intercepted **synthetic test responses**: passed. Confirmed five transactions, three currency report cards, date change to empty report, no write calls, refresh failure handling and disabled-integration behavior. Source contains no production mock fallback.
- Verified all 83 existing mainframe and backend files in the prior standalone package were unchanged. Live ADCD verification of the new dashboard must be done from the user's connected workstation; no live mainframe credentials or endpoint calls were made from the test workspace.
