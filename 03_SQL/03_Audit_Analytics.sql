-- Audit Analytics and Internal Controls
-- Northstar Industries | General Ledger Audit Analytics
-- Source: Northstar_Master_SQL.sql
-- Original SQL statements are preserved; only grouped into topical files.
-- Contents: Segregation of duties, manual and weekend entries, month-end activity, threshold screening, Benford analysis, classification tests, user activity, and audit findings.
-- Note: Run against the clean original SQLite database unless a test specifically
-- states that it belongs in the separate exception-testing database.

-- Original master-file statement 012
SELECT
    je.journal_id,
    je.entity_id,
    je.posting_date,
    je.preparer_id,
    preparer.user_name AS preparer_name,
    je.approver_id,
    approver.user_name AS approver_name
FROM journal_entries AS je
JOIN users AS preparer
    ON je.preparer_id = preparer.user_id
JOIN users AS approver
    ON je.approver_id = approver.user_id
WHERE je.preparer_id = je.approver_id
ORDER BY je.posting_date;

-- Original master-file statement 013
SELECT
    COUNT(*) AS sod_exceptions,
    COUNT(DISTINCT preparer_id) AS employees_involved
FROM journal_entries
WHERE preparer_id = approver_id;

-- Original master-file statement 014
SELECT
    journal_id,
    entity_id,
    posting_date,
    description,
    preparer_id,
    is_manual
FROM journal_entries
WHERE strftime('%w', posting_date) IN ('0', '6')
ORDER BY posting_date;

-- Original master-file statement 015
SELECT
    COUNT(*) AS manual_weekend_entries,
    COUNT(DISTINCT preparer_id) AS employees_involved
FROM journal_entries
WHERE strftime('%w', posting_date) IN ('0', '6')
AND is_manual = 1;

-- Original master-file statement 016
SELECT
    CASE
        WHEN strftime('%w', posting_date) IN ('0', '6')
        THEN 'Weekend'
        ELSE 'Weekday'
    END AS posting_day,
    COUNT(*) AS total_entries,
    COUNT(DISTINCT preparer_id) AS employees,
    ROUND(100.0 * COUNT(*) /
        (SELECT COUNT(*)
         FROM journal_entries
         WHERE is_manual = 1), 2) AS percentage_of_manual_entries
FROM journal_entries
WHERE is_manual = 1
GROUP BY posting_day;

-- Original master-file statement 017
SELECT
    journal_id,
    entity_id,
    posting_date,
    description,
    preparer_id,
    approver_id
FROM journal_entries
WHERE is_manual = 1
AND CAST(strftime('%d', posting_date) AS INTEGER) >= 28
ORDER BY posting_date;

-- Original master-file statement 018
SELECT
    je.journal_id,
    je.entity_id,
    je.posting_date,
    je.description,
    SUM(jl.debit_amount) AS journal_amount,
    je.preparer_id,
    je.is_manual
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
GROUP BY
    je.journal_id,
    je.entity_id,
    je.posting_date,
    je.description,
    je.preparer_id,
    je.is_manual
HAVING SUM(jl.debit_amount) > 50000
ORDER BY journal_amount DESC;

-- Original master-file statement 019
SELECT
    COUNT(*) AS large_journal_entries,
    ROUND(AVG(journal_amount), 2) AS average_amount,
    ROUND(MAX(journal_amount), 2) AS largest_amount
FROM (
    SELECT
        journal_id,
        SUM(debit_amount) AS journal_amount
    FROM journal_lines
    GROUP BY journal_id
    HAVING SUM(debit_amount) > 50000
);

-- Original master-file statement 020
SELECT
    vendor_id,
    line_reference,
    COUNT(*) AS occurrences
FROM journal_lines
WHERE vendor_id IS NOT NULL
AND line_reference IS NOT NULL
GROUP BY
    vendor_id,
    line_reference
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;

-- Original master-file statement 021
SELECT
    je.journal_id,
    je.entity_id,
    je.posting_date,
    SUM(jl.debit_amount) AS journal_amount,
    je.preparer_id,
    je.approver_id
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
GROUP BY
    je.journal_id,
    je.entity_id,
    je.posting_date,
    je.preparer_id,
    je.approver_id
HAVING SUM(jl.debit_amount) BETWEEN 45000 AND 49999.99
ORDER BY journal_amount DESC;

