-- Financial Reporting and General Ledger Analysis
-- Northstar Industries | General Ledger Audit Analytics
-- Source: Northstar_Master_SQL.sql
-- Original SQL statements are preserved; only grouped into topical files.
-- Contents: Trial balance and account activity, income statement and balance sheet analysis, cash movement, and monthly financial reporting.
-- Note: Run against the clean original SQLite database unless a test specifically
-- states that it belongs in the separate exception-testing database.

-- Original master-file statement 057
WITH account_balances AS (
    SELECT
        e.entity_name,
        coa.account_number,
        coa.account_name,
        coa.account_type,
        SUM(jl.debit_amount) - SUM(jl.credit_amount) AS net_balance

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
        coa.account_number,
        coa.account_name,
        coa.account_type
)

SELECT
    entity_name,
    account_number,
    account_name,
    account_type,

    ROUND(MAX(net_balance, 0), 2) AS ending_debit_balance,

    ROUND(MAX(-net_balance, 0), 2) AS ending_credit_balance

FROM account_balances

ORDER BY
    entity_name,
    account_number;

-- Original master-file statement 058
WITH account_balances AS (
    SELECT
        e.entity_name,
        jl.account_number,
        SUM(jl.debit_amount) - SUM(jl.credit_amount) AS net_balance

    FROM journal_entries AS je

    JOIN journal_lines AS jl
        ON je.journal_id = jl.journal_id

    JOIN entities AS e
        ON je.entity_id = e.entity_id

    WHERE je.status = 'Posted'

    GROUP BY
        e.entity_name,
        jl.account_number
)

SELECT
    entity_name,

    ROUND(
        SUM(CASE
            WHEN net_balance > 0 THEN net_balance
            ELSE 0
        END), 2
    ) AS total_debit_balances,

    ROUND(
        SUM(CASE
            WHEN net_balance < 0 THEN -net_balance
            ELSE 0
        END), 2
    ) AS total_credit_balances,

    ROUND(
        SUM(net_balance), 2
    ) AS difference

FROM account_balances

GROUP BY entity_name
ORDER BY entity_name;

-- Original master-file statement 059
SELECT
    je.journal_id,
    e.entity_name,
    je.posting_date,
    je.document_date,
    je.description,
    je.journal_type,
    je.is_manual,
    jl.debit_amount,
    jl.credit_amount

FROM journal_entries AS je

JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id

JOIN entities AS e
    ON je.entity_id = e.entity_id

WHERE jl.account_number = 1500
AND je.status = 'Posted'

ORDER BY
    e.entity_name,
    je.posting_date;

-- Original master-file statement 060
SELECT
    jl.journal_id,
    jl.line_number,
    coa.account_number,
    coa.account_name,
    jl.debit_amount,
    jl.credit_amount

FROM journal_lines AS jl

JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number

WHERE jl.journal_id = (
    SELECT journal_id
    FROM journal_lines
    WHERE account_number = 1500
    LIMIT 1
)

ORDER BY jl.line_number;

-- Original master-file statement 061
SELECT
    coa.account_name,
    COUNT(DISTINCT jl.journal_id) AS journal_entries,
    ROUND(SUM(jl.debit_amount), 2) AS total_debits,
    ROUND(SUM(jl.credit_amount), 2) AS total_credits

FROM journal_lines AS jl

JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number

WHERE jl.journal_id IN (
    SELECT DISTINCT journal_id
    FROM journal_lines
    WHERE account_number IN (1500, 1590, 5700)
)

GROUP BY
    coa.account_number,
    coa.account_name

ORDER BY coa.account_number;

-- Original master-file statement 069
SELECT
    e.entity_name,
    coa.account_name,
    ROUND(SUM(jl.credit_amount - jl.debit_amount), 2) AS revenue
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number
JOIN entities AS e
    ON je.entity_id = e.entity_id
WHERE je.status = 'Posted'
AND coa.account_type = 'Revenue'
GROUP BY
    e.entity_name,
    coa.account_number,
    coa.account_name
ORDER BY
    e.entity_name,
    coa.account_number;

-- Original master-file statement 070
SELECT
    e.entity_name,
    ROUND(SUM(jl.debit_amount - jl.credit_amount), 2) AS cost_of_goods_sold
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN entities AS e
    ON je.entity_id = e.entity_id
