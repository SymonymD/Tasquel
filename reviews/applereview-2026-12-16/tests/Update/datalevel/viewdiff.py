import sys,re,collections
# viewdiff.py old-view new-view: per opened day and week, tasks only in one version, or changed
def parse(p):
    d=collections.OrderedDict(); opened=week=card=None
    for l in open(p).read().split("\n"):
        if l.startswith("# "): opened=l[2:]; continue
        if l.startswith("## week"): week=l.split()[2]; continue
        if l.startswith("* "): card=l[2:].split(" (")[0]; continue
        m=re.match(r'  - \[(.)\] "(.*?)" (.*)',l)
        if m and week:
            rest=re.sub(r" stepUsed=\S+","",m.group(3)); rest=re.sub(r" day=\d","",rest) if "date=" in rest else rest
            d.setdefault((opened,week),{})[(card,m.group(2))]=m.group(1)+" "+rest
    return d
o,n=parse(sys.argv[1]),parse(sys.argv[2])
for k in list(o.keys())+[k for k in n if k not in o]:
    a,b=o.get(k,{}),n.get(k,{})
    for t in sorted(set(a)|set(b)):
        if a.get(t)!=b.get(t): print(k[0],k[1],t,"\n    1.2:",a.get(t),"\n    1.3:",b.get(t))
