"""Finds story lines where a clone steps onto a mark someone already stands on
(v0.53; Casper: "make sure in all scenes the characters dont overlap").
Follows every branch ([jump], [jump_if], choices). Run from the repo root:
    python3 tools/check_story_marks.py
The story player also moves whoever is on a mark off it, so this only finds
scenes that lose a clone by accident."""
import sys
import re,glob
def run(f):
    lines=[l.strip() for l in open(f)]
    labels={}
    for i,l in enumerate(lines):
        m=re.match(r'\[label (\S+)\]',l)
        if m: labels[m.group(1)]=i
    seen=set(); found=set()
    stack=[(0,())]
    while stack:
        i,st=stack.pop()
        while i<len(lines):
            key=(i,st)
            if key in seen: break
            seen.add(key)
            l=lines[i]; on=dict(st)
            m=re.match(r'\[show (\w+) (\w+)(?: (\w+))?',l)
            if m:
                who,slot=m.group(1),(m.group(3) or 'center')
                t=[o for o,s in on.items() if s==slot and o!=who]
                if t: found.add(f"{f}:{i+1} show {who} on {slot} over {t}")
                for o in t: on.pop(o)
                on[who]=slot; st=tuple(sorted(on.items())); i+=1; continue
            m=re.match(r'\[move (\w+) (\w+)',l)
            if m:
                who,slot=m.group(1),m.group(2)
                t=[o for o,s in on.items() if s==slot and o!=who]
                if t: found.add(f"{f}:{i+1} move {who} to {slot} over {t}")
                for o in t: on.pop(o)
                on[who]=slot; st=tuple(sorted(on.items())); i+=1; continue
            m=re.match(r'\[hide (\w+)',l)
            if m: on.pop(m.group(1),None); st=tuple(sorted(on.items())); i+=1; continue
            if l.startswith('[end'): break
            m=re.match(r'\[jump (\S+)\]',l)
            if m: i=labels.get(m.group(1),len(lines)); continue
            m=re.match(r'\[jump_if \S+ \S+ (\S+)\]',l)
            if m: stack.append((labels.get(m.group(1),len(lines)),st)); i+=1; continue
            if l.startswith('- ') and '->' in l:
                # a run of choices: each one is a path
                j=i
                while j<len(lines) and lines[j].startswith('- ') and '->' in lines[j]:
                    stack.append((labels.get(lines[j].split('->')[1].strip(),len(lines)),st)); j+=1
                break
            i+=1
    return found
allf=set()
for f in sorted(glob.glob('story/**/*.txt',recursive=True)):
    allf|=run(f)
for x in sorted(allf): print(x)
sys.exit(1 if allf else 0)
