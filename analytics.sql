-- One row per paid order. Directly joining items to refunds multiplies amounts.
CREATE VIEW sales AS
WITH basket AS (
  SELECT order_id, sum(qty*price) AS gross, sum(discount) AS discount
  FROM items GROUP BY order_id
), credits AS (
  SELECT order_id, sum(amount) AS refunded FROM refunds GROUP BY order_id
)
SELECT o.id, o.buyer, o.channel, date(o.placed,'start of month') AS month,
       b.gross, b.discount, coalesce(c.refunded,0) AS refunded,
       b.gross-b.discount-coalesce(c.refunded,0) AS net
FROM orders o JOIN basket b ON o.id=b.order_id
LEFT JOIN credits c ON o.id=c.order_id WHERE o.state='paid';

-- Attribute later credits back to the sale month. Complete 2025 calendar.
CREATE VIEW monthly AS
WITH RECURSIVE calendar(month) AS (
  VALUES('2025-01-01') UNION ALL SELECT date(month,'+1 month') FROM calendar WHERE month<'2025-12-01'
), totals AS (
  SELECT month, count(*) AS orders, count(DISTINCT buyer) AS buyers,
         sum(gross) AS gross, sum(discount) AS discount, sum(refunded) AS refunded, sum(net) AS net
  FROM sales GROUP BY month
), series AS (
  SELECT month, coalesce(orders,0) AS orders, coalesce(buyers,0) AS buyers,
         coalesce(gross,0) AS gross, coalesce(discount,0) AS discount,
         coalesce(refunded,0) AS refunded, coalesce(net,0) AS net
  FROM calendar LEFT JOIN totals USING(month)
)
SELECT *, round(net/100.0/nullif(orders,0),2) AS aov_azn,
       round(100.0*(net-lag(net) OVER w)/nullif(lag(net) OVER w,0),2) AS change_pct,
       sum(net) OVER (ORDER BY month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS trailing_net
FROM series WINDOW w AS (ORDER BY month);

-- Additive month-over-month bridge. Delta net = gross change + discount impact + refund impact.
CREATE VIEW bridge AS
WITH by_channel AS (
  SELECT month, channel, count(*) AS orders, sum(gross) AS gross,
         sum(discount) AS discount, sum(refunded) AS refunded, sum(net) AS net
  FROM sales GROUP BY month, channel
)
SELECT a.month,a.channel,a.orders,a.net,
       a.gross-b.gross AS gross_change, b.discount-a.discount AS discount_impact,
       b.refunded-a.refunded AS refund_impact, a.net-b.net AS net_change
FROM by_channel a LEFT JOIN by_channel b ON b.channel=a.channel AND b.month=date(a.month,'-1 month');

-- Calendar retention: a buyer may skip months and return. Future cells are absent.
CREATE VIEW cohorts AS
WITH activity AS (
  SELECT DISTINCT buyer,month FROM sales
), first_seen AS (
  SELECT buyer,min(month) AS cohort FROM activity GROUP BY buyer
), sizes AS (
  SELECT cohort,count(*) AS initial FROM first_seen GROUP BY cohort
), retained AS (
  SELECT cohort,month,count(*) AS active FROM first_seen JOIN activity USING(buyer)
  GROUP BY cohort,month
)
SELECT cohort, m.month, cast(strftime('%m',m.month) AS INTEGER) -
       cast(strftime('%m',cohort) AS INTEGER) AS age,
       initial, coalesce(active,0) AS active,
       round(100.0*coalesce(active,0)/initial,1) AS retained_pct
FROM sizes CROSS JOIN monthly m LEFT JOIN retained r USING(cohort,month)
WHERE m.month>=cohort;

-- RFM snapshot as of the close of December. Ties share the same spend rank.
CREATE VIEW customers AS
SELECT s.buyer, cast(julianday('2025-12-31')-julianday(max(o.placed)) AS INTEGER) AS recency_days,
       count(*) AS frequency,sum(net) AS monetary,
       dense_rank() OVER (ORDER BY sum(net) DESC) AS spend_rank
FROM sales s JOIN orders o USING(id) GROUP BY s.buyer;
