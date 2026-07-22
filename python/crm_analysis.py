"""
Salesforce CRM Reporting - Python Analysis
Author: Mark Jesson Esparagoza | Data Analyst
Description: Python companion to crm_analysis.sql.
             Loads CRM JSON, runs 6 reporting analyses, prints results.
"""

import json, os
from datetime import date, datetime
from collections import defaultdict

DATA_PATH = os.path.join(os.path.dirname(__file__), 'data', 'crm_sample.json')
with open(DATA_PATH) as f:
    data = json.load(f)

accounts      = {a['account_id']: a for a in data['accounts']}
opportunities = [o for o in data['opportunities'] if not o.get('is_deleted')]
activities    = data.get('activities', [])

def parse_date(s):
    try: return datetime.strptime(s, '%Y-%m-%d').date() if s else None
    except: return None

today   = date.today()
exclude = {'Closed Won', 'Closed Lost'}
SEP     = '=' * 60


# Q1 Pipeline by Stage
print(SEP)
print('Q1: Sales Pipeline by Stage')
print(SEP)
pipeline = defaultdict(lambda: {'count': 0, 'total': 0.0})
for opp in opportunities:
    if opp.get('stage') not in exclude:
        pipeline[opp['stage']]['count'] += 1
        pipeline[opp['stage']]['total'] += opp.get('amount', 0)
rows = sorted(pipeline.items(), key=lambda x: -x[1]['total'])
print(f"  {'Stage':<22} {'Deals':>6} {'Total Value':>14} {'Avg Deal':>12}")
print('-' * 58)
for s, v in rows:
    avg = v['total'] / v['count']
    print(f"  {s:<22} {v['count']:>6}  ${v['total']:>12,.0f}  ${avg:>10,.0f}")


# Q2 Funnel Drop-off
print('\nQ2: Funnel Drop-off Analysis')
print('-' * 46)
FUNNEL = ['Prospecting','Qualification','Needs Analysis',
          'Value Proposition','Decision Makers','Proposal Sent',
          'Negotiation','Closed Won','Closed Lost']
counts = defaultdict(int)
for o in data['opportunities']:
    counts[o.get('stage','?')] += 1
prev = None
for s in FUNNEL:
    n    = counts.get(s, 0)
    conv = f'{n/prev*100:.1f}%' if prev else 'n/a'
    print(f'  {s:<22} {n:>4}  {conv:>8}')
    if n: prev = n


# Q3 Rep Performance
print('\nQ3: Rep Performance vs Quota')
print('-' * 72)
yr   = today.year
reps = defaultdict(lambda: {'won': 0, 'rev': 0.0, 'quota': 0.0})
for o in opportunities:
    cd = parse_date(o.get('close_date'))
    if not cd or cd.year != yr: continue
    r = o.get('owner_name', '?')
    reps[r]['quota'] = max(reps[r]['quota'], o.get('quota', 0))
    if o['stage'] == 'Closed Won':
        reps[r]['won'] += 1
        reps[r]['rev'] += o.get('amount', 0)
print(f"  {'Rep':<20} {'Won':>4} {'Revenue':>12} {'Quota':>12} {'Attain%':>8}  Status")
for r, v in sorted(reps.items(), key=lambda x: -(x[1]['rev']/max(x[1]['quota'],1))):
    pct  = v['rev'] / v['quota'] * 100 if v['quota'] else 0
    flag = 'ON TARGET' if v['rev'] >= v['quota'] else 'BELOW'
    print(f"  {r:<20} {v['won']:>4}  ${v['rev']:>11,.0f}  ${v['quota']:>11,.0f} {pct:>7.1f}%  {flag}")


# Q4 Stale Deals
print('\nQ4: Stale Deals (No Activity 30+ Days)')
print('-' * 70)
last_act = {}
for a in activities:
    oid = a.get('opportunity_id')
    d   = parse_date(a.get('activity_date'))
    if d and (oid not in last_act or d > last_act[oid]): last_act[oid] = d
stale = []
for o in opportunities:
    if o.get('stage') in exclude: continue
    oid  = o['opportunity_id']
    last = last_act.get(oid)
    days = (today - last).days if last else 9999
    if days > 30: stale.append((o, days))
stale.sort(key=lambda x: -x[1])
print(f"  {'Opportunity':<25} {'Rep':<16} {'Stage':<18} {'Days Idle':>10}")
for o, d in stale[:8]:
    label = 'No activity' if d == 9999 else str(d)
    name  = o.get('opportunity_name','')[:24]
    print(f"  {name:<25} {o.get('owner_name','')[:15]:<16} {o.get('stage','')[:17]:<18} {label:>10}")


# Q5 Deal Size & Sales Cycle
print('\nQ5: Avg Deal Size & Sales Cycle (Closed Won)')
print('-' * 52)
won = defaultdict(lambda: {'n': 0, 'rev': 0.0, 'days': []})
for o in opportunities:
    if o['stage'] != 'Closed Won': continue
    r = o.get('owner_name','?')
    won[r]['n']   += 1
    won[r]['rev'] += o.get('amount', 0)
    cl = parse_date(o.get('close_date'))
    cr = parse_date(o.get('created_date'))
    if cl and cr: won[r]['days'].append((cl - cr).days)
print(f"  {'Rep':<20} {'Won':>4} {'Avg Deal':>12} {'Avg Cycle':>10}")
for r, v in sorted(won.items(), key=lambda x: -(x[1]['rev']/max(x[1]['n'],1))):
    avg_d = v['rev'] / v['n']
    avg_c = sum(v['days']) / len(v['days']) if v['days'] else 0
    print(f"  {r:<20} {v['n']:>4}  ${avg_d:>10,.0f}  {avg_c:>8.0f}d")


# Q6 Top Accounts
print('\nQ6: Top Accounts by Closed Revenue')
print('-' * 65)
acct_rev = defaultdict(lambda: {'n': 0, 'rev': 0.0})
for o in opportunities:
    if o['stage'] == 'Closed Won':
        acct_rev[o.get('account_id')]['n']   += 1
        acct_rev[o.get('account_id')]['rev'] += o.get('amount', 0)
print(f"  {'Account':<25} {'Industry':<16} {'Deals':>6} {'Revenue':>14}")
for aid, v in sorted(acct_rev.items(), key=lambda x: -x[1]['rev'])[:10]:
    a    = accounts.get(aid, {})
    name = a.get('account_name', str(aid))[:24]
    ind  = a.get('industry', '')[:15]
    print(f"  {name:<25} {ind:<16} {v['n']:>6}  ${v['rev']:>13,.0f}")

print('\n' + SEP)
print('Analysis complete.')
print(SEP)
