# MoniBank Modern
Standalone educational bank operator UI for IBM z/OS. Originally designed and developed by Monika Gudalewska.

This project is independent of MoniBank Legacy (Hercules/MVS/KICKS). It was extracted from the provided local source snapshot and the previously prepared Modern integration draft. It is an initial standalone integration candidate, not an already deployed or end-to-end-tested application.

## Architecture

```text
React/Vite (127.0.0.1:5174)
      | same-origin /api proxy
Spring Boot / Java 21 (127.0.0.1:8081)
      | HTTPS, dedicated RACF technical identity
z/OS Connect EE
      | CICS IPIC
CICS business COBOL + Db2
```

3270 terminal operators continue to use CICS/BMS on z/OS independently of both web apps. Legacy is not a dependency, and its GitHub repository and live deployment have not been changed.

## Layout

- `monibank-backend/`: independent Spring Boot project, z/OS proxy, Swagger and Java contract tests.
- `monibank-frontend/`: independent React project, existing MoniBank visual identity, Modern operator pages, external Legacy link.
- `mainframe/source-snapshot/`: 63 existing COBOL/BMS/copybook source artifacts copied byte-for-byte from the uploaded local archive. They are NOT the current authoritative deployed ADCD source.
- `mainframe/jcl/`, `db2/`, `cics/`, `racf/`, `zos-connect/`, `uss/`: clearly marked placeholders for the verified ADCD exports; no commands or definitions have been invented.
- `tools/verify_modern_contract.py`: offline validation of the 16 implemented REST operations.

## Start locally on Windows

Requirements: Java 21, Maven Wrapper network access for the first build, Node.js compatible with the supplied Vite version (prefer Node 24), npm.

Backend (PowerShell):

```powershell
cd monibank-backend
.\mvnw.cmd test
.\mvnw.cmd spring-boot:run
```

Frontend (another PowerShell):

```powershell
cd monibank-frontend
npm ci
npm run dev
```

Open http://localhost:5174. Legacy may continue to run on its existing ports 5173 / 8080. No Legacy configuration or services are required here.

The first run starts the Modern backend **without connecting to ADCD**, because integration and writes are disabled by default. Check http://localhost:8081/api/modern/status. The configuration status endpoint does not claim that z/OS Connect is online; only actual requests establish connectivity.

### Enable read-only integration after creating the technical identity

Set these variables in the backend process environment or IntelliJ run configuration, not in code or a frontend environment file. A `.env` file is not automatically loaded by Spring Boot.

```powershell
$env:MONIBANK_ZOS_ENABLED = 'true'
$env:MONIBANK_ZOS_WRITES_ENABLED = 'false'
$env:MONIBANK_ZOS_CONNECT_URL = 'https://YOUR_AUTHORIZED_HOST:9443/monibank/v1'
$env:MONIBANK_ZOS_USERNAME = 'YOUR_RESTRICTED_RACF_ID'
# Supply MONIBANK_ZOS_PASSWORD securely in the local run configuration.
.\mvnw.cmd spring-boot:run
```

The proxy will refuse an enabled integration using ADCDMST or IBMUSER. Use a dedicated least-privilege RACF account. Configure the JVM to trust the issuer of the z/OS Connect certificate; do not disable certificate/hostname checks. Only the public CA certificate is needed, never the server private key.

First test a read-only request with the technical account:

```powershell
Invoke-RestMethod http://localhost:8081/api/zos/customers
```

Before enabling writes, verify the live swagger/COBOL validation, mapping, result codes, authorization, read-only vs write access, idempotency, demo data, and batch outputs. The expected REST endpoint fields follow the saved November Swagger, not a fresh live export.

Set MONIBANK_ZOS_WRITES_ENABLED=true only in a controlled local test; it is not an authorization system for website visitors. There is intentionally no public operator login yet, consistent with the existing operator-oriented application. Both default listeners are local-only. **Do not expose an unauthenticated operator API (including read endpoints) or change its bind address for public deployment before implementing an access-control boundary and verifying the demo data.** The current standalone project is deliberately not equipped with an automatic deployment workflow. Configure protected deployment separately.

### Link to Legacy

The sidebar uses the external URL from `VITE_LEGACY_URL` (default http://localhost:5173). Set it to the real Legacy site only when deploying. The reciprocal link must be added to Legacy after Modern is verified. No legacy frontend or backend code is included. This delivery does not modify Legacy.

## Verification and remaining work

- Offline REST contract check: `python tools/verify_modern_contract.py` (11 paths, 16 implemented operations).
- All frontend JSX/JS files parsed and local imports resolved offline.
- Full Maven build/test and npm production build not verified here: dependency downloads are unavailable in the authoring environment. Run on the workstation before committing.
- Live ADCD integration and RACF authorization have not been tested; the archived local web patch was never validated end to end.
- The archived API lists no enums for several input fields; confirm UI dropdown values against live COBOL.
- The saved Swagger declares a GET body for account-wide transaction history. The backend constructs it as in the draft; validate with live z/OS Connect.
- Export authoritative source members from ADCD, including corrected PF3 wrappers and all JCL, definitions and scripts. Compare to the snapshot before replacing any files.
- Keep the existing repository untouched until Modern is independently tested and deployed. A separate repository can then be created without any inherited Git history. Do not copy actual environment credentials or IBM software into it.
