# MoniBank Modern

**An educational core banking system built on IBM z/OS — from a traditional 3270 terminal to a modern web application.**

MoniBank Modern is the second implementation of my [MoniBank](https://github.com/StormSister/MoniBank) project.

I originally started building MoniBank on Hercules, using MVS 3.8j, COBOL, KICKS and VSAM. It was my way of learning how mainframe applications actually work: not just how to write COBOL programs, but how online transactions, data storage, batch processing and a system's operational environment fit together.

With Modern, I wanted to take the same banking domain into a contemporary mainframe environment and see what would change — and what would remain the same.

Instead of replacing the mainframe with a distributed application, I built the banking functionality on z/OS using Enterprise COBOL, CICS and Db2. I then connected a modern web application to it through IBM z/OS Connect.

The result is a banking application with two independent online interfaces and a mainframe-native batch processing component, all working with the same Db2 data.

- **Modern web application:** [monibank-modern.stormsister.eu](https://monibank-modern.stormsister.eu/)
- Please ask me for credencials to enter operator panel :) 
- **Original project:** [MoniBank Legacy](https://github.com/StormSister/MoniBank)
- **Development blog:** [monibank.stormsister.eu/blog](https://monibank.stormsister.eu/blog/)

MoniBank is an independent educational and research project, not a production banking system.

## Architecture

The main idea behind MoniBank Modern is to keep the banking logic on the mainframe while providing different ways to access it.

The 3270 terminal application and the REST interface do not contain two separate implementations of the banking rules. Both invoke the same COBOL business programs, which access Db2 through the CICS–Db2 attachment.

The batch programs work with the same application database independently of the online channels.

```mermaid
flowchart TD
    subgraph Web["Distributed web application"]
        Browser["React / Vite"]
        Java["Java / Spring Boot"]
        Browser -->|HTTPS / JSON| Java
    end

    subgraph Mainframe["IBM z/OS"]
        Terminal["3270 terminal"]
        Menu["CICS menu — MB00"]
        BMS["BMS screens and COBOL UI wrappers"]
        API["IBM z/OS Connect EE"]
        IPIC["CICS IPIC / mirror task"]
        Core["Shared COBOL business programs"]
        Attachment["CICS–Db2 attachment"]
        DB[("Db2 for z/OS")]
        Cron["USS cron and shell scripts"]
        JES["JCL / JES2 JOBGROUP"]
        Batch["COBOL batch programs"]

        Terminal --> Menu --> BMS
        BMS -->|EXEC CICS LINK| Core
        API -->|IPIC| IPIC --> Core
        Core -->|Embedded SQL| Attachment --> DB
        Cron --> JES --> Batch
        Batch -->|Embedded SQL| DB
    end

    Java -->|HTTPS / REST| API
```

### Technology stack

| Layer | Technology |
|---|---|
| Operating system | IBM z/OS 2.5 |
| Mainframe language | IBM Enterprise COBOL 6.4 |
| Transaction processing | CICS Transaction Server 5.6 |
| Terminal interface | 3270, BMS, COBOL UI wrappers |
| Database | IBM Db2 12 for z/OS |
| Database access | Embedded static SQL, DBRM, BIND, packages and plans |
| REST integration | IBM z/OS Connect Enterprise Edition 3.0.67, CICS IPIC |
| Mainframe security | RACF, SAF, TLS and CICS/Db2 resource authorization |
| Batch processing | COBOL, JCL, JES2 JOBGROUP |
| Scheduling | z/OS UNIX System Services, shell scripts and cron |
| Web backend | Java 21, Spring Boot |
| Web frontend | React, Vite |
| Web deployment | Docker, Docker Compose, Nginx |
| Build pipeline | GitHub Actions, GitHub Container Registry |

## Banking functionality

MoniBank Modern covers the main operations of a small banking system:

- Customer registration, lookup, listing and status management.
- Account creation, listing and status management.
- Payment card issuance, listing and updates to card status and daily limits.
- Deposits, withdrawals and transfers between accounts.
- Transaction history and account statements.
- Interest processing and daily financial reports.

These features provided a practical context for learning how to work with relational data, business rules, static SQL, CICS transactions, application interfaces and batch processing.

## Traditional mainframe application — 3270, CICS and BMS

MoniBank can run entirely inside a 3270 terminal session. No web frontend, Java backend or external REST client is required for this channel.

The main menu is opened with CICS transaction `MB00`. It provides access to 15 banking functions.

| Menu | Transaction | Function |
|---:|---|---|
| 01 | `MBC3` | Add customer |
| 02 | `MBC1` | Find customer |
| 03 | `MBC2` | Change customer status |
| 04 | `MBC4` | List customers |
| 05 | `MBC5` | Create account |
| 06 | `MBC7` | Change account status |
| 07 | `MBC6` | List accounts |
| 08 | `MBCB` | Issue payment card |
| 09 | `MBCD` | Update payment card |
| 10 | `MBCC` | List payment cards |
| 11 | `MBC8` | Deposit / withdrawal |
| 12 | `MBCE` | Transfer funds |
| 13 | `MBC9` | All transactions |
| 14 | `MBCA` | Account statement |
| 15 | `MBCF` | Daily reports |

### Presentation and business logic

The terminal application uses BMS maps and COBOL UI wrappers to handle screen interaction, input validation, navigation and result presentation.

The wrappers pass the business data to the corresponding core COBOL programs via a COMMAREA and `EXEC CICS LINK`. The core programs perform the banking operations and access Db2.

For example, a customer lookup follows this path:

```text
MB00 → MBC1 → GETCUSUI → GETCUSTC → Db2
Db2 → GETCUSTC → GETCUSUI → BMS screen
```

The result is returned to the wrapper and displayed on the BMS screen. The REST channel calls the same `GETCUSTC` business program without the terminal presentation layer.

This separation was an important part of the design. Adding another way to access the application does not require rewriting the business logic.

## REST interface — z/OS Connect

The second online interface exposes the COBOL programs as REST operations using IBM z/OS Connect Enterprise Edition.

z/OS Connect maps the JSON request to the COBOL data structure and invokes the CICS program through an IPIC connection. The CICS program performs the banking operation and returns its response, which is mapped back to JSON.

The mainframe REST interface currently defines **16 operations across 11 resource paths**, under the base path `/monibank/v1`.

| Method | Path | Business program |
|---|---|---|
| GET | `/customers/{customerId}` | `GETCUSTC` |
| POST | `/customers` | `ADDCUSTC` |
| PUT | `/customers/{customerId}` | `SETCUSTC` |
| GET | `/customers` | `LISTCUSC` |
| POST | `/accounts` | `ADDACCTC` |
| PUT | `/accounts/{accountId}` | `SETACCTC` |
| GET | `/accounts` | `LISTACC` |
| POST | `/cards` | `ADDCARDC` |
| PATCH | `/cards/{cardId}` | `SETCARDC` |
| GET | `/cards` | `LISTCARC` |
| POST | `/transactions` | `POSTTXNC` |
| POST | `/transfers` | `POSTTRFC` |
| GET | `/transactions` | `LISTTXNA` |
| GET | `/accounts/{accountId}/transactions` | `LISTTXNC` |
| GET | `/accounts/{accountId}/statement` | `GETSTMT` |
| GET | `/reports/daily` | `GETDAYRP` |

List operations use pagination, with cursor fields defined in their respective API contracts. Account statements support date filters, and daily reports can be retrieved by business date and currency.

The application response includes business result codes and error information. An HTTP 200 response alone does not necessarily mean that the banking operation succeeded — the caller also needs to check the application result.

## Data architecture — Db2 for z/OS

One of the biggest changes from MoniBank Legacy is the transition from VSAM files to a relational database.

The Modern application uses embedded static SQL in COBOL. The SQL statements are processed during program preparation, the resulting DBRMs are bound into Db2 packages, and the programs execute through the appropriate Db2 attachment and plan.

The core banking data is organized in the `MBANK` database and schema.

| Table | Table space | Purpose |
|---|---|---|
| `CUSTOMERS` | `CUSTTS` | Customer data and status |
| `ACCOUNTS` | `ACCTTS` | Accounts, currencies, balances and account status |
| `CARDS` | `CARDTS` | Payment cards and their limits and status |
| `TRANSACTIONS` | `TXNTS` | Transaction records and request identifiers |
| `DAILY_REPORTS` | `RPTTS` | Daily results by date and currency |
| `INTEREST_STATE` | `INTSTTS` | Per-account interest accrual state |

```mermaid
erDiagram
    CUSTOMERS ||--o{ ACCOUNTS : holds
    ACCOUNTS ||--o{ CARDS : has
    ACCOUNTS ||--o{ TRANSACTIONS : records
    ACCOUNTS ||--o| INTEREST_STATE : accrues
```

The diagram represents the business relationships. Daily reports aggregate activity across the accounts and transactions for a business date and currency.

The application uses Db2-generated identifiers rather than the VSAM-based sequence mechanism of the original project. Database constraints and indexes complement the business validation performed by the COBOL programs. For example, an account-scoped unique request identifier is used in transaction posting to help prevent duplicate requests.

### CICS and Db2 integration

Connecting CICS and Db2 was a separate project in itself. It involved configuring the CICS–Db2 attachment, building and binding COBOL/SQL programs, and managing transaction-to-plan routing using CICS resources such as `DB2CONN`, `DB2ENTRY` and `DB2TRAN`.

This was one of the parts of MoniBank where I learned that a program can compile successfully, a transaction can start successfully, and the database operation can still fail — for completely different reasons.

## Overnight processing

The bank also has work to do after the online transactions have been processed.

Interest calculation and daily reporting run as batch COBOL programs on z/OS. Instead of having the web application schedule the overnight work, MoniBank Modern uses native mainframe and UNIX System Services facilities.

```mermaid
flowchart TD
    Cron["USS cron"]
    Wrapper["monibank-cron.sh"]
    Daily["monibank-daily.sh"]
    Submit["JCL submission"]
    Group["JES2 JOBGROUP — MBDAYGRP"]
    Interest["INTRUN / INTBATCH"]
    Reports["DAYPLN / DAYEUR / DAYUSD — DAYRPT"]
    DB[("Db2 — MBANK")]

    Cron --> Wrapper --> Daily --> Submit --> Group
    Group --> Interest
    Group --> Reports
    Interest --> DB
    Reports --> DB
```

The documented schedule starts the daily process at 00:10 in the configured cron time zone and prepares the previous business date for processing.

The JCL job group coordinates the batch workload. The interest-processing program maintains accrual state, and the reporting program produces daily results for PLN, EUR and USD. These reports can subsequently be accessed from the terminal application or the REST interface.

The nightly processing works independently of the modern web application.

## Modern web application

The web application provides a browser-based interface to MoniBank.

It consists of a React frontend and a Java/Spring Boot backend. The backend communicates with the mainframe's z/OS Connect API over HTTPS.

```text
Browser
   │ HTTPS
   ▼
Nginx / React frontend
   │
   ▼
Java / Spring Boot backend
   │ HTTPS / JSON
   ▼
IBM z/OS Connect
   │ IPIC
   ▼
CICS / COBOL
   │ Static SQL
   ▼
Db2 for z/OS
```

Unlike the Legacy web integration, the Modern backend does not interact with banking screens or maintain a pool of terminal sessions. It invokes the REST operations directly. It also does not connect to Db2 through JDBC.

The frontend and backend are packaged as separate Docker images. GitHub Actions builds and publishes the images to GitHub Container Registry, and the application is deployed on a VPS using Docker Compose and Nginx.

The first successful end-to-end VPS integration returned customer records from Db2 through Java, z/OS Connect and CICS. The initial integrated deployment used a restricted mainframe service identity and had write operations disabled.

The REST API's business functionality and the access policy of the public web demonstration are separate concerns.

## Security and operations

Building MoniBank has also been a way for me to explore the operational side of a mainframe application, rather than only its source code.

The Modern implementation includes work with:

- RACF identities and authorization for the application integration.
- CICS sign-on and resource access controls.
- SAF integration with z/OS Connect and its Liberty runtime.
- TLS certificates, RACF key rings and Java trust configuration.
- Dedicated technical identities and least-privilege access.
- Db2 static SQL authorization, packages and plans.
- Db2 log-space troubleshooting, image copies, table-space migration, RUNSTATS and REBIND.
- JCL submission, SDSF job monitoring, USS scripting and batch scheduling.

A working application is not the same thing as a production-ready banking system. MoniBank is intended to make these technologies and their interactions easier to understand in an educational environment.

## MoniBank Legacy vs. MoniBank Modern

The two projects represent different generations of mainframe technology and different approaches to integrating a mainframe application with the outside world.

| | MoniBank Legacy | MoniBank Modern |
|---|---|---|
| Mainframe environment | Hercules / MVS 3.8j | IBM z/OS 2.5 |
| Online processing | KICKS | CICS TS |
| Programming language | COBOL | Enterprise COBOL with embedded SQL |
| Data storage | VSAM | Db2 for z/OS |
| Terminal interface | 3270 | 3270 / BMS |
| Web integration | Terminal-based gateway | z/OS Connect REST API / IPIC |
| Batch orchestration | Backend scheduling integration | USS cron / JCL / JES2 JOBGROUP |

The purpose of Modern is not to make the original version obsolete. MoniBank Legacy is still a separate project, and the comparison between the two systems is one of the things that makes this project particularly interesting to me.

The same banking operations provide a way to explore how mainframe technology has evolved, while many of the underlying concepts remain recognizable.

## Learning through building

MoniBank started as a personal learning project. It gave me a reason to work with the entire application lifecycle: from defining the data and writing the programs to compiling, binding, deploying, debugging, connecting systems and running overnight jobs.

MoniBank Modern is featured in Chapter 8 of Kev Milne's upcoming book, *Learn the Mainframe with Gibson*.

I hope MoniBank will help other people explore mainframes in the same way: by building something, getting it wrong, finding out why it does not work, and eventually making the different parts work together.

For more about the original project and the development process, see the [MoniBank blog](https://monibank.stormsister.eu/blog/).

## License

MoniBank Modern is licensed under the Apache License, Version 2.0. Copyright © 2026 Monika Gudalewska.

MoniBank was originally designed and developed by Monika Gudalewska. See [LICENSE](LICENSE) and [NOTICE](NOTICE) for details.

IBM software and other third-party products used in the development environment are subject to their own licensing terms.

---

**Monika Gudalewska — StormSister**
