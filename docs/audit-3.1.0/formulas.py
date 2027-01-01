"""Независим интерпретатор на изписаните равенства, без Dart AST."""
import csv,math,re,collections
from pathlib import Path
import scipy.constants as c
root=Path(__file__).parent
K=dict(π=math.pi,c=c.c,h=c.h,ħ=c.hbar,e=c.e,k_B=c.k,N_A=c.N_A,G=c.G,m_e=c.m_e,m_p=c.m_p,m_n=c.m_n,ε_0=c.epsilon_0,μ_0=c.mu_0,R=c.R,g=c.g,sigma=c.sigma,σ=c.sigma,k_e=1/(4*math.pi*c.epsilon_0),μ_B=c.value('Bohr magneton'),a_0=c.value('Bohr radius'))
K['R_∞']=c.Rydberg
func=dict(sin=math.sin,cos=math.cos,tan=math.tan,arcsin=math.asin,arccos=math.acos,arctan=math.atan,ln=math.log,lg=math.log10,log2=math.log2,cot=lambda x:1/math.tan(x),cosh=math.cosh,sinh=math.sinh,tanh=math.tanh,erfc=math.erfc)
class Expr:
 def __init__(self,s,vals):
  self.v=K|vals
  self.keys=sorted(self.v,key=len,reverse=True)
  self.s=re.sub(r'_\{([^{}]+)\}',r'_\1',re.sub(r'\\v\{([^{}]+)\}',r'\1',s)).replace(chr(39),'′').replace('−','-').strip()
 def eat(self,t):
  if self.s.startswith(t):
   self.s=self.s[len(t):].lstrip()
   return True
  return False
 def atom(self):
  for a,b in [('(',')'),('{','}'),('|','|')]:
   if self.eat(a):
    x=self.expr(b)
    if not self.eat(b):raise ValueError(self.s)
    return abs(x) if a=='|' else x
  if self.eat('\\frac'):return self.atom()/self.atom()
  if self.eat('\\sqrt'):return self.atom()**0.5
  if self.eat('\\root'):
   n=self.atom()
   return self.atom()**(1/n)
  if self.eat('\\erfc'):return math.erfc(self.atom())
  if self.eat('\\e'):return math.exp(self.atom())
  if self.eat('\\'):
   for name in sorted(func,key=len,reverse=True):
    if self.eat(name):
     power=self.atom() if self.eat('^') else 1
     return func[name](self.atom())**power
   raise ValueError(self.s)
  num=re.match(r'\d+(?:\.\d+)?',self.s)
  if num:
   self.eat(num[0])
   return float(num[0])
  for k in self.keys:
   if self.eat(k):return self.v[k]
  raise ValueError(self.s)
 def expr(self,end=''):
  total=0.
  while True:
   term=-1 if self.eat('-') else 1
   while True:
    self.eat('·')
    divide=self.eat('/')
    x=self.atom()
    if self.eat('^'):x=x**self.atom()
    term=term/x if divide else term*x
    if not self.s or self.s[0] in '+-'+end:break
   total+=term
   if not self.s or self.s[0]==end:return total
   self.eat('+')
data=collections.defaultdict(list)
for r in list(csv.reader((root/'CALC.tsv').open(),delimiter='\t'))[1:]:data[r[0]].append(r)
cnt=collections.Counter()
with (root/'EQUATIONS.tsv').open('w') as fp:
 w=csv.writer(fp,delimiter='\t',lineterminator='\n')
 w.writerow('ID цел вход резултат еталон грешка проверка'.split())
 for id,rows in data.items():
  values={r[2]:float(r[4]) for r in rows}
  lhs=rows[0][2]
  rhs=rows[0][-1].split('=',1)[1]
  for r in rows:
   targets=[float(x) for x in r[5].split(',') if x]
   if r==rows[0] and not targets:raise ValueError(id)
   for x in targets:
    v=values|{r[2]:x}
    try:
     ref=Expr(rhs,{k:y for k,y in v.items() if k!=lhs}).expr()
     err=abs(ref-v[lhs])/max(abs(v[lhs]),abs(ref),1e-300)
     state='PASS' if err<=1e-8 else 'PARTIAL'
    except (ValueError,TypeError,ArithmeticError) as e:
     ref=str(e);err='';state='NOT_TESTED'
    w.writerow([id,r[2],x,v[lhs],ref,err,state])
    cnt[r==rows[0],state]+=1
print(cnt)
