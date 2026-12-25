-- Run in a fresh SQLite session. Monetary values are integer qəpik.
CREATE TEMP TABLE orders (
    id INTEGER PRIMARY KEY, buyer TEXT, placed DATE, amount INTEGER, status TEXT
);
INSERT INTO orders VALUES
(1,'A','2026-01-02',2500,'paid'), (2,'B','2026-01-05',3000,'paid'),
(3,'A','2026-01-20',500,'paid'), (4,'C','2026-01-25',800,'cancelled'),
(5,'A','2026-02-02',4000,'paid'), (6,'C','2026-02-15',1500,'paid'),
(7,'B','2026-03-03',3000,'paid'), (8,'C','2026-03-04',2000,'paid');

CREATE TEMP VIEW paid AS
SELECT buyer, date(placed,'start of month') AS month, amount
FROM orders WHERE status='paid';

-- How much did the average order bring in? What changed since last month?
WITH totals AS (
    SELECT month, sum(amount)/100.0 AS revenue_azn, avg(amount)/100.0 AS aov_azn
    FROM paid GROUP BY month
)
SELECT *, revenue_azn - lag(revenue_azn) OVER (ORDER BY month) AS change_azn
FROM totals ORDER BY month;

-- Which share of active buyers returned the following month?
-- Count each buyer once and exclude the final month without follow-up.
WITH active AS (SELECT DISTINCT buyer, month FROM paid)
SELECT a.month, count(*) AS buyers, count(b.buyer) AS returning_buyers,
       round(100.0 * count(b.buyer) / count(*), 1) AS retained_pct
FROM active a LEFT JOIN active b
ON a.buyer=b.buyer AND b.month=date(a.month,'+1 month')
WHERE a.month < (SELECT max(month) FROM active)
GROUP BY a.month ORDER BY a.month;

-- Equal customer spending receives the same rank.
SELECT buyer, sum(amount)/100.0 AS spending_azn,
       dense_rank() OVER (ORDER BY sum(amount) DESC) AS spending_rank
FROM paid GROUP BY buyer ORDER BY spending_rank, buyer;