WHERE je.status = 'Posted'
AND jl.account_number = 5000
GROUP BY e.entity_name
ORDER BY e.entity_name;

-- Original master-file statement 071
SELECT
    e.entity_name,
    coa.account_name,
    ROUND(SUM(jl.debit_amount - jl.credit_amount), 2) AS expense
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number
JOIN entities AS e
    ON je.entity_id = e.entity_id
WHERE je.status = 'Posted'
AND coa.account_group = 'Operating Expense'
GROUP BY
    e.entity_name,
    coa.account_number,
    coa.account_name
ORDER BY
    e.entity_name,
    coa.account_number;

-- Original master-file statement 072
WITH account_activity AS (
    SELECT
        e.entity_name,
        coa.account_number,
        coa.account_group,
        SUM(jl.debit_amount - jl.credit_amount) AS net_activity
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
        coa.account_number,
        coa.account_group
),
income_summary AS (
    SELECT
        entity_name,
        SUM(CASE WHEN account_number IN (4000, 4100)
            THEN -net_activity ELSE 0 END) AS revenue,
        SUM(CASE WHEN account_number = 5000
            THEN net_activity ELSE 0 END) AS cogs,
        SUM(CASE WHEN account_group = 'Operating Expense'
            THEN net_activity ELSE 0 END) AS operating_expenses
    FROM account_activity
    GROUP BY entity_name
)
SELECT
    entity_name,
    ROUND(revenue, 2) AS revenue,
    ROUND(cogs, 2) AS cogs,
    ROUND(revenue - cogs, 2) AS gross_profit,
    ROUND(operating_expenses, 2) AS operating_expenses,
    ROUND(revenue - cogs - operating_expenses, 2) AS operating_income
FROM income_summary
ORDER BY entity_name;

-- Original master-file statement 073
SELECT
    e.entity_name,
    coa.account_number,
    coa.account_name,
    ROUND(SUM(jl.debit_amount - jl.credit_amount), 2) AS net_expense
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number
JOIN entities AS e
    ON je.entity_id = e.entity_id
WHERE je.status = 'Posted'
AND coa.account_number IN (5900, 6000, 6100)
GROUP BY
    e.entity_name,
    coa.account_number,
    coa.account_name
ORDER BY
    e.entity_name,
    coa.account_number;

-- Original master-file statement 074
WITH account_activity AS (
    SELECT
        e.entity_name,
        coa.account_number,
        coa.account_group,
        SUM(jl.debit_amount - jl.credit_amount) AS net_activity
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
        coa.account_number,
        coa.account_group
),
income_summary AS (
    SELECT
        entity_name,
        SUM(CASE WHEN account_number IN (4000, 4100)
            THEN -net_activity ELSE 0 END) AS revenue,
        SUM(CASE WHEN account_number = 5000
            THEN net_activity ELSE 0 END) AS cogs,
        SUM(CASE WHEN account_group = 'Operating Expense'
            THEN net_activity ELSE 0 END) AS operating_expenses,
        SUM(CASE WHEN account_number IN (5900, 6000, 6100)
            THEN net_activity ELSE 0 END) AS other_expenses
    FROM account_activity
    GROUP BY entity_name
)
SELECT
    entity_name,
    ROUND(revenue, 2) AS revenue,
    ROUND(revenue - cogs, 2) AS gross_profit,
    ROUND(operating_expenses, 2) AS operating_expenses,
    ROUND(revenue - cogs - operating_expenses, 2) AS operating_income,
    ROUND(other_expenses, 2) AS other_expenses,
    ROUND(revenue - cogs - operating_expenses - other_expenses, 2) AS net_income
FROM income_summary
ORDER BY entity_name;

-- Original master-file statement 075
SELECT
    e.entity_name,
    coa.account_number,
    coa.account_name,
    ROUND(
        CASE
            WHEN coa.account_number = 1590
                THEN SUM(jl.credit_amount - jl.debit_amount)
            ELSE SUM(jl.debit_amount - jl.credit_amount)
        END,
        2
    ) AS asset_balance
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number
JOIN entities AS e
    ON je.entity_id = e.entity_id
WHERE je.status = 'Posted'
AND coa.account_type = 'Asset'
GROUP BY
    e.entity_name,
    coa.account_number,
    coa.account_name
ORDER BY
    e.entity_name,
    coa.account_number;

