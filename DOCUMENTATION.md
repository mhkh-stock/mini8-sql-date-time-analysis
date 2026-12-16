# Mini #8 — SQL Date & Time Analysis Pack: Full Documentation

I am Muhammad Hashir. I built this project to show how I answer date and time questions in
plain SQL. Each query file answers one business question. Each file also teaches one date
pattern.

All data in this project is SAMPLE / DEMO data. The café is fictional. The customers are
fictional. The orders are fictional. I do not claim any of it as real client data or real
business data.

## 1. Overview

This is a small, self-contained SQL project. It has one demo database and ten query files.
The demo business is a fictional Lahore café called ChaiPoint. The trading year is 2025.

The ten patterns are a 12-month spine, `LAG()` month-over-month growth, a month-number join
for year-over-year, a window running total, `strftime('%w', ...)` weekday seasonality,
`julianday()` days-since-last-order, signup-month cohorts, quarter arithmetic with `LAG()`,
`julianday()` aging buckets, and a recursive 365-day spine with a rolling 7-day average.

One Python script does the rest. It generates the sample data. It builds the database. It
runs all ten queries. It saves one output file per query. It then checks 44 things and fails
loudly if any check fails.

There is no dashboard and no app. The deliverable is the SQL itself, the saved outputs, and
the checks that prove the numbers.

I wrote this for a hiring manager, a small café owner, and a learner. Each query stands
alone, with its result saved next to it.

## 2. Business problem

A café owner asks when money was sold, and what changed over time. How did each month do
against the month before? Did this year beat the same month last year? How did revenue build
up? Which weekday earns most? What did a zero-sales month earn? Who has gone quiet, and for
how long? Do new customers buy in their signup month, later, or never? How did each quarter
do? How old is the unpaid money? What were the best and worst days, and what is the trend?

Plain `GROUP BY` cannot answer most of these on its own. The hard part is the calendar. A
month with no orders has no rows in the orders table. So a simple group-by makes that month
vanish. The same is true for a day with no sales. The owner then reads a trend with a hole
in it and does not know the hole is there.

So I set myself a simple problem. Take one small café dataset. Keep every month and every
day visible, even the empty ones. Answer all ten questions in readable SQL. Prove every
number.

I also built one hard case into the data on purpose. The café was closed for renovation in
February 2025. February earned PKR 0. Every monthly query must show that zero. None of them
may hide it, skip it, or divide by it.

## 3. What it delivers

The project delivers ten runnable queries, ten saved outputs, and one verification script.
Headlines: 24 customers (2 never ordered); 250 orders; PKR 50,340 revenue; 348 units;
average order PKR 201.36; smallest order PKR 40, largest PKR 660; February 2025 at PKR 0;
best month August at PKR 5,940; 2024 baseline PKR 44,850, so 2025 is up PKR 5,490 (12.2% to
one decimal); 175 zero-sales days; best day 2025-08-14 at PKR 1,000; best weekday Thursday
at PKR 9,110 from 45 orders; weakest Tuesday at PKR 4,790 from 24 orders; 12 unpaid orders
totalling PKR 24,660, with the 90+ day bucket largest at PKR 5,900; most lapsed customer 128
days before 2025-12-31; most active customer 35 orders, last on 2025-12-31.

Every number above comes from the saved outputs. Most are also pinned by a named check in
the runner (section 9). Section 11 gives the full results.

## 4. Data

All data is SAMPLE / DEMO data. I generated it deterministically in `src/run_queries.py`.
The random seed is 20251107. Re-running the script rebuilds the same CSV files, byte for
byte.

There are four tables. Each one also has a CSV file in `data/`.

### customers — 24 rows

File: `data/customers.csv`. Columns: `customer_id` (primary key, 1–24), `name` (fictional),
`area` (Gulberg, DHA, Model Town, Johar Town, or Faisal Town), and `signup_date` (ISO date).

Two customers signed up in late 2024. The rest signed up across
2025. The earliest signup is 2024-11-15. The latest is 2025-12-01. Customers 23 and 24
      signed up in November and December 2025 and never ordered. Queries 06 and 07 need
      them. They prove that never-ordered customers are listed, not hidden.

### orders — 250 rows