-- Original master-file statement 022
SELECT
    je.journal_id,
    je.entity_id,
    je.posting_date,
    SUM(jl.debit_amount) AS journal_amount,
    je.preparer_id,
    je.is_manual
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
GROUP BY
    je.journal_id,
    je.entity_id,
    je.posting_date,
    je.preparer_id,
    je.is_manual
HAVING SUM(jl.debit_amount) >= 10000
AND SUM(jl.debit_amount) % 1000 = 0
ORDER BY journal_amount DESC;

-- Original master-file statement 023
SELECT
    jl1.account_number AS debit_account,
    debit_coa.account_name AS debit_account_name,
    jl2.account_number AS credit_account,
    credit_coa.account_name AS credit_account_name,
    COUNT(DISTINCT jl1.journal_id) AS transaction_count
FROM journal_lines AS jl1
JOIN journal_lines AS jl2
    ON jl1.journal_id = jl2.journal_id
JOIN chart_of_accounts AS debit_coa
    ON jl1.account_number = debit_coa.account_number
JOIN chart_of_accounts AS credit_coa
    ON jl2.account_number = credit_coa.account_number
WHERE jl1.debit_amount > 0
AND jl2.credit_amount > 0
GROUP BY
    jl1.account_number,
    jl2.account_number
ORDER BY transaction_count ASC;

-- Original master-file statement 024
SELECT
    CAST(
        SUBSTR(
            CAST(ABS(debit_amount) AS TEXT),
            1,
            1
        ) AS INTEGER
    ) AS first_digit,
    COUNT(*) AS transaction_count
FROM journal_lines
WHERE debit_amount > 0
GROUP BY first_digit
ORDER BY first_digit;

-- Original master-file statement 025
SELECT
    first_digit,
    transaction_count,
    ROUND(
        100.0 * transaction_count /
        SUM(transaction_count) OVER (),
        2
    ) AS actual_percentage
FROM (
    SELECT
        CAST(
            SUBSTR(CAST(debit_amount AS TEXT), 1, 1)
            AS INTEGER
        ) AS first_digit,
        COUNT(*) AS transaction_count
    FROM journal_lines
    WHERE debit_amount > 0
    GROUP BY first_digit
)
ORDER BY first_digit;

-- Original master-file statement 026
WITH digit_counts AS (
    SELECT
        CAST(SUBSTR(CAST(debit_amount AS TEXT), 1, 1) AS INTEGER) AS first_digit,
        COUNT(*) AS actual_count
    FROM journal_lines
    WHERE debit_amount > 0
    GROUP BY first_digit
),
total AS (
    SELECT SUM(actual_count) AS total_count
    FROM digit_counts
),
benford AS (
    SELECT 1 AS digit, 30.103 AS expected_pct UNION ALL
    SELECT 2, 17.609 UNION ALL
    SELECT 3, 12.494 UNION ALL
    SELECT 4, 9.691 UNION ALL
    SELECT 5, 7.918 UNION ALL
    SELECT 6, 6.695 UNION ALL
    SELECT 7, 5.799 UNION ALL
    SELECT 8, 5.115 UNION ALL
    SELECT 9, 4.576
)
SELECT
    b.digit,
    d.actual_count,
    ROUND(100.0 * d.actual_count / t.total_count, 2) AS actual_pct,
    b.expected_pct,
    ROUND(
        (100.0 * d.actual_count / t.total_count) - b.expected_pct,
        2
    ) AS percentage_point_difference
FROM benford AS b
JOIN digit_counts AS d
    ON b.digit = d.first_digit
CROSS JOIN total AS t
ORDER BY b.digit;

-- Original master-file statement 027
WITH journal_totals AS (
    SELECT
        journal_id,
        SUM(debit_amount) AS journal_amount
    FROM journal_lines
    GROUP BY journal_id
),
digit_counts AS (
    SELECT
        CAST(
            SUBSTR(
                CAST(ABS(journal_amount) AS TEXT),
                1, 1
            ) AS INTEGER
        ) AS first_digit,
        COUNT(*) AS actual_count
    FROM journal_totals
    WHERE journal_amount > 0
    GROUP BY first_digit
),
total AS (
    SELECT SUM(actual_count) AS total_count
    FROM digit_counts
),
benford AS (
    SELECT 1 AS digit, 30.103 AS expected_pct UNION ALL
    SELECT 2, 17.609 UNION ALL
    SELECT 3, 12.494 UNION ALL
    SELECT 4, 9.691 UNION ALL
    SELECT 5, 7.918 UNION ALL
    SELECT 6, 6.695 UNION ALL
    SELECT 7, 5.799 UNION ALL
    SELECT 8, 5.115 UNION ALL
    SELECT 9, 4.576
)
SELECT
    b.digit,
    d.actual_count,
    ROUND(100.0 * d.actual_count / t.total_count, 2) AS actual_pct,
    b.expected_pct,
    ROUND(
        (100.0 * d.actual_count / t.total_count)
        - b.expected_pct, 2
    ) AS percentage_point_difference