-- Original master-file statement 076
SELECT
    e.entity_name,
    coa.account_number,
    coa.account_name,
    ROUND(SUM(jl.credit_amount - jl.debit_amount), 2) AS liability_balance
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number
JOIN entities AS e
    ON je.entity_id = e.entity_id
WHERE je.status = 'Posted'
AND coa.account_type = 'Liability'
GROUP BY
    e.entity_name,
    coa.account_number,
    coa.account_name
ORDER BY
    e.entity_name,
    coa.account_number;

-- Original master-file statement 077
SELECT
    e.entity_name,
    coa.account_number,
    coa.account_name,
    ROUND(SUM(jl.credit_amount - jl.debit_amount), 2) AS equity_balance
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number
JOIN entities AS e
    ON je.entity_id = e.entity_id
WHERE je.status = 'Posted'
AND coa.account_type = 'Equity'
GROUP BY
    e.entity_name,
    coa.account_number,
    coa.account_name
ORDER BY
    e.entity_name,
    coa.account_number;

-- Original master-file statement 078
WITH account_balances AS (
    SELECT
        e.entity_name,
        coa.account_type,
        coa.account_number,
        SUM(jl.debit_amount) - SUM(jl.credit_amount) AS net_balance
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
        coa.account_type,
        coa.account_number
),
entity_totals AS (
    SELECT
        entity_name,
        SUM(CASE
            WHEN account_type = 'Asset'
            THEN net_balance ELSE 0
        END) AS assets,
        SUM(CASE
            WHEN account_type = 'Liability'
            THEN -net_balance ELSE 0
        END) AS liabilities,
        SUM(CASE
            WHEN account_type = 'Equity'
            THEN -net_balance ELSE 0
        END) AS equity
    FROM account_balances
    GROUP BY entity_name
)
SELECT
    entity_name,
    ROUND(assets, 2) AS total_assets,
    ROUND(liabilities, 2) AS total_liabilities,
    ROUND(equity, 2) AS recorded_equity,
    ROUND(assets - liabilities - equity, 2) AS balance_sheet_difference
FROM entity_totals
ORDER BY entity_name;

-- Original master-file statement 079
SELECT
    e.entity_name,
    ROUND(SUM(jl.debit_amount), 2) AS total_cash_inflows,
    ROUND(SUM(jl.credit_amount), 2) AS total_cash_outflows,
    ROUND(
        SUM(jl.debit_amount) - SUM(jl.credit_amount),
        2
    ) AS net_cash_movement
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN entities AS e
    ON je.entity_id = e.entity_id
WHERE je.status = 'Posted'
AND jl.account_number = 1000
GROUP BY e.entity_name
ORDER BY e.entity_name;

-- Original master-file statement 080
SELECT
    cash_entry.account_number AS cash_account,
    other_account.account_number AS other_account,
    other_account.account_name,
    other_account.account_type,
    COUNT(DISTINCT je.journal_id) AS journal_entries,
    ROUND(SUM(cash_line.debit_amount), 2) AS cash_debits,
    ROUND(SUM(cash_line.credit_amount), 2) AS cash_credits
FROM journal_entries AS je
JOIN journal_lines AS cash_line
    ON je.journal_id = cash_line.journal_id
JOIN journal_lines AS cash_entry
    ON cash_line.journal_id = cash_entry.journal_id
JOIN journal_lines AS other_line
    ON je.journal_id = other_line.journal_id
JOIN chart_of_accounts AS other_account
    ON other_line.account_number = other_account.account_number
WHERE je.status = 'Posted'
AND cash_line.account_number = 1000
AND other_line.account_number <> 1000
GROUP BY
    cash_entry.account_number,
    other_account.account_number,
    other_account.account_name,
    other_account.account_type
ORDER BY journal_entries DESC;

-- Original master-file statement 081
SELECT
    other_account.account_number,
    other_account.account_name,
    other_account.account_type,
    COUNT(DISTINCT je.journal_id) AS journal_entries,
    ROUND(SUM(cash_line.debit_amount), 2) AS cash_debits,
    ROUND(SUM(cash_line.credit_amount), 2) AS cash_credits
FROM journal_entries AS je
JOIN journal_lines AS cash_line
    ON je.journal_id = cash_line.journal_id
JOIN journal_lines AS other_line
    ON je.journal_id = other_line.journal_id
JOIN chart_of_accounts AS other_account
    ON other_line.account_number = other_account.account_number
