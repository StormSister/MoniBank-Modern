# MoniBank Modern — JCL collection

This directory separates the actual MoniBank Modern development history on z/OS 2.5 from new educational templates. The historic sources are evidence of the original implementation, not a universal installation procedure. No new template has been submitted, compiled, bound or run on z/OS. Local checks are limited to source integrity, fixed-format columns, names and the documented dependencies.

## Layout

- `historical/compile/` — original compile callers and BMS assembly jobs.
- `historical/bind/` — original Db2 bind jobs, including the earlier `BIND PLAN ... MEMBER` approach.
- `historical/batch/` — original daily processing group and manual report job.
- `historical/utilities/` — the original image copy and RUNSTATS examples.
- `historical/native-rest/` — an earlier approach to Db2 native REST, not the current z/OS Connect integration.
- `examples/compile/`, `examples/bind/`, `examples/batch/`, `examples/utilities/` — newly written, site-configurable examples for the same application.

The 17 historical JCL files are byte-for-byte copies of the export dated 30 December 2026, apart from correcting the *local filename* `CICSTESTC.jcl` to `CICTESTC.jcl`. `DAYEUR.jcl` retains its original leading blank before its closing delimiter; the new example uses `/*` in columns 1–2. Do not treat historical jobs as an automated installation or submit them indiscriminately.

The original, locally adapted `DSNHCICS` and `DSNHICOB` procedures are intentionally **not included**: they were derived from the installation-supplied Db2 procedure; redistribution rights have not been established. The owner should retain them privately with the development notes. The original `MBKCERT` is also omitted because it contains site-specific certificate subject, identity, labels and dates. A separate configuration chapter will document an appropriate TLS/key-ring setup.

## Before using any example

Every `@TOKEN@` is a literal placeholder to replace when preparing a local copy. This is **not** JCL symbol substitution. The templates are intentionally not directly submittable. Replace the tokens in both JCL and in-stream control statements, except the scheduler's `@DATE@` which deliberately remains until a dated daily job is generated. Do not upload a file with unresolved placeholders. Keep JCL statements and control input within their expected fixed-format columns; where a long local data set name makes a statement too long, use the correct continuation convention rather than truncating it. Upload text using appropriate ASCII-to-EBCDIC conversion to FB 80 members. Examples use ASCII LF and no sequence numbers; historic records retain CRLF and their original 80 columns.

| Token | Meaning / example |
|---|---|
| `@ACCT@`, `@CLASS@`, `@MSGCLASS@` | Site-approved job accounting and JES classes. |
| `@COBCOMP@` | Full compiler load library, e.g. an installation's `SIGYCOMP` data set. |
| `@LERUN@`, `@LERUN2@`, `@LELKED@` | Full LE runtime and binder library names (SCEERUN, SCEERUN2, SCEELKED). Confirm with site system programmer. |
| `@CICSHLQ@` | CICS library prefix, without suffix. For the historical environment this was `DFH560.CICS`. |
| `@DB2EXIT@`, `@DB2LOAD@` | Full local Db2 exit and load library names. Match the subsystem below. |
| `@SSID@` | Local Db2 subsystem name (historical example `DBCG`). |
| `@COBOLSRC@`, `@COPYLIB@`, `@BMSSRC@` | Source, copybook and BMS PDS/PDSE names; historically `MBANK.COBOL` contained the COBOL programs and all copybooks, including generated BMS symbolic structures, and `MBANK.BMS` contained the BMS macro sources. These may be separate on another installation. |
| `@DBRM@`, `@LOADLIB@` | Preallocated DBRM and application load/program library data set names. |
| `@MEM@`, `@LOADMEM@` | Source/DBRM member and intended load executable member; normally identical. Verify `SETCSTUI` source (`PROGRAM-ID. SETCUSUI.`) against the original CICS definition and binder results. |
| `@MAPSET@`, `@MAPMEM@` | Mapset label and BMS source member. For customer list, `MAPSET=LSTMAPS` and `MAPMEM=LISTMAPS`. Preserve `LTXAMPS` spelling. |
| `@COLL@`, `@PLAN@`, `@CCSID@` | Package collection, applicable plan and application encoding (historical bind encoding 1047). Choose settings from actual local Db2 configuration, not by guessing. |
| `@RUNPARM@` | `YYYYMMDD` for INTBATCH, or `YYYYMMDD` plus a three-letter currency for DAYRPT. |
| `@DATE@`, `@INTPLAN@`, `@DAYPLAN@` | Scheduler date (`YYYYMMDD`) and actual INTBATCH/DAYRPT plans. |
| `@UTILPROCS@`, `@DBNAME@`, `@TSNAME@`, `@COPYDSN@` | Local Db2 utility PROCLIB, database/tablespace and new unique image copy data set name. Verify site DSNUPROC step names and DD overrides. |

