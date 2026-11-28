import json,sys
# compare_json.py <before dir> <after dir>: every value 1.1.1 saved, as 1.2 saved it again.
# New keys are fine; a changed or missing old value is printed. Weeks/cards/tasks matched by id.
b,a=sys.argv[1],sys.argv[2]
def load(d,f):
    try: return json.load(open(f"{d}/{f}"))
    except Exception as e: return None
problems=0
def cmp(path,old,new):
    global problems
    if isinstance(old,dict):
        if not isinstance(new,dict): print("CHANGED",path,old,"->",new); problems+=1; return
        for k,v in old.items():
            if k not in new:
                # absent == default false/empty in Swift encoders that skip nils? report
                print("MISSING",path+"."+k,"was",json.dumps(v)[:80]); problems+=1
            else: cmp(path+"."+k,v,new[k])
    elif isinstance(old,list):
        if old and isinstance(old[0],dict) and "id" in old[0]:
            nm={x.get("id"):x for x in new} if isinstance(new,list) else {}
            for x in old:
                if x["id"] not in nm: print("GONE",path,x.get("title") or x.get("name") or x.get("startDay") or x["id"]); problems+=1
                else: cmp(path+"["+str(x.get("title") or x.get("name") or x.get("id"))+"]",x,nm[x["id"]])
            if isinstance(new,list):
                ni0=set(x["id"] for x in new); oi=[x["id"] for x in old if x["id"] in ni0]; ni=[x["id"] for x in new if x["id"] in set(oi)]
                oids=set(x["id"] for x in old)
                for x in new:
                    if x["id"] not in oids: print("ADDED",path,x.get("title") or x.get("name") or x.get("startDay") or x["id"])
                if oi!=ni: print("REORDERED",path); problems+=1
        elif old!=new: print("CHANGED",path,json.dumps(old)[:80],"->",json.dumps(new)[:80]); problems+=1
    elif old!=new: print("CHANGED",path,json.dumps(old)[:80],"->",json.dumps(new)[:80]); problems+=1
ob,oa=load(b,"checklist.json"),load(a,"checklist.json")
# weeks: by id
cmp("weeks",ob,oa)
cmp("settings",load(b,"settings.json"),load(a,"settings.json"))
new_keys=set()
def keys(x,acc):
    if isinstance(x,dict):
        acc.update(x.keys()); [keys(v,acc) for v in x.values()]
    elif isinstance(x,list): [keys(v,acc) for v in x]
kb,ka=set(),set(); keys(ob,kb); keys(oa,ka); keys(load(b,"settings.json"),kb); keys(load(a,"settings.json"),ka)
print("new keys in 1.2's file:",sorted(ka-kb))
print("PROBLEMS",problems)
