Northstar SQL Scripts

These five files were organized from `Northstar_Master_SQL.sql`. The original master file was not modified.

| Script | Statements | Purpose |
|---|---:|---|
| `01_Data_Validation.sql` | 27 | Record counts, ledger balancing, schema inspection, referential integrity, line-level validation, staging-table checks, and basic data profiling. |
| `02_Financial_Reporting.sql` | 30 | Trial balance and account activity, income statement and balance sheet analysis, cash movement, and monthly financial reporting. |
| `03_Audit_Analytics.sql` | 57 | Segregation of duties, manual and weekend entries, month-end activity, threshold screening, Benford analysis, classification tests, user activity, and audit findings. |
| `04_Working_Capital.sql` | 9 | Customer revenue, accounts receivable balances and aging proxies, vendor balances, and accounts payable concentration. |
| `05_PowerBI_Views.sql` | 6 | SQL view definitions used as the data sources for the Power BI dashboards, plus view verification. |

**Preservation note:** All 129 SQL statements from the master file are assigned exactly once. Statement order is preserved within each topic file. Each statement includes its original master-file sequence number for traceability.
