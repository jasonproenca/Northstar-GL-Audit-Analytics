-- Working Capital and Counterparty Analysis
-- Northstar Industries | General Ledger Audit Analytics
-- Source: Northstar_Master_SQL.sql
-- Original SQL statements are preserved; only grouped into topical files.
-- Contents: Customer revenue, accounts receivable balances and aging proxies, vendor balances, and accounts payable concentration.
-- Note: Run against the clean original SQLite database unless a test specifically
-- states that it belongs in the separate exception-testing database.

-- Original master-file statement 110
WITH customer_revenue AS (
    SELECT
        e.entity_name,
        jl.customer_id,
        SUM(jl.credit_amount - jl.debit_amount) AS revenue

    FROM journal_entries AS je
    JOIN journal_lines AS jl
        ON je.journal_id = jl.journal_id
    JOIN entities AS e
        ON je.entity_id = e.entity_id

    WHERE je.status = 'Posted'
    AND jl.account_number IN (4000, 4100)
    AND jl.customer_id IS NOT NULL

    GROUP BY
        e.entity_name,
        jl.customer_id
),

ranked_customers AS (
    SELECT
        entity_name,
        customer_id,
        revenue,

        SUM(revenue) OVER (
            PARTITION BY entity_name
        ) AS entity_revenue,

        RANK() OVER (
            PARTITION BY entity_name
            ORDER BY revenue DESC
        ) AS customer_rank

    FROM customer_revenue
)

SELECT
    entity_name,
    customer_id,
    ROUND(revenue, 2) AS customer_revenue,

    ROUND(
        100.0 * revenue / NULLIF(entity_revenue, 0), 2
    ) AS revenue_percentage,

    customer_rank

FROM ranked_customers

ORDER BY entity_name, customer_rank;

-- Original master-file statement 111
WITH customer_revenue AS (
    SELECT
        e.entity_name,
        jl.customer_id,
        SUM(jl.credit_amount - jl.debit_amount) AS revenue

    FROM journal_entries AS je
    JOIN journal_lines AS jl
        ON je.journal_id = jl.journal_id
    JOIN entities AS e
        ON je.entity_id = e.entity_id

    WHERE je.status = 'Posted'
    AND jl.account_number IN (4000, 4100)
    AND jl.customer_id IS NOT NULL

    GROUP BY
        e.entity_name,
        jl.customer_id
)

SELECT
    entity_name,
    customer_id,
    ROUND(revenue, 2) AS customer_revenue

FROM customer_revenue

ORDER BY revenue DESC
LIMIT 10;

-- Original master-file statement 112
WITH customer_revenue AS (
    SELECT
        jl.customer_id,
        SUM(jl.credit_amount - jl.debit_amount) AS revenue
    FROM journal_entries AS je
    JOIN journal_lines AS jl
        ON je.journal_id = jl.journal_id
    WHERE je.status = 'Posted'
      AND jl.account_number IN (4000, 4100)
      AND jl.customer_id IS NOT NULL
    GROUP BY jl.customer_id
),

ranked_customers AS (
    SELECT
        customer_id,
        revenue,
        RANK() OVER (ORDER BY revenue DESC) AS customer_rank
    FROM customer_revenue
)

SELECT
    ROUND(SUM(revenue), 2) AS top_10_revenue,
    ROUND(
        100.0 * SUM(revenue) /
        (SELECT SUM(credit_amount - debit_amount)
         FROM journal_lines
         WHERE account_number IN (4000, 4100)),
        2
    ) AS top_10_revenue_percentage
FROM ranked_customers
WHERE customer_rank <= 10;

-- Original master-file statement 113
SELECT
    e.entity_name,
    jl.customer_id,

    ROUND(SUM(jl.debit_amount - jl.credit_amount), 2)
        AS net_ar_balance,

    CASE
        WHEN julianday('2025-12-31') - julianday(MAX(je.posting_date)) <= 30
            THEN '0-30 Days'
        WHEN julianday('2025-12-31') - julianday(MAX(je.posting_date)) <= 60
            THEN '31-60 Days'
        WHEN julianday('2025-12-31') - julianday(MAX(je.posting_date)) <= 90
            THEN '61-90 Days'
        ELSE '90+ Days'
    END AS aging_bucket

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

ORDER BY net_ar_balance DESC;

-- Original master-file statement 114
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

    GROUP BY e.entity_name, jl.customer_id

    HAVING SUM(jl.debit_amount - jl.credit_amount) > 0
),

