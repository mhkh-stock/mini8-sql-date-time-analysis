-- 04 — Weekday seasonality: revenue by day of the week.
-- The pattern to learn: strftime('%w', date) returns 0 (Sunday)
-- to 6 (Saturday); a CASE turns the number into a readable name.
-- The share column divides each day's revenue by the grand total,
-- so the seven shares must sum to 100% — that is the check.
WITH weekdays(weekday_num, weekday) AS (
    VALUES (0, 'Sunday'), (1, 'Monday'), (2, 'Tuesday'),
           (3, 'Wednesday'), (4, 'Thursday'), (5, 'Friday'),
           (6, 'Saturday')
),
daily AS (
    SELECT CAST(strftime('%w', order_date) AS INTEGER) AS weekday_num,
           COUNT(*) AS orders,
           SUM(total) AS revenue
    FROM orders
    GROUP BY weekday_num
)
SELECT w.weekday_num,
       w.weekday,
       COALESCE(d.orders, 0) AS orders,
       COALESCE(d.revenue, 0) AS revenue_pkr,
       ROUND(100.0 * COALESCE(d.revenue, 0)
             / NULLIF((SELECT SUM(total) FROM orders), 0), 2) AS share_pct
FROM weekdays AS w
LEFT JOIN daily AS d ON d.weekday_num = w.weekday_num
ORDER BY w.weekday_num;
