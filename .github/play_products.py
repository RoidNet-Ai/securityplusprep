#!/usr/bin/env python3
"""Inspect/create/activate Play products pro_weekly/monthly/yearly/lifetime.
Prices US base weekly 7.99 monthly 14.99 yearly 59.99 lifetime 89.99;
regional prices via pricing:convertRegionPrices. Modes: inspect|apply.
Never submits for review (product APIs are separate from edits)."""
import json,sys
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession
pkg=sys.argv[1] if len(sys.argv)>1 else 'com.roidnet.securityplusprep'
mode=sys.argv[2] if len(sys.argv)>2 else 'inspect'
c=service_account.Credentials.from_service_account_file('play-sa.json',scopes=['https://www.googleapis.com/auth/androidpublisher'])
s=AuthorizedSession(c)
B=f'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{pkg}'
# Discount offer (welcome): yearly 59.99->44.99, lifetime 89.99->64.99.
TARGETS={'pro_weekly':7.99,'pro_monthly':14.99,'pro_yearly':59.99,'pro_lifetime':89.99,'pro_yearly_discount':44.99,'pro_lifetime_discount':64.99}
PERIODS={'pro_weekly':'P1W','pro_monthly':'P1M','pro_yearly':'P1Y','pro_yearly_discount':'P1Y'}
TITLES={'pro_weekly':('Pro Weekly','Unlock all questions for a week'),'pro_monthly':('Pro Monthly','Unlock all questions for a month'),'pro_yearly':('Pro Yearly','Unlock all questions for a year'),'pro_lifetime':('Pro Lifetime','Unlock all questions forever'),'pro_yearly_discount':('Pro Yearly Offer','Unlock all questions for a year'),'pro_lifetime_discount':('Pro Lifetime Offer','Unlock all questions forever')}
# Localized product listings (en-US/ar/es-ES) for every product.
LOC_TITLES={
 'pro_weekly':{'en-US':('Pro Weekly','Unlock all questions for a week'),'ar':('Pro أسبوعي','افتح كل الأسئلة لمدة أسبوع'),'es-ES':('Pro Semanal','Desbloquea todo por una semana')},
 'pro_monthly':{'en-US':('Pro Monthly','Unlock all questions for a month'),'ar':('Pro شهري','افتح كل الأسئلة لمدة شهر'),'es-ES':('Pro Mensual','Desbloquea todo por un mes')},
 'pro_yearly':{'en-US':('Pro Yearly','Unlock all questions for a year'),'ar':('Pro سنوي','افتح كل الأسئلة لمدة سنة'),'es-ES':('Pro Anual','Desbloquea todo por un año')},
 'pro_lifetime':{'en-US':('Pro Lifetime','Unlock all questions forever'),'ar':('Pro مدى الحياة','افتح كل الأسئلة للأبد'),'es-ES':('Pro De por vida','Desbloquea todo para siempre')},
 'pro_yearly_discount':{'en-US':('Pro Yearly Offer','Unlock all questions for a year'),'ar':('Pro سنوي - عرض','افتح كل الأسئلة لمدة سنة'),'es-ES':('Pro Anual Oferta','Desbloquea todo por un año')},
 'pro_lifetime_discount':{'en-US':('Pro Lifetime Offer','Unlock all questions forever'),'ar':('Pro مدى الحياة - عرض','افتح كل الأسئلة للأبد'),'es-ES':('Pro De por vida Oferta','Desbloquea todo para siempre')},
}
def listings(suf,benefits=False):
    out=[]
    for lang,(title,desc) in LOC_TITLES[suf].items():
        item={'languageCode':lang,'title':title,'description':desc}
        if benefits: item['benefits']=['Unlock all questions']
        out.append(item)
    return out
def money(v,cur='USD'):
    u=int(v); n=int(round((v-u)*1e9)); q={'currencyCode':cur,'units':str(u)}
    if n: q['nanos']=n
    return q
def val(p): return int(p.get('units','0'))+p.get('nanos',0)/1e9 if p else None
def convert(usd):
    r=s.post(B+'/pricing:convertRegionPrices',json={'price':money(usd)})
    print('CONVERT',usd,r.status_code, r.text[:500] if not r.ok else '')
    if not r.ok: return {},None
    d=r.json(); return d.get('convertedRegionPrices',{}),d.get('convertedOtherRegionsPrice',{})
def inspect():
    r=s.get(B+'/subscriptions'); print('SUBS',r.status_code)
    subs={x['productId']:x for x in r.json().get('subscriptions',[])} if r.ok else {}
    for pid,x in subs.items():
        for bp in x.get('basePlans',[]):
            rc={c2['regionCode']:val(c2.get('price')) for c2 in bp.get('regionalConfigs',[]) if c2['regionCode']=='US'}
            print('SUB',pid,bp['basePlanId'],bp.get('state'),'US=',rc.get('US'),'regions=',len(bp.get('regionalConfigs',[])))
    r=s.get(B+'/oneTimeProducts'); print('OTPS',r.status_code)
    otps={x['productId']:x for x in r.json().get('oneTimeProducts',[])} if r.ok else {}
    for pid,x in otps.items():
        for po in x.get('purchaseOptions',[]):
            rc={c2['regionCode']:val(c2.get('price')) for c2 in po.get('regionalPricingAndAvailabilityConfigs',[]) if c2['regionCode']=='US'}
            print('OTP',pid,po.get('purchaseOptionId'),po.get('state'),'US=',rc.get('US'),'regions=',len(po.get('regionalPricingAndAvailabilityConfigs',[])))
    return subs,otps