Before compilation, prepare source PDS/PDSEs, DBRM library, load/program library, compiler/LE/CICS/Db2 product libraries and necessary access. The source schema must exist and the bind authorization ID must have the necessary privileges. Do not use the application RUNLIB of a running CICS production region as your test destination. Use the site-approved compiler options, library concatenation, code page and resource policy.

## Example build order

1. `BLDBMS.jcl` for each of the 16 BMS source members: invokes the installed `DFHMAPS` procedure to build physical mapsets and symbolic copybooks. The 16 generated maps must be in the copy library before compiling the terminal wrappers. Confirm procedure override names (`COPY.SYSUT1`, etc.) on the target installation.
2. `COMPCORE.jcl` per core program: illustrates Enterprise COBOL with CICS integrated translator and SQL coprocessor. It writes the DBRM and object output, and links the CICS interface via the locally installed DFHEILID member and Db2 interface DSNCLI. This differs from the original separate precompile/translate/prelink sequence. Check that the selected CICS and COBOL releases support these options; verify the binder map and actual entry point.
3. `COMPUI.jcl` per wrapper and menu: CICS integrated translator, no SQL coprocessor, no DBRM generation or SQL BIND. Include both application and BMS copybooks as well as CICS copybooks. ADDCSTUI has an inline customer COMMAREA. All terminal operations link the corresponding core programs.
4. `COMPBAT.jcl` for `INTBATCH` and `DAYRPT`: SQL coprocessor without CICS translation; link DSNELI for the TSO attachment used via IKJEFT01. If the attachment model differs, change the interface module accordingly.
5. `BINDPKG.jcl` for each SQL program. For batch examples, choose an appropriate package and plan. For CICS, verify the existing DB2ENTRY/DB2TRAN and package list. This example uses ACTION(ADD) intentionally for initial creation. Do not blindly replace an existing package.
6. `BINDPLAN.jcl` illustrates a **new plan** with one explicit package in its PKLIST. For a shared CICS plan, inventory all required core packages, arrange the full PKLIST (or explicitly approved collection wildcard), and preserve any existing package list. ACTION(ADD) will not replace an existing plan. Existing plans require a deliberate, reviewed change. Do not alter live package or plan associations on the basis of this sample.
7. Define and install CICS PROGRAM, TRANSACTION, MAPSET, LIBRARY, DB2CONN, DB2ENTRY/DB2TRAN and integration resources. Publish compatible z/OS Connect service/API definitions; verify IPIC and the Db2 attachment. Then test terminal and REST paths in the lab.
8. Run `RUNBATCH.jcl` manually for a controlled business date; it can update balances and generate reports, so use a test database and check its initial state. For daily processing, configure the site tokens in `examples/batch/daily/`, leave `@DATE@` for the scheduler, and submit `MBDAYGRP` and its four member jobs using the site's supported JES2 JOBGROUP procedure. Do not submit a group twice. Historical job names and dependencies have been retained.
9. Use `COPYTS.jcl` and `RUNSTATS.jcl` only after confirming the actual target in the Db2 catalog, local utility syntax and privileges. The backup example uses SHRLEVEL REFERENCE; plan for its effect on concurrent access. Use a unique output data set. Recovery and retention are separate tasks.

### Historical execution notes

The original `CICTESTC` currently compiles `POSTTXUI` through the SQL-capable private `DSNHCICS` even though this wrapper has no embedded SQL. The new templates deliberately separate the compile paths. The original build used `DSNCLI` for CICS and `DSNELI` for batch; earlier incorrect interface linkage is documented in the project bring-up notes. Do not submit the old compile callers without the corresponding locally installed private PROC. Do not copy IBM's supplied procedure as part of this source distribution.