FROM benford AS b
JOIN digit_counts AS d
    ON b.digit = d.first_digit
CROSS JOIN total AS t
ORDER BY b.digit;

-- Original master-file statement 028
SELECT
    journal_id,
    entity_id,
    posting_date,
    description,
    preparer_id,
    approver_id
FROM journal_entries
WHERE is_manual = 1
AND posting_date >= date(
    posting_date,
    'start of month',
    '+1 month',
    '-3 days'
)
AND posting_date <= date(
    posting_date,
    'start of month',
    '+1 month',
    '-1 day'
)
ORDER BY posting_date;

-- Original master-file statement 029
SELECT
    COUNT(*) AS manual_final_three_day_entries,
    COUNT(DISTINCT preparer_id) AS employees_involved,
    COUNT(DISTINCT entity_id) AS entities_involved
FROM journal_entries
WHERE is_manual = 1
AND posting_date >= date(
    posting_date,
    'start of month',
    '+1 month',
    '-3 days'
)
AND posting_date <= date(
    posting_date,
    'start of month',
    '+1 month',
    '-1 day'
);

-- Original master-file statement 030
SELECT
    coa.account_number,
    coa.account_name,
    coa.account_type,
    COUNT(DISTINCT je.journal_id) AS journal_entries,
    ROUND(SUM(jl.debit_amount), 2) AS total_debits,
    ROUND(SUM(jl.credit_amount), 2) AS total_credits
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number
WHERE je.is_manual = 1
AND je.posting_date >= date(
    je.posting_date,
    'start of month',
    '+1 month',
    '-3 days'
)
AND je.posting_date <= date(
    je.posting_date,
    'start of month',
    '+1 month',
    '-1 day'
)
GROUP BY
    coa.account_number,
    coa.account_name,
    coa.account_type
ORDER BY journal_entries DESC;

-- Original master-file statement 031
SELECT
    je.preparer_id,
    u.user_name,
    COUNT(DISTINCT je.journal_id) AS journal_entries,
    ROUND(SUM(jl.debit_amount), 2) AS total_amount
FROM journal_entries AS je
JOIN users AS u
    ON je.preparer_id = u.user_id
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
WHERE je.is_manual = 1
AND je.posting_date >= date(
    je.posting_date,
    'start of month',
    '+1 month',
    '-3 days'
)
AND je.posting_date <= date(
    je.posting_date,
    'start of month',
    '+1 month',
    '-1 day'
)
GROUP BY
    je.preparer_id,
    u.user_name
ORDER BY journal_entries DESC;

-- Original master-file statement 032
SELECT
    COUNT(*) AS self_approved_entries,
    COUNT(DISTINCT preparer_id) AS employees_involved,
    SUM(CASE WHEN is_manual = 1 THEN 1 ELSE 0 END)
        AS manual_self_approved_entries
FROM journal_entries
WHERE preparer_id = approver_id;

-- Original master-file statement 033
SELECT
    journal_id,
    entity_id,
    posting_date,
    description,
    preparer_id,
    approver_id,
    is_manual
FROM journal_entries
WHERE preparer_id = approver_id
AND is_manual = 1
AND posting_date >= date(
    posting_date,
    'start of month',
    '+1 month',
    '-3 days'
)
AND posting_date <= date(
    posting_date,
    'start of month',
    '+1 month',
    '-1 day'
)
ORDER BY posting_date;

-- Original master-file statement 034
PRAGMA table_info(journal_entries);

-- Original master-file statement 035
SELECT
    journal_id,
    entity_id,
    document_date,
    posting_date,
    CAST(
        julianday(posting_date) - julianday(document_date)
        AS INTEGER
    ) AS days_between,
    description,
    journal_type,
    is_manual
FROM journal_entries
WHERE julianday(posting_date) - julianday(document_date) > 30
ORDER BY days_between DESC;

-- Original master-file statement 036
SELECT
    journal_id,
    entity_id,
    document_date,
    posting_date,
    fiscal_year,
    fiscal_period,
    description,
    journal_type,
    is_manual
