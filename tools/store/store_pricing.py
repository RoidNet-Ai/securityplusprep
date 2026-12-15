#!/usr/bin/env python3
"""Apply decided US-base prices (2026-12-15 competitor study) to Play.
weekly $7.99, monthly $14.99, yearly $59.99, lifetime $89.99.
Other Play regions scaled by USD ratio. Apple pricing is applied by
tools/ios/asc_iap_align.py (USA price point + equalizations).
Modes: inspect | apply. Never submits for review."""
import json,os,sys,subprocess
mode=sys.argv[1] if len(sys.argv)>1 else 'inspect'
targets={'pro_weekly':{'USD':7.99},'pro_monthly':{'USD':14.99},'pro_yearly':{'USD':59.99},'pro_lifetime':{'USD':89.99}}
# Reuse proven .github/play_pricing.py (ported from sibling app).
sa=os.environ.get('PLAY_SA_JSON','')
if sa and not os.path.exists('play-sa.json'):
    open('play-sa.json','w').write(sa)
pkg=os.environ.get('PACKAGE_NAME','com.roidnet.securityplusprep')
r=subprocess.run([sys.executable,'.github/play_pricing.py',pkg,mode,json.dumps(targets)])
sys.exit(r.returncode)
