# Northstar Multi-Entity General Ledger & Audit Analytics Dataset

Synthetic educational ERP-style data. No real company, employee, vendor, or customer information is included.

## Scale
- 25,000 journal entry headers
- 75,000 posted journal lines (three per entry)
- Three legal entities and FY2025 activity
- 30 fictional users, 300 vendors, 400 customers
- Monthly budgets by entity, cost center, and account

## Accounting notes
- `journal_entries.csv` has one row per journal entry.
- `journal_lines.csv` has the debit/credit details and joins to the header on `journal_id`.
- All posted entries in `journal_lines.csv` are balanced.
- `staging_journal_lines.csv` contains five unposted, deliberately unbalanced draft entries. Keep these separate from the posted ledger.
- For simplicity, all transaction and line amounts are stored in USD in this starter dataset. The entity master lists local currency labels, but true foreign-currency accounting and consolidation are not modeled yet.
- Budgets are illustrative USD reporting amounts.

## Seeded test cases
Same preparer/approver, weekend/holiday/year-end manual postings, just-below-threshold entries, round-dollar amounts, repeated vendor references, large entries, unusual manual users, and intercompany activity. These are risk indicators, not proof of error or fraud.

## SQLite import order
Import CSVs as tables (first row contains column names) in this order:
1. entities
2. chart_of_accounts
3. cost_centers
4. users
5. vendors
6. customers
7. fiscal_calendar
8. budgets
9. journal_entries
10. journal_lines
11. staging_journal_lines

`anomaly_validation_key.csv` is optional. Try to discover the seeded patterns yourself before consulting it.

See `sqlite_schema.sql` for suggested primary keys, foreign keys, checks, and indexes.