FROM journal_entries
WHERE strftime('%Y-%m', document_date)
    <> strftime('%Y-%m', posting_date)
ORDER BY document_date;

-- Original master-file statement 037
SELECT
    preparer_id,
    COUNT(*) AS entries_below_threshold,
    ROUND(AVG(entry_amount), 2) AS average_amount,
    ROUND(MAX(entry_amount), 2) AS largest_amount
FROM (
    SELECT
        je.journal_id,
        je.preparer_id,
        SUM(jl.debit_amount) AS entry_amount
    FROM journal_entries AS je
    JOIN journal_lines AS jl
        ON je.journal_id = jl.journal_id
    GROUP BY
        je.journal_id,
        je.preparer_id
    HAVING SUM(jl.debit_amount) >= 45000
       AND SUM(jl.debit_amount) < 50000
)
GROUP BY preparer_id
ORDER BY entries_below_threshold DESC;

-- Original master-file statement 038
SELECT
    journal_id,
    entity_id,
    posting_date,
    description,
    preparer_id,
    approver_id,
    is_manual
FROM journal_entries
WHERE LOWER(description) LIKE '%adjust%'
   OR LOWER(description) LIKE '%correction%'
   OR LOWER(description) LIKE '%reclass%'
   OR LOWER(description) LIKE '%misc%'
   OR LOWER(description) LIKE '%true-up%'
ORDER BY posting_date;

