"""Сверка на ограничено подмножество аритметични изрази с архивни вектори."""
import ast,json,math,operator,itertools
from index import root,idx,found,files,P,re,csv,collections
vectors=json.loads(P('test/fixtures/reference.json').read_text())
ops={ast.Add:operator.add,ast.Sub:operator.sub,ast.Mult:operator.mul,ast.Div:operator.truediv}
funcs={n:getattr(math,n) for n in 'sqrt sin cos tan asin acos atan atan2 exp log pow sinh cosh tanh'.split()}
funcs.update(sq=lambda x:x*x,min=min,max=max)
const={'pi':math.pi,'_g':9.80665}
def calc(x,v):
 if isinstance(x,ast.Constant) and type(x.value) in (float,int):return float(x.value)
 if isinstance(x,ast.Name):return const[x.id]
 if isinstance(x,ast.Attribute) and x.value.id=='K':return const[x.attr]
 if isinstance(x,ast.Subscript) and x.value.id=='v':return v[x.slice.value]
 if isinstance(x,ast.BinOp):return ops[type(x.op)](calc(x.left,v),calc(x.right,v))
 if isinstance(x,ast.UnaryOp) and isinstance(x.op,ast.USub):return -calc(x.operand,v)
 if isinstance(x,ast.Call):return funcs[x.func.id](*(calc(a,v) for a in x.args))
 raise ValueError
for k,exp in re.findall(r'static const (\w+) = (.*?);',P('lib/core/constants.dart').read_text()):
 try:const[k]=calc(ast.parse(exp.replace('math.',''),mode='eval').body,{})
 except (ValueError,KeyError,SyntaxError,AttributeError):pass
rows=[]
for id,tests in vectors.items():
 k,j=id.split('/')
 f,i=idx[k]
 start=found[k][int(j)][1]
 lines=files[f].splitlines()
 stop=min([n for key,(path,num) in idx.items() if path==f for n in [num]+[a for _,a in found[key]] if n>start]+[len(lines)+1])
 candidates=[]
 for n in range(start,stop):
  m=re.match(r"\s*o\('([^']+)', '[^']*', '[^']*', '[^']*', \(v\) => (.*)\),$",lines[n-1])
  if m:
   try:candidates.append((m[1],ast.parse(m[2].split(', show:')[0],mode='eval').body,n))
   except SyntaxError:pass
 for a,case in enumerate(tests):
  v=case['in'].copy()
  for key,node,n in candidates:
   try:v[key]=calc(node,v)
   except (ValueError,ArithmeticError,KeyError,AttributeError,TypeError):continue
   if key not in case['out']:continue
   ref=case['out'][key]
   rows.append([id,a,key,v[key],ref,'PASS' if math.isclose(v[key],ref,rel_tol=1e-10,abs_tol=0) else 'PARTIAL',f'{f}:{n}'])
def save(name,header,rows):
 with (root/name).open('w') as fp:
  w=csv.writer(fp,delimiter='\t',lineterminator='\n')
  w.writerow(header.split())
  w.writerows(rows)
save('VECTORS.tsv','ID случай изход Python архив съвпадение код',rows)
print(len(vectors),sum(map(len,vectors.values())),len(set(x[0] for x in rows)),len(set(x[-1] for x in rows)),collections.Counter(x[-2] for x in rows))
exp=[]
for n,line in enumerate(files['lib/catalog/experiments.dart'].splitlines(),1):
 for k,j in re.findall(r"Experiment\('([^']+)'(?:, (\d+))?\)",line):
  a=int(j or 0)
  exp.append([k,a,found[k][a][0],n])
save('EXPERIMENTS.tsv','ID индекс тип ред_experiments.dart',exp)
print('experiments',len(exp),len(set(x[0] for x in exp)))
