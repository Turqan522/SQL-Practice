"""Build an isolated SQLite warehouse, validate, export and exercise failure cases."""
import csv
import sqlite3
from pathlib import Path

ROOT = Path(__file__).parent
db = sqlite3.connect(':memory:')
for file in ('seed.sql', 'analytics.sql'):
    db.executescript((ROOT / file).read_text())
checks = (ROOT / 'checks.sql').read_text()
results = dict(db.execute(checks))
if any(v != 0 for v in results.values()):
    raise ValueError(results)
print(len(results), 'checks passed')
out = ROOT / 'results'
out.mkdir(exist_ok=True)
for view, order in [('monthly', 'month'), ('bridge', 'month,channel'),
                    ('cohorts', 'cohort,age'), ('customers', 'spend_rank,buyer')]:
    cur = db.execute(f'SELECT * FROM {view} ORDER BY {order}')
    with (out / (view + '.csv')).open('w', newline='') as f:
        writer = csv.writer(f, lineterminator='\n')
        writer.writerow([col[0] for col in cur.description])
        writer.writerows(cur)

# Mutation checks run only in memory, after export.
db.execute('SAVEPOINT bad_credit')
db.execute("INSERT INTO refunds VALUES(-1,1,'2025-01-30',999999)")
assert dict(db.execute(checks))['invalid net'] == 1
db.execute('ROLLBACK TO bad_credit')
db.execute("UPDATE orders SET state='cancelled' WHERE placed LIKE '2025-04-%'")
assert db.execute("SELECT net, aov_azn FROM monthly WHERE month='2025-04-01'").fetchone() == (0, None)
assert db.execute("SELECT change_pct FROM monthly WHERE month='2025-05-01'").fetchone()[0] is None
print('Excess credit and empty month scenarios passed')
