import sys,re
# Drops what the 1.2 rules change on purpose (stepUsed, task order by day) so the rest of a diff stands out.
lines=open(sys.argv[1]).read().split("\n")
out=[];block=[]
def flush():
    global block
    # group task + its subtask lines, sort tasks by title
    tasks=[];cur=None
    for l in block:
        if l.startswith("  - "):
            cur=[l];tasks.append(cur)
        elif cur is not None: cur.append(l)
    tasks.sort(key=lambda t:t[0])
    for t in tasks: out.extend(t)
    block=[]
for l in lines:
    l=re.sub(r" stepUsed=\S+","",l)
    l=re.sub(r"^# 1\.1\.1 opened|^# 1\.2 opened","# opened",l)
    if l.startswith("  - ") or l.startswith("      ["): block.append(l)
    else:
        flush(); out.append(l)
flush()
print("\n".join(out))
