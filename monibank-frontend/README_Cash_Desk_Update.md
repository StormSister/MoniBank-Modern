# Dedicated Cash Desk — 16 December 2026

This frontend-only update separates cash posting and transaction history into two pages. Extract at the root of your standalone MoniBank-Modern Git checkout.

- Sidebar: Cash Desk with Banknote icon at /modern/cash-desk.
- Dashboard Cash Desk shortcut points to the new route.
- Transactions: keeps the existing cross-account ledger and read-only account transaction lookup. A Cash Desk button in the header navigates to the new dedicated page.
- Cash Desk: existing POST /api/zos/transactions operation with Deposit / Withdrawal selection, active-account picker, currency, amount, description, configured write gate, receipt and original JSON.
- Java still generates request IDs. Mainframe contract, service account, Docker configuration and live data remain unchanged.
- Includes the preceding operator-form and customer/account picker source updates to avoid incompatible frontend versions.

## Important: preserve local App.jsx changes

The ZIP includes a narrow Git patch rather than overwriting App.jsx, because the user's live project has separate production URL and header changes. In PowerShell, from the repository root, execute:

```powershell
git apply --check .\cash-desk-navigation.patch
git apply .\cash-desk-navigation.patch
```

If the check reports a conflict, do not overwrite App.jsx or force it; add Banknote to the lucide-react import and add the Cash Desk link after Cards, or reconcile the conflict. The production Legacy link and other header settings are preserved by the narrow patch.

Run:

```powershell
cd monibank-frontend
node --test tests/*.test.mjs
npm.cmd run build
cd ..
git status
git add monibank-frontend
git diff --cached --stat
git commit -m "Separate Cash Desk from transaction history"
git push origin main
```

After green GitHub Actions, pull/apply the frontend image on the VPS (only the Modern stack; never stop Legacy).

## Validation

20 Node unit tests and Vite production build passed. SSR smoke tests verified the new route, navigation, cash posting form, read-only gate and link from Transactions, which no longer renders a posting form. The narrow App.jsx patch was tested against a simulated production URL and header label. Browser interaction and real deposit/withdrawal have not been tested in this execution environment. Do not treat successful build as a live posting test.