WHERE je.status = 'Posted'
AND cash_line.account_number = 1000
AND other_line.account_number <> 1000
GROUP BY
    other_account.account_number,
    other_account.account_name,
    other_account.account_type
ORDER BY journal_entries DESC;

-- Original master-file statement 082
SELECT
    je.journal_id,
    je.posting_date,
    je.description,
    coa.account_number,
    coa.account_name,
    jl.debit_amount,
    jl.credit_amount
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number
WHERE je.journal_id IN (
    SELECT journal_id
    FROM journal_lines
    WHERE account_number = 1000
)
ORDER BY je.journal_id
LIMIT 15;

-- Original master-file statement 083
SELECT
    je.description,
    COUNT(DISTINCT je.journal_id) AS journal_entries,
    ROUND(SUM(cash_line.debit_amount), 2) AS cash_inflows,
    ROUND(SUM(cash_line.credit_amount), 2) AS cash_outflows,
    ROUND(
        SUM(cash_line.debit_amount)
        - SUM(cash_line.credit_amount),
        2
    ) AS net_cash_movement
FROM journal_entries AS je
JOIN journal_lines AS cash_line
    ON je.journal_id = cash_line.journal_id
WHERE je.status = 'Posted'
AND cash_line.account_number = 1000
AND je.description = 'CashCollection journal entry'
GROUP BY je.description;

-- Original master-file statement 084
SELECT
    je.description,
    COUNT(DISTINCT je.journal_id) AS journal_entries,
    ROUND(SUM(cash_line.debit_amount), 2) AS cash_inflows,
    ROUND(SUM(cash_line.credit_amount), 2) AS cash_outflows,
    ROUND(
        SUM(cash_line.debit_amount)
        - SUM(cash_line.credit_amount),
        2
    ) AS net_cash_movement
FROM journal_entries AS je
JOIN journal_lines AS cash_line
    ON je.journal_id = cash_line.journal_id
WHERE je.status = 'Posted'
AND cash_line.account_number = 1000
AND je.description = 'FX journal entry'
GROUP BY je.description;

-- Original master-file statement 085
SELECT
    e.entity_name,
    je.description,
    COUNT(DISTINCT je.journal_id) AS journal_entries,
    ROUND(SUM(jl.debit_amount), 2) AS cash_inflows,
    ROUND(SUM(jl.credit_amount), 2) AS cash_outflows,
    ROUND(
        SUM(jl.debit_amount) - SUM(jl.credit_amount),
        2
    ) AS net_cash_movement
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN entities AS e
    ON je.entity_id = e.entity_id
WHERE je.status = 'Posted'
AND jl.account_number = 1000
GROUP BY
    e.entity_name,
    je.description
ORDER BY
    e.entity_name,
    je.description;

-- Original master-file statement 086
SELECT
    je.description,
    COUNT(DISTINCT je.journal_id) AS journal_entries,
    ROUND(SUM(jl.debit_amount), 2) AS cash_debits,
    ROUND(SUM(jl.credit_amount), 2) AS cash_credits
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
WHERE je.status = 'Posted'
AND jl.account_number = 1000
GROUP BY je.description

UNION ALL

SELECT
    'TOTAL' AS description,
    COUNT(DISTINCT je.journal_id),
    ROUND(SUM(jl.debit_amount), 2),
    ROUND(SUM(jl.credit_amount), 2)
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
WHERE je.status = 'Posted'
AND jl.account_number = 1000;

-- Original master-file statement 099
SELECT
    e.entity_name,
    strftime('%Y-%m', je.posting_date) AS reporting_month,

    ROUND(SUM(
        CASE
            WHEN coa.account_type = 'Revenue'
            THEN jl.credit_amount - jl.debit_amount
            ELSE 0
        END
    ), 2) AS revenue,

    ROUND(SUM(
        CASE
            WHEN coa.account_group = 'Cost of Revenue'
            THEN jl.debit_amount - jl.credit_amount
            ELSE 0
        END
    ), 2) AS cogs,

    ROUND(SUM(
        CASE
            WHEN coa.account_type = 'Revenue'
            THEN jl.credit_amount - jl.debit_amount
            WHEN coa.account_group = 'Cost of Revenue'
            THEN -(jl.debit_amount - jl.credit_amount)
            ELSE 0
        END
    ), 2) AS gross_profit,

    ROUND(SUM(
        CASE
            WHEN coa.account_group = 'Operating Expense'
            THEN jl.debit_amount - jl.credit_amount
            ELSE 0
        END
    ), 2) AS operating_expenses,

    ROUND(SUM(
        CASE
            WHEN coa.account_type = 'Other Income/Expense'
            THEN jl.debit_amount - jl.credit_amount
            ELSE 0
        END
    ), 2) AS other_expenses,

    ROUND(SUM(
        CASE
            WHEN coa.account_type = 'Revenue'
            THEN jl.credit_amount - jl.debit_amount
            WHEN coa.account_type IN ('Expense', 'Other Income/Expense')
            THEN -(jl.debit_amount - jl.credit_amount)
            ELSE 0
        END
    ), 2) AS net_income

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
    strftime('%Y-%m', je.posting_date)

