-- Deterministic demonstration ledger. All amounts are in Azerbaijani qəpik.
PRAGMA foreign_keys = ON;
CREATE TABLE orders (
  id INTEGER PRIMARY KEY, buyer INTEGER NOT NULL, placed TEXT NOT NULL,
  channel TEXT NOT NULL CHECK(channel IN ('app','web')),
  state TEXT NOT NULL CHECK(state IN ('paid','cancelled'))
);
CREATE TABLE items (
  order_id INTEGER REFERENCES orders, line INTEGER, qty INTEGER CHECK(qty>0),
  price INTEGER CHECK(price>=0), discount INTEGER CHECK(discount BETWEEN 0 AND qty*price),
  PRIMARY KEY(order_id,line)
);
CREATE TABLE refunds (
  id INTEGER PRIMARY KEY, order_id INTEGER REFERENCES orders,
  processed TEXT NOT NULL, amount INTEGER NOT NULL CHECK(amount>0)
);
WITH RECURSIVE
months(m) AS (VALUES(0) UNION ALL SELECT m+1 FROM months WHERE m<11),
seq(n) AS (VALUES(1) UNION ALL SELECT n+1 FROM seq WHERE n<300)
INSERT INTO orders
SELECT m*1000+n, 1+((n*73+m*47+n*n*3)%503),
       date('2025-01-01','+'||m||' months','+'||((n*17+m)%28)||' days'),
       CASE WHEN n%3=0 THEN 'web' ELSE 'app' END,
       CASE WHEN n%17=0 THEN 'cancelled' ELSE 'paid' END
FROM months CROSS JOIN seq WHERE n<=110+m*12;

WITH lines(i) AS (VALUES(1),(2),(3)), details AS (
  SELECT id, i, 1+(id+i)%2 AS qty, 700+(id*31+i*397)%4200 AS price,
         CASE WHEN placed >= '2025-11-01' AND channel='app' THEN 30 ELSE 5 END AS pct
  FROM orders CROSS JOIN lines WHERE i<=1+id%3
)
INSERT INTO items SELECT id,i,qty,price,qty*price*pct/100 FROM details;

-- Two partial credits can refer to the same order. Some settle in the next month.
INSERT INTO refunds
SELECT id*10+1,id,date(placed,'+8 days'),300 FROM orders WHERE state='paid' AND id%7=0
UNION ALL
SELECT id*10+2,id,date(placed,'+19 days'),100 FROM orders WHERE state='paid' AND id%35=0;
