SELECT
    COUNT(*) AS total_journal_entries
FROM journal_entries;

SELECT
    COUNT(*) AS total_journal_lines
FROM journal_lines;

SELECT
    SUM(debit_amount) AS total_debits,
    SUM(credit_amount) AS total_credits,
    ROUND(SUM(debit_amount) - SUM(credit_amount), 2) AS difference
FROM journal_lines;

SELECT
    journal_id,
    SUM(debit_amount) AS total_debits,
    SUM(credit_amount) AS total_credits,
    ROUND(SUM(debit_amount) - SUM(credit_amount), 2) AS difference
FROM journal_lines
GROUP BY journal_id
HAVING ABS(SUM(debit_amount) - SUM(credit_amount)) > 0.01;

SELECT
    journal_id,
    COUNT(*) AS number_of_lines
FROM journal_lines
GROUP BY journal_id
HAVING COUNT(*) <> 3;

PRAGMA table_info(journal_lines);
PRAGMA table_info(chart_of_accounts);

SELECT
    jl.journal_id,
    jl.account_number,
    coa.account_name,
    coa.account_type,
    jl.debit_amount,
    jl.credit_amount
FROM journal_lines AS jl
JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number
LIMIT 20;

SELECT
    coa.account_name,
    SUM(jl.debit_amount) AS total_debits,
    SUM(jl.credit_amount) AS total_credits,
    SUM(jl.debit_amount - jl.credit_amount) AS net_activity
FROM journal_lines AS jl
JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number
WHERE coa.account_type = 'Expense'
GROUP BY coa.account_name
ORDER BY net_activity DESC;

SELECT
    e.entity_name,
    COUNT(DISTINCT je.journal_id) AS total_entries,
    SUM(jl.debit_amount) AS total_debits,
    SUM(jl.credit_amount) AS total_credits
FROM journal_entries AS je
JOIN entities AS e
    ON je.entity_id = e.entity_id
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
GROUP BY e.entity_name
ORDER BY total_debits DESC;

SELECT
    u.user_name,
    COUNT(*) AS entries_prepared
FROM journal_entries AS je
JOIN users AS u
    ON je.preparer_id = u.user_id
GROUP BY u.user_name
ORDER BY entries_prepared DESC;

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

SELECT
    COUNT(*) AS sod_exceptions,
    COUNT(DISTINCT preparer_id) AS employees_involved
FROM journal_entries
WHERE preparer_id = approver_id;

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

SELECT
    COUNT(*) AS manual_weekend_entries,
    COUNT(DISTINCT preparer_id) AS employees_involved
FROM journal_entries
WHERE strftime('%w', posting_date) IN ('0', '6')
AND is_manual = 1;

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

SELECT
    COUNT(*) AS self_approved_entries,
    COUNT(DISTINCT preparer_id) AS employees_involved,
    SUM(CASE WHEN is_manual = 1 THEN 1 ELSE 0 END)
        AS manual_self_approved_entries
FROM journal_entries
WHERE preparer_id = approver_id;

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

PRAGMA table_info(journal_entries);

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

SELECT
    jl.journal_id,
    jl.line_number,
    jl.account_number,
    jl.debit_amount,
    jl.credit_amount
FROM journal_lines AS jl
LEFT JOIN chart_of_accounts AS coa
    ON jl.account_number = coa.account_number
WHERE coa.account_number IS NULL;

SELECT
    journal_id,
    line_number,
    account_number,
    debit_amount,
    credit_amount
FROM journal_lines
WHERE debit_amount IS NULL
   OR credit_amount IS NULL;
   
   SELECT
    journal_id,
    line_number,
    account_number,
    debit_amount,
    credit_amount
FROM journal_lines
WHERE (debit_amount > 0 AND credit_amount > 0)
   OR (debit_amount = 0 AND credit_amount = 0);
   
   SELECT
    je.journal_id,
    COUNT(jl.line_number) AS line_count
FROM journal_entries AS je
LEFT JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
GROUP BY je.journal_id
HAVING COUNT(jl.line_number) < 2;

SELECT
    journal_id,
    COUNT(*) AS occurrences
FROM journal_entries
GROUP BY journal_id
HAVING COUNT(*) > 1;

SELECT
    jl.journal_id,
    jl.line_number,
    jl.account_number,
    jl.debit_amount,
    jl.credit_amount
FROM journal_lines AS jl
LEFT JOIN journal_entries AS je
    ON jl.journal_id = je.journal_id
WHERE je.journal_id IS NULL;

SELECT
    journal_id,
    line_number,
    COUNT(*) AS occurrences
FROM journal_lines
GROUP BY
    journal_id,
    line_number
HAVING COUNT(*) > 1;

SELECT name
FROM sqlite_master
WHERE type = 'table'
ORDER BY name;

SELECT
    COUNT(DISTINCT journal_id) AS draft_entries,
    COUNT(*) AS total_lines,
    SUM(debit_amount) AS total_debits,
    SUM(credit_amount) AS total_credits,
    ROUND(SUM(debit_amount) - SUM(credit_amount), 2) AS difference
FROM staging_journal_lines;

SELECT
    journal_id,
    COUNT(*) AS line_count,
    SUM(debit_amount) AS total_debits,
    SUM(credit_amount) AS total_credits,
    ROUND(SUM(debit_amount) - SUM(credit_amount), 2) AS difference
FROM staging_journal_lines
GROUP BY journal_id
HAVING ABS(SUM(debit_amount) - SUM(credit_amount)) > 0.01
ORDER BY journal_id;

SELECT
    journal_id,
    line_number,
    account_number,
    debit_amount,
    credit_amount
FROM staging_journal_lines
ORDER BY journal_id, line_number;

SELECT
    sjl.journal_id,
    sjl.line_number,
    sjl.account_number
FROM staging_journal_lines AS sjl
LEFT JOIN chart_of_accounts AS coa
    ON sjl.account_number = coa.account_number
WHERE coa.account_number IS NULL;

SELECT
    journal_id,
    line_number,
    COUNT(*) AS occurrences
FROM staging_journal_lines
GROUP BY journal_id, line_number
HAVING COUNT(*) > 1;

SELECT
    journal_id,
    line_number,
    COUNT(*) AS occurrences
FROM staging_journal_lines
GROUP BY journal_id, line_number
HAVING COUNT(*) > 1;

SELECT
    journal_id,
    line_number,
    account_number,
    debit_amount,
    credit_amount
FROM staging_journal_lines
WHERE (debit_amount > 0 AND credit_amount > 0)
   OR (debit_amount = 0 AND credit_amount = 0);
  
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
	
	SELECT
    account_number,
    account_name,
    account_type,
    account_group,
    normal_balance
FROM chart_of_accounts
ORDER BY account_number;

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




SELECT
    finding_id,
    finding_title,
    risk_level,
    exception_count,
    financial_amount
FROM audit_findings;

SELECT
    finding_id,
    finding_title,
    risk_level,
    exception_count,
    financial_amount
FROM audit_findings
ORDER BY finding_id;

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
	
	SELECT
    COUNT(DISTINCT jl.account_number) AS active_accounts,
    COUNT(DISTINCT je.entity_id) AS entities,
    COUNT(*) AS journal_lines
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
WHERE je.status = 'Posted';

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

SELECT
    finding_id,
    finding_title,
    risk_level,
    exception_count,
    financial_amount
FROM audit_findings
ORDER BY finding_id;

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

SELECT name
FROM sqlite_master
WHERE type = 'view'
ORDER BY name;