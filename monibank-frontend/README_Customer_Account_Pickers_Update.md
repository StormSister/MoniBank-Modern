# Operator customer/account selection update — 16 December 2026

Apply this overlay to the standalone MoniBank-Modern repository after the operator-form refinement update. It replaces only the files listed in the ZIP.

## Changes

- Accounts → Open account (POST /accounts): the customer ID text input is now a searchable customer combobox. The active customer directory is fetched from the existing GET /api/zos/customers endpoint across all pages. Search by full name, surname or customer ID; selection supplies the original AA_CUSTOMER_ID. Country and status are presented without account balance fields.
- Cards → Issue card (POST /cards): the account ID text input is now a searchable account combobox populated from GET /api/zos/accounts, joined to customer names from GET /api/zos/customers. Only active accounts are offered. The selected ID supplies CA_ACCOUNT_ID; the existing API payload and card fields are unchanged.
- Availability/refresh and error feedback appear for both operations. Submit is disabled until a valid eligible directory record has been selected, including if a refreshed list invalidates the previously selected record. The existing server write gate remains enforced.
- The active-only filters match the status checks in the available ADDACCTC and ADDCARDC COBOL source snapshots. The actual live mainframe retains its own authorization and validation.

## Validation

20 existing and new Node unit tests passed, including customer pagination, active-customer and active-account selection, name/ID search with diacritic normalization, and directory error handling. Vite production build and SSR smoke checks passed. The browser runtime is unavailable in this execution environment; interactive behavior and live create-account/card calls still require verification on the user's authorized test system. No backend, deployment file, COBOL source or live data was modified.

## Update

Extract at the MoniBank-Modern repository root. Check local changes, run the tests and build, commit only the listed files and push. Wait for the green GitHub Actions workflow, then pull and recreate the Modern containers on VPS if automatic deployment has not yet been configured.
