# Northstar Industries — General Ledger Audit Analytics

## Project Overview

This project presents an end-to-end financial and audit analytics analysis of a fictional multinational company, Northstar Industries.

Using a synthetic general ledger dataset, the project applies SQL-based data analysis and Power BI visualization to examine financial performance, journal entry activity, internal controls, accounting classifications, and working capital trends.

The objective was to simulate selected procedures performed during a financial statement audit and demonstrate how data analytics can help identify unusual patterns, potential control weaknesses, and areas requiring further investigation.

## Project Scope

The analysis covers three fictional legal entities:

- Northstar Holdings Inc.
- Northstar Canada Ltd.
- Northstar Europe GmbH

The dataset includes:

- 25,000 journal entries
- 75,000 journal entry lines
- Transactions covering January–December 2025
- Synthetic account, vendor, customer, employee, and entity information

All financial data is synthetic and was created for educational and portfolio purposes.

## Tools & Technologies

| Tool | Purpose |
|---|---|
| SQLite | Database storage and querying |
| SQL | Data validation, financial analysis, and audit testing |
| Power BI | Interactive dashboards and data visualization |
| DAX | Calculated measures and analytical metrics |
| Excel | Supporting data analysis and validation |

## Methodology

The project followed a structured analytical process:

1. **Data Preparation:** Organized synthetic accounting data into a relational SQLite database containing journal entries, journal lines, chart of accounts, users, entities, vendors, and customers.
2. **Data Validation:** Evaluated data completeness, consistency, journal entry balancing, and entity-level financial information.
3. **SQL Analysis:** Developed queries to examine financial activity, identify unusual journal entry patterns, test accounting classifications, and analyze working capital.
4. **Audit Testing:** Applied analytical procedures to identify potential internal control weaknesses and financial reporting risks.
5. **Exception Validation:** Used a separate testing database to validate selected exception-detection procedures.
6. **Visualization:** Connected the analytical results to Power BI to develop interactive dashboards.

## Power BI Dashboards

The project includes three interactive dashboards:

1. **Financial Performance:** Examines financial activity, account balances, and entity-level performance.
2. **Audit & Internal Controls:** Highlights journal entry activity, approval patterns, potential control exceptions, and audit analytics.
3. **Working Capital & Counterparty Analysis:** Examines accounts receivable aging, customer balances, vendor activity, and working capital trends.

## Summary of Audit Findings

Seven findings were developed from the analytical procedures:

| Finding | Description | Risk Rating |
|---|---|---|
| AUD-001 | Potential Segregation-of-Duties Deficiency | Medium |
| AUD-002 | Potential Depreciation Classification Error | High |
| AUD-003 | Potential Accrued Expenses Classification Error | High |
| AUD-004 | Approval Threshold and Transaction Splitting Screening | Low |
| AUD-005 | Weekend Manual Journal Entry Screening | Low |
| AUD-006 | Duplicate Vendor Invoice Testing Limitation | Medium |
| AUD-007 | Potential Accounts Receivable Collectibility Risk | Medium |

The findings distinguish between identified exceptions, potential accounting or control risks, and limitations in the available data.

## Limitations

This project uses synthetic data and is intended to demonstrate analytical techniques rather than represent an actual financial statement audit.

Important limitations include:

- The dataset does not represent real company transactions or financial statements.
- The approval threshold used in transaction screening is illustrative.
- Accounts receivable aging uses the latest recorded posting date by customer and entity rather than invoice due dates.
- Duplicate invoice testing is limited by the absence of a dedicated invoice number field.
- Certain financial reporting analyses are limited by incomplete opening balances, equity information, and foreign currency translation data.
- Identified exceptions represent potential risks requiring further investigation, not confirmed instances of fraud or misstatement.

## Project Structure

```text
Northstar_GL_Audit_Analytics/
│
├── 01_PowerBI/
│   └── Northstar Audit Analytics.pbix
│
├── 02_Audit_Report/
│   ├── Northstar_Audit_Findings_Report.docx
│   └── Northstar_Audit_Findings_Report.pdf
│
├── 03_SQL/
│   ├── Northstar_SQL_Workspace.sqbpro
│   ├── Northstar_Master_SQL.sql
│   └── Individual SQL analysis scripts
│
├── 04_Database/
│   ├── Northstar_GL_Clean_Original.sqlite
│   ├── Northstar_GL_Exception_Testing.sqlite
│   └── Source_CSVs/
│
├── 05_Documentation/
│
└── README.md
```

## Disclaimer

Northstar Industries is fictional. All company names, entities, transactions, and financial information were created for educational and portfolio demonstration purposes.