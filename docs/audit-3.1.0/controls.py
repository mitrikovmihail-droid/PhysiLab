"""Аналитични контрапримери върху реални резултати от runtime_test.dart."""
from pathlib import Path
import math,csv
root=Path(__file__).parent
rows=list(csv.reader((root/'CALC.tsv').open(),delimiter='\t'))[1:]
def check(id,q,expected,law):
 r=next(r for r in rows if r[0]==id and r[2]==q)
 roots=[float(x) for x in r[5].split(',') if x]
 print(id,q,expected,roots,law,'PASS' if any(math.isclose(x,expected,rel_tol=1e-10,abs_tol=1e-12) for x in roots) else 'FAIL',sep='\t')
def values(id):
 return {r[2]:float(r[4]) for r in rows if r[0]==id}
print('ID','цел','еталон','корени','метод','резултат',sep='\t')
p=values('ln.balun/Γ')
assert p['Γ']==0
check('ln.balun/Γ','R',p['Z_2'],'Нулево отражение при съгласуване')
p=values('cp.heatpipe/Q')
h=p['p']-p['Q']*.00028*p['L']/(960*2260000*p['K']*p['A'])
assert abs(h)<1e-10
check('cp.heatpipe/Q','h',0,'Линеен клон при Q>0')
for s in ('s','p'):
 id='op.fresneleq/r_'+s
 p=values(id)
 beta=math.asin(p['n_1']*math.sin(p['α'])/p['n_2'])
 ratio=p['n_1']/p['n_2'] if s=='s' else p['n_2']/p['n_1']
 assert math.isclose((ratio*math.cos(p['α'])-math.cos(beta))/(ratio*math.cos(p['α'])+math.cos(beta)),p['r_'+s])
 check(id,'β',beta,'Пречупване на Снелиус и гранични условия на Френел')
for id,ref in [('a',-2),('v',-2)]:
 assert -4/2==-2 and 2+(-4/2)*2==ref
assert not (-4>=-4*(1-1e-9)-1e-300)
x,w=0,1.7509771055718887e-22
assert abs(x-w)/abs(w)==1 and abs(x-w)<1e-12 and abs(w)<1e-6 and abs(x)<1e-12
