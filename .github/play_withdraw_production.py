#!/usr/bin/env python3
"""Withdraw the production release (crashing build reported by owner).
Removes all production releases in one edit and commits WITHOUT sending
for review (changesNotSentForReview=true), so the crashing build cannot
be published. Reversible: a fixed build is uploaded as a new versionCode.
Bundle stays in Play (bundles cannot be deleted); only the track release
is removed. API only, no secret values printed.
"""
import json, sys
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession
PKG='com.roidnet.securityplusprep'
c=service_account.Credentials.from_service_account_file('play-sa.json',scopes=['https://www.googleapis.com/auth/androidpublisher'])
s=AuthorizedSession(c)
B=f'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PKG}'
def new_edit():
    r=s.post(B+'/edits',json={}); print('EDIT',r.status_code, r.text[:300] if not r.ok else ''); r.raise_for_status(); return r.json()['id']
eid=new_edit()
t=s.get(f'{B}/edits/{eid}/tracks/production'); print('PROD_BEFORE',t.status_code,json.dumps(t.json())[:1000])
r=s.put(f'{B}/edits/{eid}/tracks/production',json={'track':'production','releases':[]})
print('PROD_CLEAR_PUT',r.status_code,r.text[:1000])
if not r.ok: sys.exit(1)
v=s.post(f'{B}/edits/{eid}:validate'); print('VALIDATE',v.status_code,v.text[:1000])
c2=s.post(f'{B}/edits/{eid}:commit',params={'changesNotSentForReview':'true'})
print('COMMIT_NOT_SENT_FOR_REVIEW',c2.status_code,c2.text[:1000])
if not c2.ok:
    # Fallback: plain commit (still removes the release).
    eid2=new_edit()
    s.put(f'{B}/edits/{eid2}/tracks/production',json={'track':'production','releases':[]})
    c3=s.post(f'{B}/edits/{eid2}:commit'); print('COMMIT_PLAIN',c3.status_code,c3.text[:1000])
    if not c3.ok: sys.exit(1)
eid=new_edit()
t=s.get(f'{B}/edits/{eid}/tracks')
for tr in t.json().get('tracks',[]):
    print('TRACK',tr['track'],[(x.get('status'),x.get('versionCodes'),x.get('name')) for x in tr.get('releases',[])])
s.delete(f'{B}/edits/{eid}')
print('RESULT production-withdrawn')