ORDER BY
    e.entity_name,
    reporting_month;

-- Original master-file statement 100
WITH monthly_results AS (
    SELECT
        e.entity_name,
        strftime('%Y-%m', je.posting_date) AS reporting_month,

        SUM(
            CASE WHEN coa.account_type = 'Revenue'
            THEN jl.credit_amount - jl.debit_amount ELSE 0 END
        ) AS revenue,

        SUM(
            CASE WHEN coa.account_group = 'Cost of Revenue'
            THEN jl.debit_amount - jl.credit_amount ELSE 0 END
        ) AS cogs,

        SUM(
            CASE WHEN coa.account_group = 'Operating Expense'
            THEN jl.debit_amount - jl.credit_amount ELSE 0 END
        ) AS operating_expenses,

        SUM(
            CASE WHEN coa.account_type = 'Other Income/Expense'
            THEN jl.debit_amount - jl.credit_amount ELSE 0 END
        ) AS other_expenses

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
        strftime('%Y-%m', je.posting_date)
)

SELECT
    entity_name,
    reporting_month,
    ROUND(revenue, 2) AS revenue,
    ROUND(revenue - cogs, 2) AS gross_profit,

    ROUND(
        100.0 * (revenue - cogs) / NULLIF(revenue, 0), 2
    ) AS gross_margin_pct,

    ROUND(
        revenue - cogs - operating_expenses - other_expenses, 2
    ) AS net_income,

    ROUND(
        100.0 * (revenue - cogs - operating_expenses - other_expenses)
        / NULLIF(revenue, 0), 2
    ) AS net_margin_pct

FROM monthly_results
ORDER BY entity_name, reporting_month;

-- Original master-file statement 101
WITH monthly_revenue AS (
    SELECT
        e.entity_name,
        strftime('%Y-%m', je.posting_date) AS reporting_month,
        SUM(jl.credit_amount - jl.debit_amount) AS revenue
    FROM journal_entries AS je
    JOIN journal_lines AS jl
        ON je.journal_id = jl.journal_id
    JOIN chart_of_accounts AS coa
        ON jl.account_number = coa.account_number
    JOIN entities AS e
        ON je.entity_id = e.entity_id
    WHERE je.status = 'Posted'
      AND coa.account_type = 'Revenue'
    GROUP BY
        e.entity_name,
        strftime('%Y-%m', je.posting_date)
),
revenue_comparison AS (
    SELECT
        entity_name,
        reporting_month,
        revenue,
        LAG(revenue) OVER (
            PARTITION BY entity_name
            ORDER BY reporting_month
        ) AS previous_month_revenue
    FROM monthly_revenue
)
SELECT
    entity_name,
    reporting_month,
    ROUND(revenue, 2) AS current_revenue,
    ROUND(previous_month_revenue, 2) AS previous_month_revenue,
    ROUND(revenue - previous_month_revenue, 2) AS revenue_change,
    ROUND(
        100.0 * (revenue - previous_month_revenue)
        / NULLIF(previous_month_revenue, 0),
        2
    ) AS revenue_change_pct
FROM revenue_comparison
ORDER BY entity_name, reporting_month;

-- Original master-file statement 102
SELECT
    e.entity_name,
    strftime('%Y-%m', je.posting_date) AS reporting_month,
    coa.account_name AS expense_category,
    ROUND(SUM(jl.debit_amount - jl.credit_amount), 2) AS expense_amount

FROM journal_entries AS je

JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id

JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number

JOIN entities AS e
    ON je.entity_id = e.entity_id

WHERE je.status = 'Posted'
AND coa.account_group = 'Operating Expense'

