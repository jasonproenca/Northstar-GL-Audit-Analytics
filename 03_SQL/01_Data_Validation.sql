-- Data Validation and Initial Data Profiling
-- Northstar Industries | General Ledger Audit Analytics
-- Source: Northstar_Master_SQL.sql
-- Original SQL statements are preserved; only grouped into topical files.
-- Contents: Record counts, ledger balancing, schema inspection, referential integrity, line-level validation, staging-table checks, and basic data profiling.
-- Note: Run against the clean original SQLite database unless a test specifically
-- states that it belongs in the separate exception-testing database.

-- Original master-file statement 001
SELECT
    COUNT(*) AS total_journal_entries
FROM journal_entries;

-- Original master-file statement 002
SELECT
    COUNT(*) AS total_journal_lines
FROM journal_lines;

-- Original master-file statement 003
SELECT
    SUM(debit_amount) AS total_debits,
    SUM(credit_amount) AS total_credits,
    ROUND(SUM(debit_amount) - SUM(credit_amount), 2) AS difference
FROM journal_lines;

-- Original master-file statement 004
SELECT
    journal_id,
    SUM(debit_amount) AS total_debits,
    SUM(credit_amount) AS total_credits,
    ROUND(SUM(debit_amount) - SUM(credit_amount), 2) AS difference
FROM journal_lines
GROUP BY journal_id
HAVING ABS(SUM(debit_amount) - SUM(credit_amount)) > 0.01;

-- Original master-file statement 005
SELECT
    journal_id,
    COUNT(*) AS number_of_lines
FROM journal_lines
GROUP BY journal_id
HAVING COUNT(*) <> 3;

-- Original master-file statement 006
PRAGMA table_info(journal_lines);

-- Original master-file statement 007
PRAGMA table_info(chart_of_accounts);

-- Original master-file statement 008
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

-- Original master-file statement 009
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

-- Original master-file statement 010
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

-- Original master-file statement 011
SELECT
    u.user_name,
    COUNT(*) AS entries_prepared
FROM journal_entries AS je
JOIN users AS u
    ON je.preparer_id = u.user_id
GROUP BY u.user_name
ORDER BY entries_prepared DESC;

-- Original master-file statement 042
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

-- Original master-file statement 043
SELECT
    journal_id,
    line_number,
    account_number,
    debit_amount,
    credit_amount
FROM journal_lines
WHERE debit_amount IS NULL
   OR credit_amount IS NULL;

-- Original master-file statement 044
SELECT
    journal_id,
    line_number,
    account_number,
    debit_amount,
    credit_amount
FROM journal_lines
WHERE (debit_amount > 0 AND credit_amount > 0)
   OR (debit_amount = 0 AND credit_amount = 0);

-- Original master-file statement 045
SELECT
    je.journal_id,
    COUNT(jl.line_number) AS line_count
FROM journal_entries AS je
LEFT JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
GROUP BY je.journal_id
HAVING COUNT(jl.line_number) < 2;

-- Original master-file statement 046
SELECT
    journal_id,
    COUNT(*) AS occurrences
FROM journal_entries
GROUP BY journal_id
HAVING COUNT(*) > 1;

-- Original master-file statement 047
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

-- Original master-file statement 048
SELECT
    journal_id,
    line_number,
    COUNT(*) AS occurrences
FROM journal_lines
GROUP BY
    journal_id,
    line_number
HAVING COUNT(*) > 1;

-- Original master-file statement 049
SELECT name
FROM sqlite_master
WHERE type = 'table'
ORDER BY name;

-- Original master-file statement 050
SELECT
    COUNT(DISTINCT journal_id) AS draft_entries,
    COUNT(*) AS total_lines,
    SUM(debit_amount) AS total_debits,
    SUM(credit_amount) AS total_credits,
    ROUND(SUM(debit_amount) - SUM(credit_amount), 2) AS difference
FROM staging_journal_lines;

-- Original master-file statement 051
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

-- Original master-file statement 052
SELECT
    journal_id,
    line_number,
    account_number,
    debit_amount,
    credit_amount
FROM staging_journal_lines
ORDER BY journal_id, line_number;

-- Original master-file statement 053
SELECT
    sjl.journal_id,
    sjl.line_number,
    sjl.account_number
FROM staging_journal_lines AS sjl
LEFT JOIN chart_of_accounts AS coa
    ON sjl.account_number = coa.account_number
WHERE coa.account_number IS NULL;

-- Original master-file statement 054
SELECT
    journal_id,
    line_number,
    COUNT(*) AS occurrences
FROM staging_journal_lines
GROUP BY journal_id, line_number
HAVING COUNT(*) > 1;

-- Original master-file statement 055
SELECT
    journal_id,
    line_number,
    COUNT(*) AS occurrences
FROM staging_journal_lines
GROUP BY journal_id, line_number
HAVING COUNT(*) > 1;

-- Original master-file statement 056
SELECT
    journal_id,
    line_number,
    account_number,
    debit_amount,
    credit_amount
FROM staging_journal_lines
WHERE (debit_amount > 0 AND credit_amount > 0)
   OR (debit_amount = 0 AND credit_amount = 0);

-- Original master-file statement 109
SELECT
    COUNT(DISTINCT jl.account_number) AS active_accounts,
    COUNT(DISTINCT je.entity_id) AS entities,
    COUNT(*) AS journal_lines
FROM journal_entries AS je
JOIN journal_lines AS jl
    ON je.journal_id = jl.journal_id
WHERE je.status = 'Posted';

