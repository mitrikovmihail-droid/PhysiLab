import re,collections,pathlib
P=pathlib.Path
files={str(p):p.read_text() for p in P('lib/catalog').glob('*.dart')}
docs={}
for p in P('docs').glob('*CATALOG.md'):
 for l in p.read_text().splitlines():
  m=re.search(r'\*\*(.*?)\*\*<br>`([^`]+)`',l)
  if m:docs[m[2]]=l.split(' | ')
idx={}
def add(k,i):
 assert k not in idx,k
 idx[k]=(f,s.count('\n',0,i)+1)
for f,s in sorted(files.items()):
 for m in re.finditer(r"(?m)^(?:  |final mixed = )(Entry|en|_ic|_mono|_ln|_cd|_lc|_m|_nt|_gate|_process|_lensEntry|_e)\(\s*'([^']+)'",s):
  t,k=m.groups()
  if t in ('_ic','_mono'):k='ics.'+k.lower()
  if t in ('_ln','_cd','_lc','_m','_nt'):k={'_ln':'ln','_cd':'cd','_lc':'lc','_m':'tc','_nt':'tc'}[t]+'.'+k
  add(k,m.start())
 for stem,prefix in [('network_methods','dc'),('transport','em'),('resonance','cp')]:
  if f.endswith('/'+stem+'.dart'):
   for m in re.finditer(r"^    \(\s*'(\w+)'\s*,\s*Tx",s,re.M):add(prefix+'.'+m[1],m.start())
 for m in re.finditer(r"'(an\.(?:cs|cd|cg)|ps\.(?:humidistat|thermostat|vccs|vcvs)|vt\.(?:pentode|tetrode)|74HC[35]7[34])'",s):
  k=m[1]
  if k.startswith('74'):k='ics.'+k.lower()
  if k not in idx:add(k,m.start())
 if f.endswith('/panels.dart'):
  for k in re.search(r'enum Panel \{ (.*?) \}',P('lib/digital/display.dart').read_text())[1].split(', '):add('cb.'+k,s.index('for (final p0'))
 if f.endswith('/microcontrollers.dart'):
  for k in re.findall(r"^  \w+\('(\w+)',",P('lib/circuit_solver/mcu8.dart').read_text(),re.M):add('cb.'+k,s.index('for (final chip in Mcu8.values)'))
assert idx.keys()==docs.keys()
sections={name:sec for sec,name in re.findall(r"Section\.(\w+), Tx\('([^']+)'",files['lib/catalog/entry.dart'])}
cats={}
for p in P('docs').glob('*CATALOG.md'):
 for l in p.read_text().splitlines():
  if l.startswith('## '):cat=l[3:].rsplit(' (',1)[0]
  if '**<br>`' in l:cats[l.split('**<br>`')[1].split('`')[0]]=sections[cat]
types={'сцена':'S','пост. ток':'D','пром. ток':'A','преходен процес':'T','логическа схема':'L'}
def published(k):
 return ''.join(types[t.split(' ×')[0]]*int((t.split(' ×')+['1'])[1]) for t in docs[k][-3].split(', '))
calls=dict.fromkeys('SceneDemo _fieldDemo _ron _schmitt _stray _wire ivScene outScene sc'.split(),'S')
calls.update(dc='D',acs='A',tran='T',LogicDemo='L',_logic='L')
pattern=r'\b('+'|'.join(calls)+r'|CircuitDemo|_audio|_cell|_driver|_impedance|_laplace|_phaseMachine|_sensorDemo)\('
found={}
for k,(f,i) in idx.items():
 lines=files[f].splitlines()
 end=min([j-1 for g,j in idx.values() if f==g and j>i]+[len(lines)])
 block='\n'.join(lines[i-1:end])
 found[k]=[(calls.get(m[1],m[1]),i+block.count('\n',0,m.start())) for m in re.finditer(pattern,block)]
def diff():
 return [k for k in idx if sorted(t for t,n in found[k])!=sorted(published(k))]
for k,(f,i) in idx.items():
 lines=files[f].splitlines()
 t=lines[i-1].strip().split('(')[0]
 out=[]
 for a,n in found[k]:
  if n>i and any(re.match(r'^(?:SceneDemo|CircuitDemo|LogicDemo) ',x) for x in lines[i:n]):continue
  if a=='CircuitDemo':
   sub='\n'.join(lines[n-1:]).split('CircuitDemo(',2)[1].split('\n      ),')[0]
   a='T' if 'mode: SimMode.transient' in sub else 'A' if 'mode: SimMode.ac' in sub else 'D'
  a=dict(_cell='T',_driver='T',_phaseMachine='T',_laplace='T',_impedance='A',_audio='T',_sensorDemo='T' if k=='sn.motion' else 'D').get(a,a)
  loop=re.search(r'for \(final \w+ in \[(.*?)\]\)\s*$',lines[n-2] if 'for (' not in lines[n-1] else lines[n-1].split('_laplace')[0])
  out.extend([(a,n)]*(len(loop[1].split(',')) if loop else 1))
 if t in ['_ic','_gate'] or k in ['ics.74hc373','ics.74hc374','ics.74hc573','ics.74hc574']:out.insert(0,('L',i))
 if t in ['_mono','_process','_lensEntry','_m','_ln','_lc','_cd','_nt']:out=[('S',i)]
 if k in ['em.resistivity','em.conductance','em.localOhm']:out=[('S',143)]
 if k in ['cp.quartz','cp.ceramicRes','cp.saw']:out=[('A',37)]
 if k in ['dc.nodal','dc.mesh','dc.tellegen','dc.millman']:out=[('D',231)]+{'dc.nodal':[('D',239)],'dc.tellegen':[('T',247)]}.get(k,[])
 if k=='em.maxwellLocal':out=[('S',52)]*4
 found[k]=out
assert not diff(),diff()
import csv
root=P(__file__).parent
kind={'S':'сцена','D':'DC','A':'AC','T':'преходен процес','L':'логическа схема'}
print(collections.Counter(cats.values()),collections.Counter(a for arr in found.values() for a,n in arr))
with (root/'AUDIT_MATRIX.tsv').open('w') as fp:
 w=csv.writer(fp,delimiter='\t',lineterminator='\n')
 w.writerow('ID категория име аспекти източник метод резултат отклонение сериозност поправка доказателство файл:ред'.split())
 for k,(f,i) in sorted(idx.items()):
  name=docs[k][1].split('**')[1]
  src=docs[k][-1].rstrip(' |')
  for key,cat,aspect,n,evidence in [(k,cats[k],'ID и брой демонстрации',i,published(k))]+[(f'{k}/{j}',kind[a],'декларация и тип',n,a) for j,(a,n) in enumerate(found[k])]:
   w.writerow([key,cat,name,aspect,src,'Dart ↔ каталог','PARTIAL','—','INFO','—',evidence,f'{f}:{n}'])
groups=collections.defaultdict(list)
for k,row in docs.items():groups[row[3]].append(k)
with (root/'REPEATS.tsv').open('w') as fp:
 for formula,keys in sorted(groups.items()):
  if len(keys)>1 and '$' in formula:print(formula,','.join(keys),sep='\t',file=fp)