subs,otps=inspect()
if mode!='apply': sys.exit(0)
ok=True
for suf in ('pro_weekly','pro_monthly','pro_yearly','pro_yearly_discount'):
    pid=suf if suf=='pro_yearly_discount' else f'{pkg}.{suf}'  # qualified discount id too long for Play
    if pid in subs:
        print(suf,'exists')
        r=s.patch(f'{B}/subscriptions/{pid}',params={'updateMask':'listings','regionsVersion.version':'2026/01'},json={'productId':pid,'listings':listings(suf,benefits=True)})
        print(' PATCH_LISTINGS',suf,r.status_code,r.text[:400] if not r.ok else ''); ok=ok and r.ok
        for bp in subs[pid].get('basePlans',[]):
            if bp.get('state')!='ACTIVE':
                r=s.post(f"{B}/subscriptions/{pid}/basePlans/{bp['basePlanId']}:activate",json={})
                print(' ACTIVATE',bp['basePlanId'],r.status_code,r.text[:500]); ok=ok and r.ok
        continue
    conv,other=convert(TARGETS[suf])
    regional=[{'regionCode':rc,'newSubscriberAvailability':True,'price':(price.get('price') if isinstance(price,dict) and 'price' in price else price)} for rc,price in conv.items()]
    if not any(x['regionCode']=='US' for x in regional):
        regional.append({'regionCode':'US','newSubscriberAvailability':True,'price':money(TARGETS[suf])})
    title,desc=TITLES[suf]
    body={'productId':pid,'listings':listings(suf,benefits=True),'basePlans':[{'basePlanId':suf.replace('pro_','').replace('_','-'),'autoRenewingBasePlanType':{'billingPeriodDuration':PERIODS[suf],'gracePeriodDuration':'P3D','resubscribeState':'RESUBSCRIBE_STATE_ACTIVE'},'regionalConfigs':regional,'otherRegionsConfig':{'usdPrice':(other or {}).get('usdPrice',money(TARGETS[suf])),'eurPrice':(other or {}).get('eurPrice',money(round(TARGETS[suf]*0.92,2),'EUR')),'newSubscriberAvailability':True}}]}
    r=s.post(B+'/subscriptions',params={'productId':pid,'regionsVersion.version':'2026/01'},json=body)
    print('CREATE_SUB',pid,r.status_code,r.text[:1000]); ok=ok and r.ok
    if r.ok:
        bp_id=suf.replace('pro_','').replace('_','-')
        r=s.post(f'{B}/subscriptions/{pid}/basePlans/{bp_id}:activate',json={})
        print(' ACTIVATE',bp_id,r.status_code,r.text[:500]); ok=ok and r.ok
for suf in ('pro_lifetime','pro_lifetime_discount'):
    pid=f'{pkg}.{suf}'
    if pid in otps:
        print(suf,'exists')
        r=s.post(B+'/oneTimeProducts:batchUpdate',json={'requests':[{'oneTimeProduct':{'packageName':pkg,'productId':pid,'listings':listings(suf)},'updateMask':'listings','regionsVersion':{'version':'2026/01'},'latencyTolerance':'PRODUCT_UPDATE_LATENCY_TOLERANCE_LATENCY_TOLERANT'}]})
        print(' PATCH_LISTINGS',suf,r.status_code,r.text[:400] if not r.ok else ''); ok=ok and r.ok
        for po in otps[pid].get('purchaseOptions',[]):
            if po.get('state')!='ACTIVE':
                r=s.post(f"{B}/oneTimeProducts/{pid}/purchaseOptions:batchUpdateStates",json={'requests':[{'activatePurchaseOptionRequest':{'packageName':pkg,'productId':pid,'purchaseOptionId':po['purchaseOptionId']}}]})
                print(' ACTIVATE_OTP batchUpdateStates',po['purchaseOptionId'],r.status_code,r.text[:800]); ok=ok and r.ok
    else:
        conv,other=convert(TARGETS[suf])
        regional=[{'regionCode':rc,'price':(price.get('price') if isinstance(price,dict) and 'price' in price else price),'availability':'AVAILABLE'} for rc,price in conv.items()]
        if not any(x['regionCode']=='US' for x in regional):
            regional.append({'regionCode':'US','price':money(TARGETS[suf]),'availability':'AVAILABLE'})
        body={'packageName':pkg,'productId':pid,'listings':listings(suf),'purchaseOptions':[{'purchaseOptionId':'buy','buyOption':{'legacyCompatible':True},'regionalPricingAndAvailabilityConfigs':regional,'newRegionsConfig':{'usdPrice':(other or {}).get('usdPrice',money(TARGETS[suf])),'eurPrice':(other or {}).get('eurPrice',money(round(TARGETS[suf]*0.92,2),'EUR')),'availability':'AVAILABLE'}}]}
        r=s.post(B+'/oneTimeProducts:batchUpdate',json={'requests':[{'oneTimeProduct':body,'updateMask':'listings,purchaseOptions','regionsVersion':{'version':'2026/01'},'allowMissing':True,'latencyTolerance':'PRODUCT_UPDATE_LATENCY_TOLERANCE_LATENCY_TOLERANT'}]})
        print('CREATE_OTP',pid,r.status_code,r.text[:1000]); ok=ok and r.ok
        if r.ok:
            r=s.post(f"{B}/oneTimeProducts/{pid}/purchaseOptions:batchUpdateStates",json={'requests':[{'activatePurchaseOptionRequest':{'packageName':pkg,'productId':pid,'purchaseOptionId':'buy'}}]})
            print(' ACTIVATE_OTP buy batchUpdateStates',r.status_code,r.text[:800]); ok=ok and r.ok
print('--- AFTER ---'); inspect()
sys.exit(0 if ok else 1)
