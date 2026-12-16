# MoniBank Modern — operator form refinement (16 December 2026)

This frontend-only overlay responds to the first VPS UI review. Apply it at the **root of the standalone MoniBank-Modern repository**, replacing only the five source/test files in this archive and adding this README. Do not copy the full earlier project over the current Git working tree.

## Change summary

- The repeated gold operation-selection buttons have been replaced by a single subordinate native action dropdown in multi-operation panels (Customers, Accounts, Cards, Transactions). The selected operation has one primary submit action. The Transfers page, which has only one operation, has no redundant selector.
- Transfer source and destination account blocks are aligned side by side at desktop width and stack at smaller widths. Amount and optional description form a separate row.
- A single searchable account combobox is used for each account selection. It supports account name, ID, IBAN, customer ID and currency; keyboard navigation and selection; selected-account summaries; and clear selection. This shared component also improves cash postings and statements. Destination filtering still excludes the source account and requires the same currency; the directory contains only active accounts for postings.
- Accounts lists have explicit Current balance, Overdraft limit and Blocked funds columns. Account picker summaries use the actual returned current balance **only** when present. Missing amounts display a dash or "Not returned"; numeric zero is shown as a real zero. The repository's saved LISTACC Swagger does not include these nested amount fields, although the source snapshot's MBLACCCA copybook and LISTACC contain them. If the deployed endpoint omits these fields, the z/OS Connect service/API mapping must be reviewed against the current ADCD copybook; no fake balance or inference from a statement is used.
- Writes-disabled status is clearly explained beside the corresponding operation form. All existing write gates, validation, generated request-ID semantics and transfer result handling remain in place.
- Technical method/path and posting-ID explanations are now in a collapsible Technical details section. The awkward Swagger disclaimer is removed from the operator interface. Raw responses remain available when returned.
- Dark input autofill styling avoids a bright white browser-autofilled field. Several registry and form labels have been clarified.

## Validation

- 18 Node unit tests passed (including optional balances, explicit zero and negative balances).
- Vite production build passed.
- Vite server-side render smoke checks passed for Customers, Accounts, Cards, Transactions and Transfers: only one submit button, read-only message, no Swagger disclaimer, action selector only where applicable, plus the single-input account picker and zero-balance rendering.
- A browser-interaction test fixture was prepared but could not be executed: the current execution environment has a Chromium launcher but its runtime binary is missing. Actual layout, keyboard/focus behavior and the live transfer flow must be checked on the user's computer. No live posting was performed by the assistant. The production backend, Docker config and credentials were not modified.

## Local check and deployment

From the repository root in PowerShell, after extracting this overlay:

```powershell
cd monibank-frontend
node --test tests/*.test.mjs
npm.cmd run build
npm.cmd run dev
```

Open the development app connected to the locally running backend. Verify Accounts, Transfers, Customers, Cards, Transactions and Statements. For Transfers, verify no self-transfer, matching currency, invalid/missing amount, disabled writes, result and receipt when writes are enabled in an authorized test environment. Confirm both mouse and keyboard selection.

```powershell
cd ..
git status
git add monibank-frontend/src/modern/AccountSelector.jsx monibank-frontend/src/modern/ModernResourcePage.jsx monibank-frontend/src/modern/accountOptions.js monibank-frontend/src/styles/index.css monibank-frontend/tests/account-options.test.mjs monibank-frontend/README_Operator_Form_Polish_Update.md
git diff --cached --stat
git commit -m "Refine Modern operator forms and account balance display"
git push origin main
```

Wait for the complete green GitHub Actions workflow. On VPS, from the Modern project directory:

```bash
cd /srv/monibank-modern
docker-compose -p monibank-modern -f compose.prod.yml pull
docker-compose -p monibank-modern -f compose.prod.yml up -d
docker-compose -p monibank-modern -f compose.prod.yml ps
```

The current deployment intentionally enforces `MONIBANK_ZOS_WRITES_ENABLED: "false"` in `compose.prod.yml`. Do **not** change this through a frontend flag. Before enabling writes, confirm the intended operator access policy and that the isolated training environment contains only synthetic data. Verify anonymous API requests are blocked if using Nginx Basic Auth, and authenticated reads succeed; do not enable anonymous writes. Change the backend's Compose variable only for an authorized test, recreate just the Modern backend, verify status, and test a small permitted posting and its ledger receipt. Restore read-only mode if there is any uncertainty. No permission changes to RACF, Db2, or CICS are required by this frontend update itself.
