-- Power BI Reporting Views
-- Northstar Industries | General Ledger Audit Analytics
-- Source: Northstar_Master_SQL.sql
-- Original SQL statements are preserved; only grouped into topical files.
-- Contents: SQL view definitions used as the data sources for the Power BI dashboards, plus view verification.
-- Note: Run against the clean original SQLite database unless a test specifically
-- states that it belongs in the separate exception-testing database.

-- Original master-file statement 124
CREATE VIEW IF NOT EXISTS vw_monthly_financial_performance AS

SELECT
    e.entity_name,
    je.fiscal_year,
    je.fiscal_period,

    ROUND(SUM(
        CASE WHEN coa.account_type = 'Revenue'
        THEN jl.credit_amount - jl.debit_amount
        ELSE 0 END
    ), 2) AS revenue,

    ROUND(SUM(
        CASE WHEN coa.account_number = 5000
        THEN jl.debit_amount - jl.credit_amount
        ELSE 0 END
    ), 2) AS cogs,

    ROUND(SUM(
        CASE WHEN coa.account_number IN
            (5100, 5200, 5300, 5400, 5500, 5600, 5700, 5800)
        THEN jl.debit_amount - jl.credit_amount
        ELSE 0 END
    ), 2) AS operating_expenses,

    ROUND(SUM(
        CASE WHEN coa.account_number = 5900
        THEN jl.debit_amount - jl.credit_amount
        ELSE 0 END
    ), 2) AS other_expenses

FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number
JOIN entities AS e
    ON je.entity_id = e.entity_id

WHERE je.status = 'Posted'

GROUP BY
    e.entity_name,
    je.fiscal_year,
	
	
    je.fiscal_period;

-- Original master-file statement 125
CREATE VIEW IF NOT EXISTS vw_audit_entry_exceptions AS

SELECT
    je.journal_id,
    je.entity_id,
    e.entity_name,
    je.posting_date,
    je.preparer_id,
    preparer.user_name AS preparer_name,
    je.approver_id,
    approver.user_name AS approver_name,
    je.journal_type,
    je.description,
    je.is_manual,

    ROUND(SUM(jl.debit_amount), 2) AS entry_amount,

    CASE
        WHEN je.preparer_id = je.approver_id THEN 1
        ELSE 0
    END AS self_approved,

    CASE
        WHEN strftime('%w', je.posting_date) IN ('0', '6') THEN 1
        ELSE 0
    END AS weekend_posting,

    CASE
        WHEN je.is_manual = 1
         AND je.posting_date >= date(
             je.posting_date, 'start of month', '+1 month', '-3 days'
         )
        THEN 1
        ELSE 0
    END AS month_end_manual,

    CASE
        WHEN SUM(jl.debit_amount) > 50000 THEN 1
        ELSE 0
    END AS large_entry

FROM journal_entries AS je

JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id

JOIN entities AS e
    ON je.entity_id = e.entity_id

JOIN users AS preparer
    ON je.preparer_id = preparer.user_id

JOIN users AS approver
    ON je.approver_id = approver.user_id

WHERE je.status = 'Posted'

GROUP BY
    je.journal_id,
    je.entity_id,
    e.entity_name,
    je.posting_date,
    je.preparer_id,
    preparer.user_name,
    je.approver_id,
    approver.user_name,
    je.journal_type,
    je.description,
    je.is_manual;

-- Original master-file statement 126
CREATE VIEW IF NOT EXISTS vw_ar_aging AS

WITH customer_ar AS (
    SELECT
        e.entity_name,
        jl.customer_id,

        SUM(jl.debit_amount - jl.credit_amount) AS ar_balance,

        julianday('2025-12-31') -
        julianday(MAX(je.posting_date)) AS days_outstanding

    FROM journal_entries AS je

    JOIN journal_lines AS jl
        ON je.journal_id = jl.journal_id

    JOIN entities AS e
        ON je.entity_id = e.entity_id

    WHERE je.status = 'Posted'
      AND jl.account_number = 1100
      AND jl.customer_id IS NOT NULL

    GROUP BY
        e.entity_name,
        jl.customer_id

    HAVING SUM(jl.debit_amount - jl.credit_amount) > 0
)

SELECT
    entity_name,
    customer_id,
    ROUND(ar_balance, 2) AS ar_balance,
    CAST(days_outstanding AS INTEGER) AS days_outstanding,

    CASE
        WHEN days_outstanding <= 30 THEN '0-30 Days'
        WHEN days_outstanding <= 60 THEN '31-60 Days'
        WHEN days_outstanding <= 90 THEN '61-90 Days'
        ELSE '90+ Days'
    END AS aging_bucket

FROM customer_ar;

-- Original master-file statement 127
CREATE VIEW IF NOT EXISTS vw_user_audit_activity AS

SELECT
    je.preparer_id,
    u.user_name,

    COUNT(*) AS total_entries,

    SUM(CASE
        WHEN je.is_manual = 1 THEN 1 ELSE 0
    END) AS manual_entries,

    ROUND(
        100.0 * SUM(CASE
            WHEN je.is_manual = 1 THEN 1 ELSE 0
        END) / COUNT(*), 2
    ) AS manual_percentage,

    SUM(CASE
        WHEN je.preparer_id = je.approver_id THEN 1 ELSE 0
    END) AS self_approved_entries,

    SUM(CASE
        WHEN je.is_manual = 1
         AND strftime('%w', je.posting_date) IN ('0', '6')
        THEN 1 ELSE 0
    END) AS weekend_manual_entries,

    SUM(CASE
        WHEN je.is_manual = 1
         AND je.posting_date >= date(
             je.posting_date, 'start of month', '+1 month', '-3 days'
         )
        THEN 1 ELSE 0
    END) AS month_end_manual_entries

FROM journal_entries AS je

JOIN users AS u
    ON je.preparer_id = u.user_id

WHERE je.status = 'Posted'

GROUP BY
    je.preparer_id,
    u.user_name;

-- Original master-file statement 128
CREATE VIEW IF NOT EXISTS vw_ap_vendor_balances AS
SELECT
    e.entity_name,
    jl.vendor_id,
    v.vendor_name,
    ROUND(SUM(jl.credit_amount - jl.debit_amount), 2) AS ap_balance
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number
JOIN entities AS e
    ON je.entity_id = e.entity_id
LEFT JOIN vendors AS v
    ON jl.vendor_id = v.vendor_id
WHERE je.status = 'Posted'
  AND coa.account_number = 2000
  AND jl.vendor_id IS NOT NULL
GROUP BY
    e.entity_name,
    jl.vendor_id,
    v.vendor_name
HAVING SUM(jl.credit_amount - jl.debit_amount) <> 0;

-- Original master-file statement 129
SELECT name
FROM sqlite_master
WHERE type = 'view'
ORDER BY name;