File: `data/orders.csv`. Columns: `order_id` (primary key, 1–250), `order_date` (ISO date in
2025, from 2025-01-01 to 2025-12-31), `customer_id` (foreign key), `item` and `category`
(from a fixed 12-item menu), `qty` (1–3), `unit_price` (PKR), and `total` (`qty *
unit_price`, PKR).

There are no February 2025 orders. That is the closed month. Orders fall on 190 different
days. So 175 days have no orders.

The menu has four categories. Hot Drinks has Doodh Patti Chai at PKR 120, Elaichi Chai at
PKR 150, Kashmiri Chai at PKR 180, and Green Tea at PKR 100. Food has Bun Kebab at PKR 220,
Anda Paratha at PKR 150, Samosa (2 pc) at PKR 60, and Fries at PKR 180. Cold Drinks has Cold
Coffee at PKR 280 and Sweet Lassi at PKR 160. Bakery has Cake Slice at PKR 250 and Biscuits
(pack) at PKR 40.

By order count, Hot Drinks has 158 orders. Food has 72. Cold Drinks has 15. Bakery has 5.
Those four counts sum to 250.

No order is dated before its customer's signup date. The runner checks that on every run.

### pending_orders — 12 rows

File: `data/pending_orders.csv`. Columns: `pending_id` (primary key, 1–12), `customer_id`
(foreign key), `total_pkr` (amount unpaid), `due_date` (ISO date), and `status` (always
`unpaid` in this sample).

The 12 rows total PKR 24,660. Their due dates sit on both sides of the fixed reference date,
2025-12-31. So every aging bucket in query 09 has at least one order in it. Two are not yet
due. Three are 1–30 days overdue. Two are 31–60 days overdue. Two are 61–90 days overdue.
Three are 90+ days overdue.

### baseline_2024 — 12 rows