GROUP BY
    e.entity_name,
    strftime('%Y-%m', je.posting_date),
    coa.account_number,
    coa.account_name

ORDER BY
    e.entity_name,
    reporting_month,
    expense_amount DESC;

-- Original master-file statement 103
SELECT
    e.entity_name,

    ROUND(SUM(
        CASE WHEN coa.account_type = 'Revenue'
        THEN jl.credit_amount - jl.debit_amount ELSE 0 END
    ), 2) AS total_revenue,

    ROUND(SUM(
        CASE WHEN coa.account_group = 'Cost of Revenue'
        THEN jl.debit_amount - jl.credit_amount ELSE 0 END
    ), 2) AS total_cogs,

    ROUND(SUM(
        CASE WHEN coa.account_type = 'Revenue'
        THEN jl.credit_amount - jl.debit_amount
        WHEN coa.account_group = 'Cost of Revenue'
        THEN -(jl.debit_amount - jl.credit_amount)
        ELSE 0 END
    ), 2) AS gross_profit,

    ROUND(SUM(
        CASE WHEN coa.account_group = 'Operating Expense'
        THEN jl.debit_amount - jl.credit_amount ELSE 0 END
    ), 2) AS operating_expenses,

    ROUND(SUM(
        CASE WHEN coa.account_type = 'Revenue'
        THEN jl.credit_amount - jl.debit_amount
        WHEN coa.account_type IN ('Expense', 'Other Income/Expense')
        THEN -(jl.debit_amount - jl.credit_amount)
        ELSE 0 END
    ), 2) AS net_income,

    ROUND(
        100.0 * SUM(
            CASE WHEN coa.account_type = 'Revenue'
            THEN jl.credit_amount - jl.debit_amount
            WHEN coa.account_group = 'Cost of Revenue'
            THEN -(jl.debit_amount - jl.credit_amount)
            ELSE 0 END
        ) / NULLIF(SUM(
            CASE WHEN coa.account_type = 'Revenue'
            THEN jl.credit_amount - jl.debit_amount ELSE 0 END
        ), 0), 2
    ) AS gross_margin_pct

FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number
JOIN entities AS e
    ON je.entity_id = e.entity_id

WHERE je.status = 'Posted'

GROUP BY e.entity_name
ORDER BY total_revenue DESC;

-- Original master-file statement 104
WITH months AS (
    SELECT DISTINCT
        strftime('%Y-%m', posting_date) AS reporting_month,
        date(posting_date, 'start of month', '+1 month', '-1 day') AS month_end
    FROM journal_entries
    WHERE status = 'Posted'
),
monthly_balances AS (
    SELECT
        e.entity_name,
        m.reporting_month,
        coa.account_number,
        coa.account_name,
        coa.account_type,
        coa.normal_balance,

        SUM(jl.debit_amount - jl.credit_amount) AS net_activity

    FROM months AS m
    CROSS JOIN entities AS e
    JOIN journal_entries AS je
        ON je.entity_id = e.entity_id
       AND je.status = 'Posted'
       AND je.posting_date <= m.month_end

    JOIN journal_lines AS jl
        ON jl.journal_id = je.journal_id

    JOIN chart_of_accounts AS coa
        ON coa.account_number = jl.account_number

    WHERE coa.account_type IN ('Asset', 'Liability', 'Equity')

    GROUP BY
        e.entity_name,
        m.reporting_month,
        coa.account_number,
        coa.account_name,
        coa.account_type,
        coa.normal_balance
)

SELECT
    entity_name,
    reporting_month,
    account_number,
    account_name,
    account_type,

    ROUND(
        CASE
            WHEN normal_balance = 'Debit'
                THEN net_activity
            ELSE -net_activity
        END,
        2
    ) AS ending_balance

FROM monthly_balances
ORDER BY
    entity_name,
    reporting_month,
    account_number;

-- Original master-file statement 105
SELECT
    coa.account_number,
    coa.account_name,
    COUNT(DISTINCT je.entity_id) AS entities_with_activity,
    COUNT(DISTINCT strftime('%Y-%m', je.posting_date)) AS months_with_activity,
    COUNT(*) AS journal_lines
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number
WHERE je.status = 'Posted'
AND coa.account_type IN ('Asset', 'Liability', 'Equity')
GROUP BY coa.account_number, coa.account_name
ORDER BY coa.account_number;

