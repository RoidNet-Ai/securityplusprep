#!/usr/bin/env python3
"""Clean extra products for securityplusprep (audit 2026-12-18).
Guards: only exact legacy ids; Play deletes only DRAFT base plans;
RevenueCat legacy products are detached from entitlement/packages first.
Also tries to correct the Apple app SKU via ASC API and reads it back.
Modes: inspect | apply. Never touches the 6 correct products, prices,
releases or review submissions."""
import json,os,sys,time,urllib.error,urllib.request
import jwt,requests
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession
MODE=sys.argv[1] if len(sys.argv)>1 else "inspect"
PKG="com.roidnet.securityplusprep"
PLAY_LEGACY=["sec_pro_monthly","sec_pro_yearly"]
RC_LEGACY={"pro_lifetime","pro_monthly:monthly","pro_weekly:weekly","pro_yearly:yearly","sec_pro_monthly:monthly","sec_pro_yearly:yearly"}
# --- Apple ---
API="https://api.appstoreconnect.apple.com"
def asc_token():
    now=int(time.time())
    return jwt.encode({"iss":os.environ["ASC_ISSUER_ID"],"iat":now,"exp":now+900,"aud":"appstoreconnect-v1"},os.environ["ASC_KEY_P8"],algorithm="ES256",headers={"kid":os.environ["ASC_KEY_ID"],"typ":"JWT"})
def asc(method,path,body=None,**params):
    r=requests.request(method,API+path,headers={"Authorization":"Bearer "+asc_token(),"Content-Type":"application/json"},params=params or None,json=body,timeout=60)
    d=r.json() if r.content else {}
    print("ASC",method,path,"->",r.status_code)
    if r.status_code>=300: print(" ASC_ERROR",json.dumps(d)[:800])
    return r.status_code,d
_,d=asc("GET","/v1/apps",**{"filter[bundleId]":PKG})
app=d["data"][0]; print("APPLE_APP",app["id"],"sku=",app["attributes"].get("sku"),"bundle=",app["attributes"].get("bundleId"),"name=",app["attributes"].get("name"))
if MODE=="apply" and app["attributes"].get("sku")!="securityplusprep":
    asc("PATCH",f"/v1/apps/{app['id']}",{"data":{"type":"apps","id":app["id"],"attributes":{"sku":"securityplusprep"}}})
    _,d=asc("GET",f"/v1/apps/{app['id']}")
    print("APPLE_SKU_AFTER",(d.get("data") or {}).get("attributes",{}).get("sku"))
for g in asc("GET",f"/v1/apps/{app['id']}/subscriptionGroups")[1].get("data",[]):
    for sub in asc("GET",f"/v1/subscriptionGroups/{g['id']}/subscriptions")[1].get("data",[]):
        print("APPLE_SUB",sub["attributes"].get("productId"),sub["attributes"].get("state"))
for iap in asc("GET",f"/v1/apps/{app['id']}/inAppPurchasesV2")[1].get("data",[]):
    print("APPLE_IAP",iap["attributes"].get("productId"),iap["attributes"].get("state"))
# --- Play ---
c=service_account.Credentials.from_service_account_file("play-sa.json",scopes=["https://www.googleapis.com/auth/androidpublisher"])
s=AuthorizedSession(c); B=f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PKG}"
def play_subs():
    r=s.get(B+"/subscriptions"); print("PLAY_SUBS",r.status_code)
    out={}
    for x in r.json().get("subscriptions",[]):
        states=[bp.get("state") for bp in x.get("basePlans",[])]
        print(" PLAY_SUB",x["productId"],states); out[x["productId"]]=states
    r=s.get(B+"/oneTimeProducts"); print("PLAY_OTPS",r.status_code)
    for x in r.json().get("oneTimeProducts",[]):
        print(" PLAY_OTP",x["productId"],[po.get("state") for po in x.get("purchaseOptions",[])])
    return out
subs=play_subs()
if MODE=="apply":
    for pid in PLAY_LEGACY:
        if pid not in subs: print("PLAY_LEGACY_ABSENT",pid); continue
        if any(st!="DRAFT" for st in subs[pid]):
            print("PLAY_LEGACY_NOT_DRAFT_SKIP",pid,subs[pid]); continue
        r=s.delete(f"{B}/subscriptions/{pid}")
        print("PLAY_DELETE",pid,r.status_code,r.text[:600])
    print("PLAY_AFTER"); play_subs()
# --- RevenueCat ---
RC="https://api.revenuecat.com/v2"; PROJ="proj1c333b1a"
def rc(method,path,body=None):
    req=urllib.request.Request(RC+path,data=json.dumps(body).encode() if body is not None else None,method=method,
        headers={"Authorization":"Bearer "+os.environ["REVENUECAT_DEV_KEY"],"Content-Type":"application/json","Accept":"application/json"})
    try:
        with urllib.request.urlopen(req,timeout=60) as resp:
            raw=resp.read().decode(); return resp.status,(json.loads(raw) if raw else {})
    except urllib.error.HTTPError as e:
        raw=e.read().decode("utf-8","replace")
        try: return e.code,json.loads(raw)
        except Exception: return e.code,{"raw":raw[:500]}
def rc_products():
    st,d=rc("GET",f"/projects/{PROJ}/products?limit=100"); print("RC_PRODUCTS",st,len(d.get("items",[])))
    for p in sorted(d.get("items",[]),key=lambda x:x.get("store_identifier","")):
        print(" RC_PRODUCT",p.get("store_identifier"),p.get("type"),p.get("state"),p["id"])
    return d.get("items",[])
products=rc_products()
legacy=[p for p in products if p.get("store_identifier") in RC_LEGACY]
print("RC_LEGACY",[(p["store_identifier"],p["id"]) for p in legacy])
if MODE=="apply" and legacy:
    ids=[p["id"] for p in legacy]
    _,ents=rc("GET",f"/projects/{PROJ}/entitlements?limit=100")
    for e in ents.get("items",[]):
        st,d=rc("POST",f"/projects/{PROJ}/entitlements/{e['id']}/actions/detach_products",{"product_ids":ids})
        print("RC_DETACH_ENTITLEMENT",e.get("lookup_key"),st,json.dumps(d)[:300] if st>=300 else "")
    _,offs=rc("GET",f"/projects/{PROJ}/offerings?limit=100")
    for o in offs.get("items",[]):
        _,pkgs=rc("GET",f"/projects/{PROJ}/offerings/{o['id']}/packages?limit=100")
        for pkg in pkgs.get("items",[]):
            st,d=rc("POST",f"/projects/{PROJ}/packages/{pkg['id']}/actions/detach_products",{"product_ids":ids})
            print("RC_DETACH_PACKAGE",o.get("lookup_key"),pkg.get("lookup_key"),st,json.dumps(d)[:300] if st>=300 else "")
    for p in legacy:
        st,d=rc("DELETE",f"/projects/{PROJ}/products/{p['id']}")
        print("RC_DELETE",p["store_identifier"],st,json.dumps(d)[:500] if st>=300 else "")
    print("RC_AFTER"); rc_products()
print("DONE",MODE)
