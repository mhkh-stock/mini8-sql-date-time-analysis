-- 09 — Aging buckets for unpaid / pending orders.
-- The pattern to learn: julianday('2025-12-31') - julianday(due_date)
-- is the number of days an order is overdue (negative = not yet
-- due). A CASE sorts each order into a bucket; the bucket totals
-- must sum to the full pending amount — that is the check.
-- Reference date is fixed at 2025-12-31 so the buckets are
-- reproducible on any run.
WITH buckets(bucket, sort_key) AS (
    VALUES ('Current (not yet due)', 0), ('1-30 days overdue', 1),
           ('31-60 days overdue', 2), ('61-90 days overdue', 3),
           ('90+ days overdue', 4), ('Invalid due date', 5)
),
classified AS (
    SELECT CASE
            WHEN julianday(due_date) IS NULL THEN 'Invalid due date'
            WHEN julianday('2025-12-31') - julianday(due_date) <= 0
                THEN 'Current (not yet due)'
            WHEN julianday('2025-12-31') - julianday(due_date) <= 30
                THEN '1-30 days overdue'
            WHEN julianday('2025-12-31') - julianday(due_date) <= 60
                THEN '31-60 days overdue'
            WHEN julianday('2025-12-31') - julianday(due_date) <= 90
                THEN '61-90 days overdue'
            ELSE '90+ days overdue'
           END AS aging_bucket,
           total_pkr
    FROM pending_orders
)
SELECT b.bucket AS aging_bucket,
       COUNT(c.aging_bucket) AS orders,
       COALESCE(SUM(c.total_pkr), 0) AS amount_pkr
FROM buckets AS b
LEFT JOIN classified AS c ON c.aging_bucket = b.bucket
GROUP BY b.bucket, b.sort_key
ORDER BY b.sort_key;
