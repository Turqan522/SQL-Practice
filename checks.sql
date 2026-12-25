-- Zero means success. Each query must emit one scalar violation count.
SELECT 'order grain' AS test, abs(count(*)-(SELECT count(*) FROM orders WHERE state='paid')) AS failures FROM sales
UNION ALL SELECT 'duplicate orders',count(*)-count(DISTINCT id) FROM sales
UNION ALL SELECT 'invalid net',count(*) FROM sales WHERE net<0
UNION ALL SELECT 'credit validity',count(*) FROM refunds r JOIN orders o ON r.order_id=o.id
  WHERE state!='paid' OR processed<placed
UNION ALL SELECT 'ledger',abs((SELECT sum(net) FROM monthly)
  -(SELECT sum(qty*price-discount) FROM items i JOIN orders o ON i.order_id=o.id WHERE state='paid')
  +(SELECT sum(amount) FROM refunds))
UNION ALL SELECT 'accounting bridge',count(*) FROM bridge
  WHERE gross_change+discount_impact+refund_impact<>net_change
UNION ALL SELECT 'cohort bounds',count(*) FROM cohorts WHERE active>initial OR (age=0 AND active<>initial)
UNION ALL SELECT 'cohort coverage',abs(count(*)-78) FROM cohorts
UNION ALL SELECT 'buyer reconciliation',abs(sum(monetary)-(SELECT sum(net) FROM monthly)) FROM customers
UNION ALL SELECT 'active buyers',count(*) FROM monthly m WHERE buyers<>(SELECT sum(active) FROM cohorts c WHERE c.month=m.month);