-- Original master-file statement 039
SELECT
    je.preparer_id,
    u.user_name,
    COUNT(*) AS total_entries,
    SUM(CASE WHEN je.is_manual = 1 THEN 1 ELSE 0 END)
        AS manual_entries,
    ROUND(
        100.0 * SUM(CASE WHEN je.is_manual = 1 THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS manual_percentage
FROM journal_entries AS je
JOIN users AS u
    ON je.preparer_id = u.user_id
GROUP BY
    je.preparer_id,
    u.user_name
ORDER BY total_entries DESC;

-- Original master-file statement 040
SELECT
    debit_coa.account_name AS debit_account,
    credit_coa.account_name AS credit_account,
    COUNT(DISTINCT jl1.journal_id) AS journal_entries
FROM journal_lines AS jl1
JOIN journal_lines AS jl2
    ON jl1.journal_id = jl2.journal_id
JOIN chart_of_accounts AS debit_coa
    ON jl1.account_number = debit_coa.account_number
JOIN chart_of_accounts AS credit_coa
    ON jl2.account_number = credit_coa.account_number
WHERE jl1.debit_amount > 0
AND jl2.credit_amount > 0
GROUP BY
    debit_coa.account_name,
    credit_coa.account_name
ORDER BY journal_entries DESC;

-- Original master-file statement 041
SELECT
    je.journal_id,
    je.posting_date,
    je.description,
    je.preparer_id,
    debit_coa.account_name AS debit_account,
    credit_coa.account_name AS credit_account,
    jl1.debit_amount AS debit_amount,
    jl2.credit_amount AS credit_amount
FROM journal_entries AS je
JOIN journal_lines AS jl1
    ON je.journal_id = jl1.journal_id
JOIN journal_lines AS jl2
    ON je.journal_id = jl2.journal_id
JOIN chart_of_accounts AS debit_coa
    ON jl1.account_number = debit_coa.account_number
JOIN chart_of_accounts AS credit_coa
    ON jl2.account_number = credit_coa.account_number
WHERE jl1.debit_amount > 0
AND jl2.credit_amount > 0
AND (
    debit_coa.account_type = 'Revenue'
    OR credit_coa.account_type = 'Expense'
)
ORDER BY je.posting_date;

-- Original master-file statement 062
SELECT
    journal_id,
    SUM(CASE
        WHEN account_number = 5700 THEN debit_amount
        ELSE 0
    END) AS depreciation_expense,
    SUM(CASE
        WHEN account_number = 1590 THEN credit_amount
        ELSE 0
    END) AS accumulated_depreciation_credit,
    SUM(CASE
        WHEN account_number = 1500 THEN credit_amount
        ELSE 0
    END) AS ppe_credit
FROM journal_lines
GROUP BY journal_id
HAVING SUM(CASE
    WHEN account_number = 5700 THEN debit_amount
    ELSE 0
END) > 0
AND (
    ABS(
        SUM(CASE WHEN account_number = 1590 THEN credit_amount ELSE 0 END)
        - SUM(CASE WHEN account_number = 5700 THEN debit_amount ELSE 0 END) * 0.90
    ) > 0.01
    OR
    ABS(
        SUM(CASE WHEN account_number = 1500 THEN credit_amount ELSE 0 END)
        - SUM(CASE WHEN account_number = 5700 THEN debit_amount ELSE 0 END) * 0.10
    ) > 0.01
);

-- Original master-file statement 063
SELECT
    je.journal_id,
    e.entity_name,
    je.posting_date,
    je.description,
    je.journal_type,
    jl.debit_amount,
    jl.credit_amount
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN entities AS e
    ON je.entity_id = e.entity_id
WHERE jl.account_number = 2100
AND je.status = 'Posted'
ORDER BY e.entity_name, je.posting_date;

-- Original master-file statement 064
SELECT
    coa.account_name,
    COUNT(DISTINCT jl.journal_id) AS journal_entries,
    ROUND(SUM(jl.debit_amount), 2) AS total_debits,
    ROUND(SUM(jl.credit_amount), 2) AS total_credits
FROM journal_lines AS jl
JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number
WHERE jl.journal_id IN (
    SELECT journal_id
    FROM journal_lines
    WHERE account_number = 2100
)
GROUP BY coa.account_number, coa.account_name
ORDER BY coa.account_number;

-- Original master-file statement 065
SELECT
    e.entity_name,
    COUNT(DISTINCT jl.journal_id) AS journal_entries,
    ROUND(SUM(jl.debit_amount), 2) AS total_debits,
    ROUND(SUM(jl.credit_amount), 2) AS total_credits
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN entities AS e
    ON je.entity_id = e.entity_id
WHERE jl.account_number = 2100
AND je.status = 'Posted'
GROUP BY e.entity_name
ORDER BY e.entity_name;

-- Original master-file statement 066
WITH account_balances AS (
    SELECT
        coa.account_number,
        coa.account_name,
        coa.account_type,
        coa.normal_balance,
        SUM(jl.debit_amount) - SUM(jl.credit_amount) AS net_balance
    FROM journal_entries AS je
    JOIN journal_lines AS jl
        ON je.journal_id = jl.journal_id
    JOIN chart_of_accounts AS coa
        ON jl.account_number = coa.account_number
    WHERE je.status = 'Posted'
    GROUP BY
        coa.account_number,
        coa.account_name,
        coa.account_type,
        coa.normal_balance
)
SELECT
    account_number,
    account_name,
    account_type,
    normal_balance,
    ROUND(net_balance, 2) AS net_balance,
    CASE
        WHEN normal_balance = 'Debit' AND net_balance < 0
            THEN 'Abnormal credit balance'
        WHEN normal_balance = 'Credit' AND net_balance > 0
            THEN 'Abnormal debit balance'
        ELSE 'Normal'
    END AS balance_status
FROM account_balances
ORDER BY
    CASE
        WHEN normal_balance = 'Debit' AND net_balance < 0 THEN 1
        WHEN normal_balance = 'Credit' AND net_balance > 0 THEN 1
        ELSE 2
    END,
    account_number;

-- Original master-file statement 067
SELECT
    account_number,
    account_name,
    account_type,
    account_group,
    normal_balance
FROM chart_of_accounts
ORDER BY account_number;

-- Original master-file statement 068
SELECT
    coa.account_number,
    coa.account_name,
    coa.account_type,
    coa.account_group
FROM chart_of_accounts AS coa
LEFT JOIN journal_lines AS jl
    ON coa.account_number = jl.account_number
LEFT JOIN journal_entries AS je
    ON jl.journal_id = je.journal_id
    AND je.status = 'Posted'
GROUP BY
    coa.account_number,
    coa.account_name,
    coa.account_type,
    coa.account_group
HAVING COUNT(je.journal_id) = 0
ORDER BY coa.account_number;

-- Original master-file statement 087
SELECT
    je.preparer_id,
    COUNT(DISTINCT je.journal_id) AS self_approved_entries,
    ROUND(SUM(jl.debit_amount), 2) AS total_debit_amount,
    ROUND(AVG(entry_totals.entry_amount), 2) AS average_entry_amount,
    ROUND(MAX(entry_totals.entry_amount), 2) AS largest_entry
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN (
    SELECT
        journal_id,
        SUM(debit_amount) AS entry_amount
    FROM journal_lines
    GROUP BY journal_id
) AS entry_totals
    ON je.journal_id = entry_totals.journal_id
WHERE je.preparer_id = je.approver_id
GROUP BY je.preparer_id;

-- Original master-file statement 088
WITH entry_totals AS (
    SELECT
        journal_id,
        SUM(debit_amount) AS entry_amount
    FROM journal_lines
    GROUP BY journal_id
),
self_approved AS (
    SELECT
        je.journal_id,
        je.preparer_id,
        et.entry_amount
    FROM journal_entries AS je
    JOIN entry_totals AS et
        ON je.journal_id = et.journal_id
    WHERE je.preparer_id = je.approver_id
)
SELECT
    CASE
        WHEN journal_id = 'JE0000001'
            THEN 'Injected test exception'
        ELSE 'Original baseline exceptions'
    END AS exception_type,
    COUNT(*) AS entry_count,
    ROUND(SUM(entry_amount), 2) AS total_amount,
    ROUND(AVG(entry_amount), 2) AS average_amount,
    ROUND(MAX(entry_amount), 2) AS largest_amount
FROM self_approved
GROUP BY exception_type;

-- Original master-file statement 089
SELECT
    COUNT(*) AS flagged_entries,
    COUNT(DISTINCT preparer_id) AS employees_involved,
    ROUND(SUM(entry_amount), 2) AS total_amount,
    ROUND(AVG(entry_amount), 2) AS average_amount,
    ROUND(MAX(entry_amount), 2) AS largest_amount
FROM (
    SELECT
        je.journal_id,
        je.preparer_id,
        SUM(jl.debit_amount) AS entry_amount
    FROM journal_entries AS je
    JOIN journal_lines AS jl
        ON je.journal_id = jl.journal_id
    WHERE je.status = 'Posted'
    GROUP BY je.journal_id, je.preparer_id
    HAVING SUM(jl.debit_amount) >= 45000
       AND SUM(jl.debit_amount) < 50000
);

-- Original master-file statement 090
SELECT
    je.preparer_id,
    je.posting_date,
    COUNT(DISTINCT je.journal_id) AS entry_count,
    ROUND(SUM(entry_totals.entry_amount), 2) AS combined_amount,
    ROUND(MAX(entry_totals.entry_amount), 2) AS largest_entry
FROM journal_entries AS je
JOIN (
    SELECT
        journal_id,
        SUM(debit_amount) AS entry_amount
    FROM journal_lines
    GROUP BY journal_id
) AS entry_totals
    ON je.journal_id = entry_totals.journal_id
WHERE je.status = 'Posted'
AND entry_totals.entry_amount >= 20000
AND entry_totals.entry_amount < 50000
GROUP BY
    je.preparer_id,
    je.posting_date
HAVING COUNT(DISTINCT je.journal_id) >= 2
AND SUM(entry_totals.entry_amount) >= 50000
ORDER BY combined_amount DESC;

-- Original master-file statement 091
WITH entry_totals AS (
    SELECT
        journal_id,
        SUM(debit_amount) AS entry_amount
    FROM journal_lines
    GROUP BY journal_id
),
clusters AS (
    SELECT
        je.preparer_id,
        je.posting_date,
        COUNT(DISTINCT je.journal_id) AS entry_count,
        SUM(et.entry_amount) AS combined_amount
    FROM journal_entries AS je
    JOIN entry_totals AS et
        ON je.journal_id = et.journal_id
    WHERE je.status = 'Posted'
    AND et.entry_amount >= 20000
    AND et.entry_amount < 50000
    GROUP BY je.preparer_id, je.posting_date
    HAVING COUNT(DISTINCT je.journal_id) >= 2
       AND SUM(et.entry_amount) >= 50000
)
SELECT
    COUNT(*) AS flagged_clusters,
    COUNT(DISTINCT preparer_id) AS employees_involved,
    ROUND(SUM(combined_amount), 2) AS combined_cluster_amount,
    ROUND(AVG(combined_amount), 2) AS average_cluster_amount,
    ROUND(MAX(combined_amount), 2) AS largest_cluster
FROM clusters;

-- Original master-file statement 092
WITH entry_totals AS (
    SELECT
        journal_id,
        SUM(debit_amount) AS entry_amount
    FROM journal_lines
    GROUP BY journal_id
),
clusters AS (
    SELECT
        je.preparer_id,
        je.posting_date,
        COUNT(DISTINCT je.journal_id) AS entry_count,
        SUM(et.entry_amount) AS combined_amount
    FROM journal_entries AS je
    JOIN entry_totals AS et
        ON je.journal_id = et.journal_id
    WHERE je.status = 'Posted'
    AND et.entry_amount >= 20000
    AND et.entry_amount < 50000
    GROUP BY je.preparer_id, je.posting_date
    HAVING COUNT(DISTINCT je.journal_id) >= 2
       AND SUM(et.entry_amount) >= 50000
)
SELECT
    je.preparer_id,
    je.posting_date,
    je.journal_id,
    je.description,
    ROUND(et.entry_amount, 2) AS entry_amount
FROM clusters AS c
JOIN journal_entries AS je
    ON je.preparer_id = c.preparer_id
    AND je.posting_date = c.posting_date
JOIN entry_totals AS et
    ON je.journal_id = et.journal_id
WHERE et.entry_amount >= 20000
AND et.entry_amount < 50000
ORDER BY
    c.combined_amount DESC,
    je.preparer_id,
    je.journal_id
LIMIT 30;

-- Original master-file statement 093
SELECT
    je.journal_id,
    je.entity_id,
    je.description,
    je.preparer_id,
    je.approver_id,
    jl.line_number,
    jl.account_number,
    coa.account_name,
    jl.vendor_id,
    jl.customer_id,
    jl.cost_center_id,
    jl.line_reference,
    jl.debit_amount,
    jl.credit_amount
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number
WHERE je.journal_id IN (
    'JE0005452',
    'JE0008170',
    'JE0017289'
)
ORDER BY je.journal_id, jl.line_number;

-- Original master-file statement 094
SELECT
    COUNT(*) AS flagged_entries,
    SUM(
        CASE
            WHEN preparer_id = approver_id THEN 1
            ELSE 0
        END
    ) AS self_approved_entries,
    SUM(
        CASE
            WHEN preparer_id <> approver_id THEN 1
            ELSE 0
        END
    ) AS independently_approved_entries
FROM (
    SELECT
        je.journal_id,
        je.preparer_id,
        je.approver_id,
        SUM(jl.debit_amount) AS entry_amount
    FROM journal_entries AS je
    JOIN journal_lines AS jl
        ON je.journal_id = jl.journal_id
    WHERE je.status = 'Posted'
    GROUP BY
        je.journal_id,
        je.preparer_id,
        je.approver_id
    HAVING SUM(jl.debit_amount) >= 45000
       AND SUM(jl.debit_amount) < 50000
);

-- Original master-file statement 095
SELECT
    COUNT(*) AS weekend_manual_entries,
    SUM(
        CASE
            WHEN preparer_id = approver_id THEN 1
            ELSE 0
        END
    ) AS self_approved_entries,
    SUM(
        CASE
            WHEN preparer_id <> approver_id THEN 1
            ELSE 0
        END
    ) AS independently_approved_entries
FROM journal_entries
WHERE status = 'Posted'
AND is_manual = 1
AND strftime('%w', posting_date) IN ('0', '6');

-- Original master-file statement 096
SELECT
    je.journal_id,
    e.entity_name,
    je.posting_date,
    je.description,
    je.preparer_id,
    je.approver_id,
    ROUND(SUM(jl.debit_amount), 2) AS entry_amount
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN entities AS e
    ON je.entity_id = e.entity_id
WHERE je.status = 'Posted'
AND je.is_manual = 1
AND strftime('%w', je.posting_date) IN ('0', '6')
AND je.preparer_id = je.approver_id
GROUP BY
    je.journal_id,
    e.entity_name,
    je.posting_date,
    je.description,
    je.preparer_id,
    je.approver_id
ORDER BY je.posting_date;

-- Original master-file statement 097
SELECT
    finding_id,
    finding_title,
    risk_level,
    exception_count,
    financial_amount
FROM audit_findings;

-- Original master-file statement 098
SELECT
    finding_id,
    finding_title,
    risk_level,
    exception_count,
    financial_amount
FROM audit_findings
ORDER BY finding_id;

-- Original master-file statement 106
SELECT
    strftime('%Y-%m', posting_date) AS reporting_month,

    COUNT(*) AS total_manual_entries,

    SUM(
        CASE
            WHEN strftime('%w', posting_date) IN ('0', '6')
            THEN 1 ELSE 0
        END
    ) AS weekend_manual_entries,

    SUM(
        CASE
            WHEN preparer_id = approver_id
            THEN 1 ELSE 0
        END
    ) AS self_approved_entries,

    SUM(
        CASE
            WHEN posting_date >= date(
                posting_date, 'start of month', '+1 month', '-3 days'
            )
            THEN 1 ELSE 0
        END
    ) AS month_end_manual_entries

FROM journal_entries

WHERE status = 'Posted'
AND is_manual = 1

GROUP BY strftime('%Y-%m', posting_date)

ORDER BY reporting_month;

-- Original master-file statement 107
SELECT
    u.user_id,
    u.user_name,

    COUNT(*) AS total_entries,

    SUM(CASE
        WHEN je.is_manual = 1 THEN 1
        ELSE 0
    END) AS manual_entries,

    ROUND(
        100.0 * SUM(CASE
            WHEN je.is_manual = 1 THEN 1
            ELSE 0
        END) / COUNT(*), 2
    ) AS manual_entry_pct,

    SUM(CASE
        WHEN je.preparer_id = je.approver_id THEN 1
        ELSE 0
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
    u.user_id,
    u.user_name

ORDER BY
    self_approved_entries DESC,
    manual_entry_pct DESC;

-- Original master-file statement 108
WITH account_balances AS (
    SELECT
        e.entity_name,
        coa.account_number,
        coa.account_name,
        coa.account_type,
        coa.normal_balance,

        SUM(jl.debit_amount - jl.credit_amount) AS net_balance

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
        coa.account_type,
        coa.normal_balance
)

SELECT
    entity_name,
    account_number,
    account_name,
    account_type,
    normal_balance,

    ROUND(net_balance, 2) AS net_balance,

    CASE
        WHEN normal_balance = 'Debit' AND net_balance < 0
            THEN 'Abnormal Credit Balance'

        WHEN normal_balance = 'Credit' AND net_balance > 0
            THEN 'Abnormal Debit Balance'

        ELSE 'Normal'
    END AS balance_status

FROM account_balances

ORDER BY
    CASE
        WHEN normal_balance = 'Debit' AND net_balance < 0 THEN 1
        WHEN normal_balance = 'Credit' AND net_balance > 0 THEN 1
        ELSE 2
    END,
    entity_name,
    account_number;

-- Original master-file statement 119
SELECT
    je.preparer_id,
    u.user_name,
    jl.account_number,
    coa.account_name,

    COUNT(DISTINCT je.journal_id) AS journal_entries,

    ROUND(
        SUM(jl.debit_amount + jl.credit_amount), 2
    ) AS total_activity

FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
JOIN users AS u
    ON je.preparer_id = u.user_id
JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number

WHERE je.status = 'Posted'
  AND je.is_manual = 1

GROUP BY
    je.preparer_id,
    u.user_name,
    jl.account_number,
    coa.account_name

HAVING COUNT(DISTINCT je.journal_id) >= 5

ORDER BY total_activity DESC
LIMIT 20;

-- Original master-file statement 120
WITH user_activity AS (
    SELECT
        preparer_id,
        COUNT(*) AS total_manual_entries
    FROM journal_entries
    WHERE status = 'Posted'
      AND is_manual = 1
    GROUP BY preparer_id
),

overall_average AS (
    SELECT
        AVG(total_manual_entries) AS average_entries
    FROM user_activity
)

SELECT
    ua.preparer_id,
    u.user_name,
    ua.total_manual_entries,

    ROUND(oa.average_entries, 2) AS average_entries,

    ROUND(
        ua.total_manual_entries - oa.average_entries, 2
    ) AS difference_from_average,

    ROUND(
        100.0 * (
            ua.total_manual_entries - oa.average_entries
        ) / oa.average_entries, 2
    ) AS percentage_above_average

FROM user_activity AS ua
JOIN users AS u
    ON ua.preparer_id = u.user_id
CROSS JOIN overall_average AS oa

ORDER BY ua.total_manual_entries DESC;

-- Original master-file statement 121
SELECT
    je.preparer_id,
    u.user_name,

    COUNT(*) AS total_entries,

    SUM(CASE
        WHEN je.is_manual = 1 THEN 1 ELSE 0
    END) AS manual_entries,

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

GROUP BY je.preparer_id, u.user_name

ORDER BY
    self_approved_entries DESC,
    weekend_manual_entries DESC,
    month_end_manual_entries DESC;

-- Original master-file statement 122
SELECT
    finding_id,
    finding_title,
    finding_category,
    risk_level,
    population_tested,
    exception_count,
    financial_amount,
    conclusion

FROM audit_findings

ORDER BY finding_id;

-- Original master-file statement 123
SELECT
    finding_id,
    finding_title,
    risk_level,
    exception_count,
    financial_amount
FROM audit_findings
ORDER BY finding_id;