aging AS (
    SELECT
        CASE
            WHEN days_outstanding <= 30 THEN '0-30 Days'
            WHEN days_outstanding <= 60 THEN '31-60 Days'
            WHEN days_outstanding <= 90 THEN '61-90 Days'
            ELSE '90+ Days'
        END AS aging_bucket,
        ar_balance
    FROM customer_ar
)

SELECT
    aging_bucket,
    COUNT(*) AS customer_count,
    ROUND(SUM(ar_balance), 2) AS total_ar,
    ROUND(
        100.0 * SUM(ar_balance) /
        (SELECT SUM(ar_balance) FROM customer_ar),
        2
    ) AS percentage_of_ar

FROM aging

GROUP BY aging_bucket

ORDER BY
    CASE aging_bucket
        WHEN '0-30 Days' THEN 1
        WHEN '31-60 Days' THEN 2
        WHEN '61-90 Days' THEN 3
        ELSE 4
    END;

-- Original master-file statement 115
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

    GROUP BY e.entity_name, jl.customer_id

    HAVING SUM(jl.debit_amount - jl.credit_amount) > 0
)

SELECT
    entity_name,
    customer_id,
    ROUND(ar_balance, 2) AS ar_balance,
    CAST(days_outstanding AS INTEGER) AS days_outstanding

FROM customer_ar

WHERE days_outstanding > 90

ORDER BY ar_balance DESC

LIMIT 15;

-- Original master-file statement 116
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

    GROUP BY e.entity_name, jl.customer_id

    HAVING SUM(jl.debit_amount - jl.credit_amount) > 0
)

SELECT
    entity_name,

    ROUND(SUM(ar_balance), 2) AS total_ar,

    ROUND(
        SUM(CASE
            WHEN days_outstanding > 90 THEN ar_balance
            ELSE 0
        END), 2
    ) AS ar_over_90_days,

    ROUND(
        100.0 * SUM(CASE
            WHEN days_outstanding > 90 THEN ar_balance
            ELSE 0
        END) / SUM(ar_balance), 2
    ) AS percentage_over_90_days

FROM customer_ar

GROUP BY entity_name
ORDER BY total_ar DESC;

-- Original master-file statement 117
SELECT
    e.entity_name,
    jl.vendor_id,

    ROUND(
        SUM(jl.credit_amount - jl.debit_amount), 2
    ) AS ap_balance

FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN entities AS e
    ON je.entity_id = e.entity_id

WHERE je.status = 'Posted'
  AND jl.account_number = 2000
  AND jl.vendor_id IS NOT NULL

GROUP BY
    e.entity_name,
    jl.vendor_id

HAVING SUM(jl.credit_amount - jl.debit_amount) > 0

ORDER BY ap_balance DESC
LIMIT 15;

-- Original master-file statement 118
WITH vendor_ap AS (
    SELECT
        e.entity_name,
        jl.vendor_id,
        SUM(jl.credit_amount - jl.debit_amount) AS ap_balance

    FROM journal_entries AS je
    JOIN journal_lines AS jl
        ON je.journal_id = jl.journal_id
    JOIN entities AS e
        ON je.entity_id = e.entity_id

    WHERE je.status = 'Posted'
      AND jl.account_number = 2000
      AND jl.vendor_id IS NOT NULL

    GROUP BY e.entity_name, jl.vendor_id

    HAVING SUM(jl.credit_amount - jl.debit_amount) > 0
),

ranked_vendors AS (
    SELECT
        entity_name,
        vendor_id,
        ap_balance,

        SUM(ap_balance) OVER (
            PARTITION BY entity_name
        ) AS total_vendor_ap,

        ROW_NUMBER() OVER (
            PARTITION BY entity_name
            ORDER BY ap_balance DESC
        ) AS vendor_rank

    FROM vendor_ap
)

SELECT
    entity_name,

    ROUND(MAX(total_vendor_ap), 2) AS total_vendor_ap,

    ROUND(
        SUM(CASE
            WHEN vendor_rank <= 5 THEN ap_balance
            ELSE 0
        END), 2
    ) AS top_5_vendor_ap,

    ROUND(
        100.0 * SUM(CASE
            WHEN vendor_rank <= 5 THEN ap_balance
            ELSE 0
        END) / MAX(total_vendor_ap), 2
    ) AS top_5_percentage

FROM ranked_vendors

GROUP BY entity_name
ORDER BY entity_name;

