# SQL practice · A small shop in Baku

[Open the SQLite script](shop.sql) or run `sqlite3 -header -column :memory: < shop.sql` in a shell with SQLite installed.

Eight fictional orders, including one cancellation. Prices are stored in qəpik and reported in AZN.

| Month | Revenue | Average order | Returned next month |
| --- | ---: | ---: | ---: |
| January | 60.00 | 20.00 | 50% |
| February | 55.00 | 27.50 | 50% |
| March | 50.00 | 25.00 | Unknown |

**Why did revenue fall in February despite a higher average order?** Paid order count dropped from three to two. The first query uses LAG to quantify the change across consecutive months in this sample.

The retention query removes repeat orders before joining adjacent months. March has no April observation. A final DENSE_RANK compares total spending across buyers.
