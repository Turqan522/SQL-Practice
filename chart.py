"""Render the order-to-revenue bridge and retention triangle without dependencies."""
from pathlib import Path
import csv
from calendar import month_abbr

root = Path(__file__).parent


def read(name):
    with (root / 'results' / (name + '.csv')).open() as f:
        return list(csv.DictReader(f))


svg = ['<svg xmlns="http://www.w3.org/2000/svg" width="960" height="620" viewBox="0 0 960 620">',
       '<rect width="960" height="620" fill="#09192b" rx="14"/>']


def text(x, y, label, size=14, color='#ddecff', anchor='start'):
    svg.append(f'<text x="{x}" y="{y}" fill="{color}" font-size="{size}" font-family="sans-serif" text-anchor="{anchor}">{label}</text>')


def box(x, y, w, h, color):
    svg.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="3" fill="{color}"/>')


text(32, 35, 'Net sales by month   /   AZN', 22)
text(923, 34, 'SIMULATED SHOP    •    2025', 13, '#69e5cd', 'end')
for i, row in enumerate(read('monthly')):
    x = 68 + 75*i
    value = int(row['net']) / 100
    h = round(value / 140)
    box(x-23, 195-h, 46, h, '#ffae76' if i == 10 else '#53d6c3')
    text(x, 185-h, f'{value:,.0f}', anchor='middle')
    text(x, 216, month_abbr[i+1], anchor='middle')
text(32, 264, 'Buyer retention   /   % of original cohort', 21)
text(923, 264, 'Blank cells are future months', 14, '#aec9e6', 'end')
for i in range(12):
    text(32, 317+i*25, month_abbr[i+1])
    text(135+i*69, 291, 'M+'+str(i), anchor='middle')
for row in read('cohorts'):
    x = 135 + int(row['age'])*69
    y = 317 + (int(row['cohort'][5:7])-1)*25
    v = float(row['retained_pct'])
    box(x-32, y-16, 64, 22, '#%02x%02x%02x' % (17, 46+int(v*1.6), 74+int(v)))
    text(x, y, f'{v:g}', 13, '#061727' if v>70 else '#ffffff', 'middle')
(root / 'dashboard.svg').write_text('\n'.join(svg+['</svg>'])+'\n')