`LISTPKG` is a BIND PACKAGE job for GETDAYRP, despite its name. `DAYBINDB` and `INTBINDB` use the historical `BIND PLAN MEMBER` style; new examples use explicit package creation and a separate plan with PKLIST. Actual plan routing must be checked against the live package and CICS definitions before recreating the integration.

`MBDAYGRP` defines `INTRUN` as prerequisite to each of `DAYPLN`, `DAYEUR` and `DAYUSD`, conditional on RC=0. There are no mutual dependencies among the three report jobs. This confirms the design described in the original USS/cron notes; the user's report of a successful overnight run is historical evidence, not a new execution test. `DAYRUN` includes a hard-coded historic test date. The new daily templates keep the job graph and separate site configuration from the date. `@DATE@` is a script placeholder, not a JES symbol.

`MBKCOPY` targeted the **old** `DSN00337.INTEREST` tablespace before the migration of INTEREST_STATE to the MBANK database. The December backup/recovery notes report a successful image copy and a later RUNSTATS on `MBANK.INTSTTS`. The old copy must not be used as if it were the backup of the current application tablespace. `NBREST` represents the native-Db2-REST precursor and requires earlier SQL material that is not present in this kit; the modern integration uses z/OS Connect.

## Outstanding work

- Re-download/verify `ADDPKG` (empty export), `GETCSTCB` (empty export), `MBPLNB` (export contained a duplicate BMS map), and `SETCSTB` (missing). Their contents are not inferred or reconstructed here.
- Recover the original Db2 DDL from notes, or reconstruct it from confirmed live catalog metadata: databases, tablespaces, tables, indexes, constraints, sequences, storage, defaults, and required access. Compare with the actual COBOL SQL and validate in a fresh lab.
- Capture current CICS resource definitions and actual mapping of program names, transactions, mapsets, LIBRARY, DB2CONN, DB2ENTRY, DB2TRAN, TCPIPSERVICE and IPCONN; capture site-specific IPIC configuration without credentials or private keys.
- Capture z/OS Connect service and API artifacts/configuration, SAF role/key-ring setup, USS scheduler script, crontab, and relevant local prerequisites. Redact secrets and environment-specific host details for public distribution.
- Test all new templates in an authorized scratch environment and record compiler, binder, BIND, SDSF and functional results; only then label them as verified.

## IBM documentation for the example design

- [Enterprise COBOL 6.4: SQL compiler option](https://www.ibm.com/docs/en/cobol-zos/6.4.0?topic=environment-compiling-sql-option)
- [Enterprise COBOL 6.4: user-written compile JCL](https://www.ibm.com/docs/en/cobol-zos/6.4.0?topic=jcl-writing-compile-programs)
- [CICS TS: integrated translator](https://www.ibm.com/docs/en/cics-ts/6.x?topic=translator-using-integrated-cics)
- [CICS TS 5.6: own job streams and CICS interface](https://www.ibm.com/docs/en/cics-ts/5.6.0?topic=programs-using-your-own-job-streams)
- [CICS TS 5.6: BMS map installation](https://www.ibm.com/docs/en/cics-ts/5.6.0?topic=together-jcl-install-physical-symbolic-description-maps)
- [Db2 12: compiling/link-editing an application](https://www.ibm.com/docs/en/db2-for-zos/12.0.0?topic=zos-compiling-link-editing-application)
- [Db2 12: MEMBER bind option](https://www.ibm.com/docs/en/db2-for-zos/12.0.0?topic=services-member)
- [Db2 12: binding an application plan](https://www.ibm.com/docs/en/db2-for-zos/12.0.0?topic=plans-binding-application-plan)
- [Db2 12: sample COPY control statements](https://www.ibm.com/docs/en/db2-for-zos/12.0.0?topic=copy-sample-control-statements)
- [Db2 12: sample RUNSTATS control statements](https://www.ibm.com/docs/en/db2-for-zos/12.0.0?topic=runstats-sample-control-statements)
