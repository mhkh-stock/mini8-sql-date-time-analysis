-- 08 — Quarterly summary with quarter-over-quarter growth.
-- The pattern to learn: a quarter is arithmetic on the month
-- number — (month - 1) / 3 + 1 — so Q1 = Jan–Mar, Q2 = Apr–Jun,
-- and so on. LAG() over the four quarters gives the previous
-- quarter for the growth calculation, same shape as query 01.
WITH RECURSIVE bounds AS (
    SELECT MIN(order_date) AS first_day, MAX(order_date) AS last_day
    FROM orders
),
quarters(quarter_start) AS (
    SELECT date(first_day, 'start of month',
                '-' || ((CAST(strftime('%m', first_day) AS INTEGER) - 1) % 3)
                || ' months')
    FROM bounds WHERE first_day IS NOT NULL
    UNION ALL
    SELECT date(quarter_start, '+3 months')
    FROM quarters, bounds
    WHERE quarter_start < date(last_day, 'start of month',
                '-' || ((CAST(strftime('%m', last_day) AS INTEGER) - 1) % 3)
                || ' months')
),
quarterly AS (
    SELECT q.quarter_start,
           strftime('%Y', q.quarter_start) || '-Q'
             || ((CAST(strftime('%m', q.quarter_start) AS INTEGER) - 1) / 3 + 1)
             AS quarter,
           COALESCE(SUM(o.total), 0) AS revenue_pkr
    FROM quarters AS q
    LEFT JOIN orders AS o
      ON o.order_date >= q.quarter_start
     AND o.order_date < date(q.quarter_start, '+3 months')
    GROUP BY q.quarter_start
),
with_prev AS (
    SELECT quarter,
           revenue_pkr,
           LAG(revenue_pkr) OVER (ORDER BY quarter_start) AS prev_q_pkr
    FROM quarterly
)
SELECT quarter,
       revenue_pkr,
       prev_q_pkr,
       CASE WHEN prev_q_pkr IS NULL OR prev_q_pkr = 0 THEN NULL
            ELSE ROUND(100.0 * (revenue_pkr - prev_q_pkr) / prev_q_pkr, 2)
       END AS qoq_growth_pct
FROM with_prev
ORDER BY quarter;