File: `data/baseline_2024.csv`. Columns: `month` (text, `2024-01` to `2024-12`, primary key)
and `revenue_pkr` (that month's revenue).

The 2024 total is PKR 44,850. I kept it at the same scale as 2025 on purpose. Monthly values
run from PKR 2,450 in February 2024 to PKR 5,000 in August 2024. Query 02 compares each 2025
month with the same month in this table.

### How I generated the orders

The generator is part of `src/run_queries.py`. It works in three passes.

First, I fixed a monthly order budget. January has 20 orders. February has 0. March has 24.
April has 22. May has 26. June has 21. July has 23. August has 25. September has 22. October
has 24. November has 21. December has 22. Those budgets sum to 250, which is the order
count.

Second, each of the 22 ordering customers gets one guaranteed first order. It falls in their
signup month. If that month has no budget left, it falls in the next month that does. This
is why a February signup first orders in March. It is also why exactly 2 customers never
order, and no order predates a signup.

Third, the remaining budget is filled month by month. For each order I pick a random day in
the month first. Then I pick a customer who had already signed up by that date. Customers
have different weights, so early and frequent customers order more. Items also have weights,
so chai sells more than cake. Quantity is 1, 2, or 3, weighted 70, 20, and 10.

Finally I sort the orders by date and customer, then number them 1 to 250. The pending
orders and the 2024 baseline are fixed lists in the script. They are not random.

## 5. Architecture / pipeline

The pipeline is short. One script runs the whole thing.

```text
src/run_queries.py
  1. generate the sample orders (seed 20251107)
  2. write data/customers.csv, data/orders.csv,
     data/pending_orders.csv, data/baseline_2024.csv
  3. delete any old data/demo.db, then rebuild it
     from data/schema.sql and the four CSV files
  4. run sql/01 to sql/10 in file-name order
  5. write outputs/01 to outputs/10, one text file per query
  6. run 44 checks, including variant checks on a copied database
  7. print the grand total; exit 0 only if every check passed
```

The script uses only the Python standard library. It imports `calendar`, `csv`, `random`,
`sqlite3`, and `sys`. There is nothing to install. `requirements.txt` says the same thing in
writing. It asks for Python 3.10 or newer.

The database is SQLite. The schema needs CTEs and window functions, so it needs SQLite 3.8.3
or newer in practice. The README records the verified versions as Python 3.12.3 and SQLite
3.45.1.

Each output file is plain text. The first line is the column names, joined by ` | `. Each
row after that uses the same separator. A SQL `NULL` is written as the word `None`, because
that is how Python prints it. I kept that as it is. It makes the saved outputs match the
script output exactly.

The built database, `data/demo.db`, is not part of the published repository. The
`.gitignore` file ignores `*.db`. Anyone can rebuild the database with one command. One of
the 44 checks guards that ignore rule, so the promise in the README stays true.

## 6. Database design

The schema is in `data/schema.sql`. It creates four tables. It drops each table first if it
already exists. It also turns on foreign key checks for the connection with `PRAGMA
foreign_keys = ON`.

```text
customers
  customer_id  INTEGER PRIMARY KEY
  name         TEXT NOT NULL
  area         TEXT NOT NULL
  signup_date  TEXT NOT NULL        -- YYYY-MM-DD

orders
  order_id     INTEGER PRIMARY KEY
  order_date   TEXT NOT NULL        -- YYYY-MM-DD, in 2025
  customer_id  INTEGER NOT NULL REFERENCES customers
  item         TEXT NOT NULL
  category     TEXT NOT NULL
  qty          INTEGER NOT NULL CHECK (qty > 0)
  unit_price   INTEGER NOT NULL CHECK (unit_price > 0)
  total        INTEGER NOT NULL CHECK (total > 0)

pending_orders
  pending_id   INTEGER PRIMARY KEY
  customer_id  INTEGER NOT NULL REFERENCES customers
  total_pkr    INTEGER NOT NULL CHECK (total_pkr > 0)
  due_date     TEXT NOT NULL        -- YYYY-MM-DD
  status       TEXT NOT NULL        -- 'unpaid'

baseline_2024
  month        TEXT PRIMARY KEY     -- '2024-01' .. '2024-12'
  revenue_pkr  INTEGER NOT NULL CHECK (revenue_pkr >= 0)
```

Dates are stored as ISO text. That is a deliberate choice. ISO text sorts in date order. It
also works directly with SQLite's `strftime`, `julianday`, and `date` functions. Every date
query in this project depends on that format.

Money is stored as whole PKR integers. There are no paisa in this sample. So sums are exact.
No rounding error can creep into a total. Percentages are the only rounded values, and each
one is rounded to two decimal places in the query itself.

There are no extra indexes. With 250 orders, none are needed. The primary keys are the only
indexes. There is also no separate menu table and no order-lines table. Item, category, and
price sit on the order row. That keeps the date patterns in focus. Section 12 is honest
about what that choice cannot model.

## 7. Transformation & analysis logic

This section explains each query. The file name, the question, the pattern, and the result
are given for each one.

### Query 01 — Monthly revenue and month-over-month growth

File: `sql/01_monthly_revenue_mom_growth.sql`. It returns 12 rows.

I build the 12 months of 2025 as a spine in a CTE. Then I total orders by month with
`strftime('%Y-%m', order_date)`. Then I left-join the totals onto the spine. February has no
orders, so its total is `NULL` after the join. `COALESCE` turns that into
0. February stays visible.

`LAG()` over the spine gives the previous month's revenue. Growth is `100.0 * (revenue -
prev) / prev`, rounded to two decimals. Two cases return `NULL` growth on purpose. January
has no previous month. March follows a zero month, so dividing by February's 0 would be
meaningless. February itself shows −100.0%, because it fell from PKR 2,990 to PKR 0.

August is the best month at PKR 5,940, up 12.71% on July's PKR 5,270. The 12 monthly
revenues sum to PKR 50,340.

### Query 02 — Year-over-year comparison

File: `sql/02_yoy_comparison.sql`. It returns 12 rows.

I total 2025 orders by month. The `WHERE` clause keeps only orders where `strftime('%Y',
order_date)` is `2025`. Then I join to `baseline_2024` on the month number. The month number
is `substr(month, 6, 2)`, so `2025-08` meets `2024-08`. The baseline table drives the join,
so all 12 months appear. February 2025 has no monthly row, so `COALESCE` gives 0.

Growth uses `NULLIF(b.revenue_pkr, 0)` in the denominator. So a zero baseline month would
give `NULL` growth, not an error.

February shows −100.0%. That is real, not missing data. The café was closed. Every trading
month grew. The smallest trading growth is June at 14.86%. The largest is March at 25.0%.
The 2025 column sums to PKR 50,340. The 2024 column sums to PKR 44,850.

### Query 03 — Running total

File: `sql/03_running_total.sql`. It returns 12 rows.

It uses the same month spine as query 01. The running total is `SUM(revenue) OVER (ORDER BY
month)`. It accumulates as it walks the months. February adds 0, so the running total stays
flat at PKR 2,990 across the closed month. It does not jump.

The total crosses PKR 25,000 in July, at PKR 27,130. The final row is PKR 50,340. That must
equal the grand total. If it did not, the query would be wrong. The runner checks both
facts. It also checks that the running total never falls.

### Query 04 — Weekday seasonality

File: `sql/04_weekday_seasonality.sql`. It returns 7 rows.

`strftime('%w', order_date)` returns 0 for Sunday to 6 for Saturday. I group orders by that
number. Then I join the result onto a fixed seven-row weekday spine. The spine carries the
day names. So a weekday with no orders would still appear with 0. In this data every weekday
has orders.

Each row also has a share of revenue. The share is the day's revenue divided by the grand
total, as a percentage, rounded to two decimals. The seven rounded shares sum to 100.01%.
That is rounding only. The unrounded shares sum to exactly 100%.

Thursday earns most, at PKR 9,110 from 45 orders, which is 18.10% of revenue. Monday is
second at PKR 8,340. Tuesday earns least, at PKR 4,790 from 24 orders, which is 9.52%.

### Query 05 — Month spine with zero months

File: `sql/05_month_spine_zero_months.sql`. It returns 12 rows.

This is the plain spine pattern on its own. I list the 12 months in a CTE. I total orders
and revenue by month. I left-join onto the spine and `COALESCE` both counts to 0.

February shows 0 orders and PKR 0. May has the most orders, at
26. August has the most revenue, at PKR 5,940 from 25 orders. The months sum to 250 orders
    and PKR 50,340. Queries 01, 03, and 05 use the same spine. They must agree exactly, and
    they do.

### Query 06 — Days since last order

File: `sql/06_days_since_last_order.sql`. It returns 24 rows.

Inside each customer, `LAG(order_date)` gives the previous order date. The gap is
`julianday(order_date) - julianday(prev)`. I average those gaps per customer. The first
order has no previous order, so it adds no gap. A one-order customer therefore has a `NULL`
average gap. There is no gap to average yet.

Days since last order is measured against the fixed reference date 2025-12-31. I use
`julianday('2025-12-31')` minus `julianday(last_order_date)`. The fixed date keeps the
answer the same on every run. On live data, that date would be today.

The query left-joins from `customers`. So the 2 never-ordered customers appear with 0 orders
and `NULL` dates. They sort last. Everyone else sorts by days since last order, longest
first.

Ali Haider is the most lapsed. He ordered twice. His last order was 2025-08-25. That is 128
days before the reference date. His average gap is 28.0 days. Ayesha Khan is the most
active. She placed 35 orders. Her last order was on 2025-12-31, so her days since last order
is 0. Her average gap is 10.7 days.

### Query 07 — Signup-month cohorts

File: `sql/07_signup_month_cohorts.sql`. It returns 14 rows.

A cohort is a signup month. I get it with `strftime('%Y-%m', signup_date)`. Signups run from
2024-11 to 2025-12, so there are 14 cohorts. For each customer I also find the first order
date and the order count. Then each cohort row counts five things with conditional sums.

The five counts are: never ordered, first order in the signup month, first order in a later
month, first order before the signup month, and repeat customers with more than one order.
The first four counts must sum to the cohort size. The runner checks that for every cohort.

Across all cohorts, 19 of the 22 buyers first ordered in their signup month. Three first
ordered in a later month. Those three are the November 2024 signup, the December 2024
signup, and the February 2025 signup. The first two signed up before the 2025 trading year.
The third signed up in the closed month. Nobody ordered before their signup month. That
count is 0 everywhere. 18 of the 22 buyers came back for a second order. So 4 buyers ordered
exactly once. The cohorts sum to 24 customers.

### Query 08 — Quarterly summary

File: `sql/08_quarterly_summary.sql`. It returns 4 rows.

A quarter is arithmetic on the month number. The formula is `(month - 1) / 3 + 1`. So months
1–3 are Q1, months 4–6 are Q2, and so on. SQLite integer division makes this work cleanly.

This query builds its own quarter spine. A recursive CTE starts at the quarter containing
the first order. It then steps forward three months at a time until it reaches the quarter
containing the last order. Each quarter left-joins the orders inside its three-month window.
So a quarter with no orders would still appear with PKR 0. The label carries its own year,
like `2025-Q1`.

`LAG()` gives the previous quarter. Growth is `NULL` for the first quarter, and also if the
previous quarter earned 0.

Q1 earned PKR 7,490. Q2 earned PKR 14,370, up 91.86%. Q3 earned PKR 15,500, up 7.86%. Q4
earned PKR 12,980, down 16.26%. The four quarters sum to PKR 50,340. Q1 is low because it
contains the closed February. That is the honest reading, not a data error.

### Query 09 — Aging buckets for unpaid orders

File: `sql/09_aging_buckets.sql`. It returns 6 rows.

Overdue days are `julianday('2025-12-31') - julianday(due_date)`. A negative value means the
order is not yet due. A `CASE` sorts each pending order into a bucket. The buckets are
Current (not yet due), 1–30 days, 31–60 days, 61–90 days, and 90+ days overdue. There is
also an Invalid due date bucket. It catches a due date that `julianday` cannot parse.

I join the classified orders onto a fixed six-row bucket spine. So every bucket appears even
when it is empty. In this data the Invalid due date bucket has 0 orders and PKR 0. The other
five buckets hold all 12 orders.

Current holds 2 orders worth PKR 4,200. The 1–30 day bucket holds 3 orders worth PKR 5,650.
The 31–60 day bucket holds 2 orders worth PKR 3,850. The 61–90 day bucket holds 2 orders
worth PKR 5,060. The 90+ day bucket holds 3 orders worth PKR 5,900. It is the largest
bucket. The buckets sum to 12 orders and PKR 24,660. Of that total, PKR 20,460 is already
overdue. Only PKR 4,200 is not yet due.

One boundary is worth stating. An order due exactly on 2025-12-31 counts as Current. The
test is overdue days less than or equal to 0. No sample row falls on that exact date.

### Query 10 — Best and worst days, rolling 7-day average

File: `sql/10_best_worst_days_rolling_avg.sql`. It returns 365 rows, one per day of 2025.

A recursive CTE builds the day spine. It starts at 2025-01-01. It adds one day at a time
until 2025-12-31. Then I left-join orders onto each day and total the revenue. Days with no
orders show PKR 0. There are 175 such days. The other 190 days carry all 250 orders.

The rolling average is `AVG(revenue) OVER (ORDER BY day ROWS BETWEEN 6 PRECEDING AND CURRENT
ROW)`. It covers today and the six days before it. It is rounded to two decimals. For the
first six days of the year, the frame holds fewer than seven rows. So those early averages
cover only the days so far. From 2025-01-07 onward, every average covers a full seven days.

The best day is 2025-08-14 at PKR 1,000. Its rolling 7-day average is PKR 212.86. The worst
days are the 175 zero days. On 2025-01-07 the rolling average is PKR 98.57. The runner
recomputes that value from the seven daily revenues and checks that they match.

## 8. Outputs

Each query has one saved output file in `outputs/`. The runner rewrites all ten files on
every run.

| Output file | Rows | What it shows |
|---|---|---|
| `01_monthly_revenue_mom_growth.txt` | 12 | Month, revenue, previous month, MoM growth |
| `02_yoy_comparison.txt` | 12 | Month, 2024 revenue, 2025 revenue, YoY growth |
| `03_running_total.txt` | 12 | Month, revenue, running total |
| `04_weekday_seasonality.txt` | 7 | Weekday number, name, orders, revenue, share |
| `05_month_spine_zero_months.txt` | 12 | Month, orders, revenue |
| `06_days_since_last_order.txt` | 24 | Customer, signup, orders, last order, days since, average gap |
| `07_signup_month_cohorts.txt` | 14 | Signup month and the five cohort counts |
| `08_quarterly_summary.txt` | 4 | Quarter, revenue, previous quarter, QoQ growth |
| `09_aging_buckets.txt` | 6 | Aging bucket, orders, amount |
| `10_best_worst_days_rolling_avg.txt` | 365 | Day, revenue, rolling 7-day average |

Row counts here exclude the header line. Each file has one header line plus the rows shown.
So the 365-row output has 366 lines.

## 9. Data-quality checks

The runner runs 44 checks on every run. It prints `PASS` or `FAIL` for each one. It exits
with code 1 if any check fails. It exits with code 0 only when all 44 pass.

The checks fall into six groups.

Base data, 7 checks: table counts are 24 customers, 250 orders, 12 pending orders, and 12
baseline rows; the grand total is above zero (PKR 50,340); no order has a `NULL` date,
customer, or total; no `order_id` is duplicated; `total = qty * unit_price` on every row; no
order predates its customer's signup; and no order falls in February 2025.

Query shape and reconciliation, 17 checks:

- Queries 01, 03, and 05 each return 12 months, with February at 0 where the check applies.
- The monthly revenues in queries 01 and 05 sum to PKR 50,340.
- January MoM growth is `NULL`. March MoM growth is `NULL`.
- Query 02 returns 12 rows. Its 2024 column sums to PKR 44,850. Its 2025 column sums to PKR
  50,340.
- Query 03 ends at PKR 50,340 and never falls.
- Query 04 returns 7 weekdays. Revenue sums to PKR 50,340. Rounded shares sum to 100.01%,
  within the allowed 0.05 of 100.
- Query 06 returns 24 rows. Exactly 2 customers never ordered. No days-since value is
  negative.
- Query 07 cohorts sum to 24 customers. In every cohort, never plus same-month plus later
  plus before equals the cohort size.
- Query 08 returns 4 quarters summing to PKR 50,340.
- Query 09 returns 6 buckets, 12 orders, and PKR 24,660.
- Query 10 returns 365 days with at least 20 zero-sales days. The best day equals the
  maximum daily revenue. The minimum daily revenue is 0.
- The rolling 7-day average on 2025-01-07 matches an independent recomputation. Both values
  are PKR 98.57.

So the same PKR 50,340 grand total comes out of queries 01, 02, 03, 04, 05, and 08
independently. That is the main proof that the date logic does not drop or double-count
revenue.

Headline figures, 14 checks, one per figure: August PKR 5,940 at +12.71%; trading-month YoY
growth from 14.86% to 25.0%; Thursday PKR 9,110 (18.10%, 45 orders); Tuesday PKR 4,790
(9.52%, 24 orders); most lapsed customer at 128 days; most active at 35 orders with last
order 2025-12-31; 19 of 22 buyers in their signup month; 18 repeat buyers; the four quarter
totals; quarter growth of 91.86%, 7.86%, and −16.26%; the 90+ day bucket at PKR 5,900 from 3
orders; the Current bucket at PKR 4,200 from 2 orders; best day 2025-08-14 at PKR 1,000; and
exactly 175 zero-sales days.

Repository guard, 1 check:

- `.gitignore` contains `*.db` and has no negation line. So the built `data/demo.db` stays
  out of the repository.

Variant checks, 4 checks. These run on a copied database with extra rows added. The real
data is not touched:

- A 2026 order does not leak into the 2025 year-over-year comparison in query 02.
- Query 08 labels a 2026 quarter with its own year, `2026-Q1`.
- A pending order with an unparseable due date lands in the Invalid due date bucket in query
  09.
- Never-ordered customers show 0 orders and sort last in query 06.

One last check is a suite floor: at least 43 checks must run, so checks cannot silently go
missing. That is 7 plus 17 plus 14 plus 1 plus 4 plus 1, which is 44.

There is no file-inventory check in this project. So adding this documentation file does not
make any check fail. The suite still passes with this file present.

## 10. How to run / reproduce

You need Python 3.10 or newer. You do not need to install any packages. The script uses only
the standard library.

1. Clone the repository and open the project folder: `git clone
   https://github.com/mhkh-stock/mini8-sql-date-time-analysis.git` then `cd
   mini8-sql-date-time-analysis`.
2. Run `python3 src/run_queries.py` from the project root. It writes the four CSV files,
   builds `data/demo.db`, runs all ten queries, writes the ten output files, and runs the 44
   checks.
3. Read the last lines. A good run ends with `grand total: PKR 50340` and `all checks
   passed`. The exit code is 0.
4. To run one query by hand, use the built database. For example: `sqlite3 -header -column
   data/demo.db < sql/01_monthly_revenue_mom_growth.sql`. This step needs the `sqlite3`
   command-line tool. The Python run in step 2 does not.
5. To start again from nothing, delete `data/demo.db` and the generated CSV and output
   files, then repeat step 2. The seed is fixed, so you get the same files back.

## 11. Results

All results below are from the SAMPLE / DEMO data. They describe the fictional café. They
are not findings about a real business.

### Monthly revenue

| Month | Orders | Revenue (PKR) | MoM growth |
|---|---|---|---|
| 2025-01 | 20 | 2,990 | NULL |
| 2025-02 | 0 | 0 | −100.0% |
| 2025-03 | 24 | 4,500 | NULL |
| 2025-04 | 22 | 4,580 | 1.78% |
| 2025-05 | 26 | 5,770 | 25.98% |
| 2025-06 | 21 | 4,020 | −30.33% |
| 2025-07 | 23 | 5,270 | 31.09% |
| 2025-08 | 25 | 5,940 | 12.71% |
| 2025-09 | 22 | 4,290 | −27.78% |
| 2025-10 | 24 | 4,240 | −1.17% |
| 2025-11 | 21 | 3,960 | −6.6% |
| 2025-12 | 22 | 4,780 | 20.71% |

The 12 months sum to 250 orders and PKR 50,340. August is the best month. January is the
weakest trading month at PKR 2,990. February is 0 because the café was closed.

Year over year: 2025 PKR 50,340 against 2024 PKR 44,850 is a gain of PKR 5,490 (12.2% to one
decimal), even with February at zero. Every trading month beat its 2024 month, from 14.86%
in June to 25.0% in March. February is the only down month, at −100.0%. The running total
stays flat at PKR 2,990 across February, crosses PKR 25,000 in July at PKR 27,130, and ends
at PKR 50,340.

### Weekday seasonality

| Weekday | Orders | Revenue (PKR) | Share |
|---|---|---|---|
| Sunday | 38 | 8,230 | 16.35% |
| Monday | 43 | 8,340 | 16.57% |
| Tuesday | 24 | 4,790 | 9.52% |
| Wednesday | 35 | 6,070 | 12.06% |
| Thursday | 45 | 9,110 | 18.10% |
| Friday | 29 | 6,350 | 12.61% |
| Saturday | 36 | 7,450 | 14.80% |

Thursday is the peak day, not the weekend. Monday is second. Tuesday is clearly the quiet
day. If this were a real café, the quiet-day offer would belong on Tuesday. The rounded
shares sum to 100.01%. That is rounding only.

### Customers, quarters, unpaid money, and daily sales

Ali Haider is the most lapsed buyer, at 128 days. Sara Ahmed is next at 97 days, from a
single order. Iqra Aziz is at 90 days. Ayesha Khan ordered on 2025-12-31 itself and placed
35 orders, the most of any customer. Bilal Ahmed placed 30 and Fatima Zahra 26. Four buyers
ordered exactly once; 18 ordered more than once; 2 signups (November and December 2025)
never ordered. Nineteen of the 22 buyers first ordered in their signup month. The other
three signed up in late 2024 or in the closed February, so a later start has a plain reason.

Quarters: Q1 PKR 7,490; Q2 PKR 14,370 (+91.86%); Q3 PKR 15,500 (+7.86%), the best quarter;
Q4 PKR 12,980 (−16.26%). Q1 looks weak mainly because February earned nothing, so I would
not compare Q1 with Q2 without saying that. Unpaid money is PKR 24,660 across 12 orders;
only PKR 4,200 is not yet due and PKR 20,460 is overdue, with the 90+ day bucket largest at
PKR 5,900 from 3 orders. That is the money to chase first. Daily sales are lumpy: the best
day took PKR 1,000, 175 days took nothing, and the other 190 days carried 250 orders. The
rolling 7-day average is the number to watch; it is PKR 98.57 on 2025-01-07, the first full
week.

The short story: the café grew despite losing a month, weekday trade peaks on Thursday
rather than the weekend, and repeat buying is strong. The risks sit at the edges — one buyer
quiet for 128 days, two signups who never bought, and PKR 5,900 unpaid for more than 90
days.

## 12. Limitations & honest notes

- All data is SAMPLE / DEMO data, and it is small (250 orders, 24 customers). The patterns
  are clear because I built them in. Real café data would be messier. Nothing here is a
  finding about a real business.
- One row is one order, and one order has one item. A real café ticket can hold several
  items. That would need an order-lines table. This schema cannot show which items were
  bought together.
- Item, category, and price are repeated on every order row. There is no menu table. A price
  change over time would be hard to audit in this design.
- Aging and days-since-last-order use the fixed reference date 2025-12-31. That makes every
  run reproducible. On live data, that date would be today, and the numbers would move
  daily.
- The month spines in queries 01, 03, and 05 list the 12 months of 2025 by name. Query 10
  lists the days of 2025. They are built for this one year. A new year needs the spine
  updated. Query 08 is different. It builds its quarter spine from the first and last order
  dates, so it follows the data.
- Query scopes differ, and I kept them as written. Query 02 filters to 2025 orders on
  purpose. Queries 04, 06, and 07 use all orders in the table. On this data all orders are
  in 2025, so the results agree. If 2026 orders were added, those three queries would
  include them, while queries 01, 02, 03, 05, and 10 would not. Anyone reusing this pack
  should pick one scope and apply it everywhere.
- Dates are text. The schema checks that a date is present. It does not check that the text
  is a real calendar date. Query 09 handles an unparseable due date with its own bucket. An
  unparseable order date would group under a `NULL` month in the monthly queries and would
  not join to the spine. The checks would then catch the missing revenue, because the
  monthly sum would no longer equal the grand total.
- Query 04 rounded shares sum to 100.01% (unrounded, exactly 100%). Query 06 average gap is
  `NULL` for one-order customers and days-since is `NULL` for never-ordered customers. Those
  `NULL` values are correct; they mean the value does not exist yet, not zero.
- Query 10 rolling averages for 2025-01-01 to 2025-01-06 cover fewer than seven days. Read
  them as part-period averages. The first full seven-day average is on 2025-01-07.
- The pending orders table has no link back to the orders table. I cannot tell which sale an
  unpaid amount came from. The `status` column is always `unpaid` in this sample, and no
  query filters on it. A paid row added later would still be counted by query 09 until that
  filter is added.
- The 2024 baseline is monthly totals only. There are no 2024 orders. So I can compare
  revenue by month. I cannot compare 2024 weekdays, customers, or items.
- This is SQLite SQL. `strftime` and `julianday` are SQLite functions. The ideas carry over
  to other databases. The exact syntax does not. Each query would need small changes
  elsewhere.

## 13. File structure

```text
mini8-sql-date-time-analysis/
  DOCUMENTATION.md        this file
  README.md               project summary and verified results
  LICENSE                 proprietary licence, all rights reserved
  requirements.txt        Python 3.10+, standard library only
  .gitignore              ignores *.db, caches, venv, and .env
  data/
    README.md             data dictionary for the sample data
    schema.sql            four table definitions
    customers.csv         24 rows plus header
    orders.csv            250 rows plus header
    pending_orders.csv    12 rows plus header
    baseline_2024.csv     12 rows plus header
    demo.db               built database, rebuilt by the runner,
                          not kept in the repository
  sql/
    01_monthly_revenue_mom_growth.sql
    02_yoy_comparison.sql
    03_running_total.sql
    04_weekday_seasonality.sql
    05_month_spine_zero_months.sql
    06_days_since_last_order.sql
    07_signup_month_cohorts.sql
    08_quarterly_summary.sql
    09_aging_buckets.sql
    10_best_worst_days_rolling_avg.sql
  src/
    run_queries.py        generator, builder, runner, and checks
  outputs/
    01_monthly_revenue_mom_growth.txt
    02_yoy_comparison.txt
    03_running_total.txt
    04_weekday_seasonality.txt
    05_month_spine_zero_months.txt
    06_days_since_last_order.txt
    07_signup_month_cohorts.txt
    08_quarterly_summary.txt
    09_aging_buckets.txt
    10_best_worst_days_rolling_avg.txt
```

Start with `README.md` for the short version. Read `data/README.md` for the data dictionary.
Run `python3 src/run_queries.py` to rebuild everything and re-run the 44 checks. Then read
the SQL files in number order. Each one states its question and its pattern at the top.
