# MoniBank Modern — Db2 schema

Reconstruction scripts for the MoniBank Modern educational application, based on the deployed Db2 12 for z/OS catalog captured on 30 December 2026. **Fresh, empty installation only.** No customer or other application data, credentials, or destructive statements are included.

These scripts were reconstructed and checked against the captured catalog and IBM documentation; they have **not** been executed against a fresh Db2 subsystem. They are not a physical backup, production migration, or a full machine-provisioning procedure.

## Before running

- Use an authorized, separate test subsystem with no conflicting MBANK database/schema objects. Run `00_preflight.sql` as a read-only check. If objects already exist, stop; do not DROP them or rerun CREATE statements.
- Select a valid storage group for the database and for the table spaces. The captured defaults are database `SYSDEFLT` and table spaces `DSN8G120`; the latter is environment-specific. Adapt them for the target installation. Index storage uses the target database defaults because the index allocation details were not captured.
- Confirm BP2 and BP3 are active 4 KB buffer pools with the Db2 command interface (for example `-DISPLAY BUFFERPOOL(BP2)` and `-DISPLAY BUFFERPOOL(BP3)`). The target administrator must ensure appropriate storage, authority and allocation capacity.
- Use an authorized SQL execution facility such as SPUFI or DSNTEP2. Preserve SQL text encoding, terminators, and line content when transferring to z/OS. Run each file in order and inspect every SQLCODE before continuing. Successful DDL includes explicit COMMIT boundaries. Do not treat this as an atomic or idempotent installer.
- No data should be inserted until indexes, constraints and sequences are in place and the catalog verification has passed.
- Choose the object and BIND owners intentionally. Do not use shared administrative identities for the deployed application. Consult the local site's authorization policy.

## Installation order

| Script | Purpose |
|---|---|
| `00_preflight.sql` | Read-only collision and storage-group checks |
| `01_database.sql` | Unicode database MBANK |
| `02_tablespaces.sql` | Six PBG universal table spaces |
| `03_tables.sql` | Six tables, 65 NOT NULL columns, three explicit defaults |
| `04_indexes_and_keys.sql` | Ten unique indexes, then six primary and three unique constraints |
| `05_constraints.sql` | Three enforced foreign keys, all ON DELETE RESTRICT |
| `06_sequences.sql` | Four BIGINT sequences |
| `07_permissions.example.sql` | Commented authorization examples; review before BIND and after BIND |
| `08_verify.sql` | Read-only catalog validation |

Run 01–06 in order after the preflight review. No BIND, CICS, RACF, or z/OS Connect changes occur in those six scripts. Prepare the required privileges for the actual BIND owner separately; apply scoped plan execution grants only after the plan exists and the runtime authorization IDs are verified. See the project's JCL collection and service-account documentation for the subsequent compile, bind, and integration stages.

## Important schema decisions

- Database and tables use Unicode. Character columns in the deployed catalog use CCSID 1208. Host program BIND encoding is a separate setting.
- All six explicit table spaces use BP2, SEGSIZE 32 and logging. INTSTTS uses MAXPARTITIONS 4 and LOCKSIZE ROW; the other five use MAXPARTITIONS 1 and LOCKSIZE ANY. RPTTS uses PRIQTY and SECQTY of 720 KB; the others use Db2 allocation defaults (-1). Uninventoried physical parameters, including index storage, free space and compression, use target defaults. This is a logical reconstruction, not an exact physical clone.
- Create existing unique indexes first, then attach named primary/unique constraints. This preserves the intended enforcing index names and avoids accidentally depending on implicitly named indexes. Confirm mapping in SYSIBM.SYSTABCONST after creation.
- The historical redundant MBCUSTPK index is intentionally omitted from a new installation at the project owner's request. CUSTPK still enforces the CUSTOMER_ID primary key. Nothing is dropped from the existing system. The independently unique MBTXNREQ index remains necessary.
- All four sequences begin at 1 in an empty installation. The existing CUSTOMER_SEQ began at 2 because an ID-1 customer already existed when it was configured. If migrating or seeding with manually assigned IDs, coordinate sequence starts to avoid collisions. No real data or seed data is included.
- INTEREST_OLD is a retained migration artifact, not part of this installation.
- No explicit CHECK constraints were recorded. No extra foreign keys are inferred from the application.

## Expected catalog validation

| Object | Expected |
|---|---:|
| Database | 1 |
| Active table spaces | 6 |
| Base tables | 6 |
| Columns | 65 |
| Indexes | 10 |
| Primary key constraints | 6 |
| Named UNIQUE constraints | 3 |
| Foreign keys | 3 |
| CHECK constraints | 0 |
| User-defined sequences | 4 |

| Table | Table space | Columns |
|---|---|---:|
| CUSTOMERS | CUSTTS | 8 |
| ACCOUNTS | ACCTTS | 11 |
| CARDS | CARDTS | 13 |
| TRANSACTIONS | TXNTS | 12 |
| DAILY_REPORTS | RPTTS | 17 |
| INTEREST_STATE | INTSTTS | 4 |

For tables, expect TYPE=T, ENCODING_SCHEME=U and STATUS=X (complete key definition); verify operational availability separately with Db2 display commands. The six primary indexes have UNIQUERULE=P, three enforcing unique indexes have C, and standalone MBTXNREQ has U. All ten use BP3. All foreign keys should be enforced with DELETERULE=R. Check sequence values from the catalog without advancing them.

The SQL was created from the application's catalog evidence and reviewed against IBM syntax references. Test on a fresh instance, resolving local prerequisites or any SQLCODE issues before using the installation as certified training material.

## Authorization and further work

The actual lab uses a dedicated RACF account MBKAPI and group MBKAPIG. For the tested static SQL path, the application group received EXECUTE on MBANKPLN instead of direct table DML grants. Ownership, BIND authority, package execution, CICS transaction access and z/OS Connect authorization are distinct. The permissions example is deliberately commented and must not be blindly enabled. Existing historical lab authorization IDs and package records are not copied as grants.

Companion documentation: `MoniBank_Modern_Db2_DDL_Reconstruction_Log.md`, `MoniBank_Modern_RACF_Service_Account_Least_Privilege_EN.md` and `MoniBank_Modern_Least_Privilege_Summary_for_Kev_EN (1).md`. The catalog reconstruction log retains the historical inventory, including old objects excluded from this installation.

## IBM references

- [CREATE DATABASE](https://www.ibm.com/docs/en/db2-for-zos/12.0.0?topic=statements-create-database)
- [CREATE TABLESPACE](https://www.ibm.com/docs/en/db2-for-zos/12.0.0?topic=statements-create-tablespace)
- [CREATE TABLE](https://www.ibm.com/docs/en/db2-for-zos/12.0.0?topic=statements-create-table)
- [CREATE INDEX](https://www.ibm.com/docs/en/db2-for-zos/12.0.0?topic=statements-create-index)
- [Adding parent keys and foreign keys](https://www.ibm.com/docs/en/db2-for-zos/12.0.0?topic=integrity-adding-parent-keys-foreign-keys)
- [Sequence objects](https://www.ibm.com/docs/en/db2-for-zos/12.0.0?topic=programs-sequence-objects)
