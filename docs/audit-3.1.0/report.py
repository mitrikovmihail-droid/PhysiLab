"""Обединяване на резултатите по ID. Изпълнява се след всички проверки."""
from index import root,csv,collections,re
def read(name):return list(csv.reader((root/(name+'.tsv')).open(),delimiter='\t'))[1:]
def save(name,header,rows):
 with (root/(name+'.tsv')).open('w') as f:
  w=csv.writer(f,delimiter='\t',lineterminator='\n')
  w.writerow(header.split())
  w.writerows(rows)
m={r[0]:r for r in read('AUDIT_MATRIX')}
t=read('TEXT')
assert len(m)==len(t)+len(read('RUNTIME'))==2372
for i in [4,5]:
 d=collections.defaultdict(list)
 for r in t:d[r[i]].append(r[0])
 save('DUP'+('BG' if i==4 else 'EN'),'ID описание',[(','.join(v),k) for k,v in d.items() if len(v)>1])
flags={'mech.newton1':('F01 F02','MEDIUM','Термин и отрицателна граница','Уточняване на знака и симетричен отстъп'),'op.fresneleq':('F06','HIGH','Извън областта на ъгъла','Физически интервал'),'cb.esp8266':('F09','MEDIUM','MHz за битова скорост','Mbit/s')}
for k in ('ln.balun','cp.heatpipe'):flags[k]=('F05','HIGH','Пропуснат корен','Проверка за нула и модул')
for k in ('an.monostable','sd.lascr','sm.gummelpoon'):flags[k]=('F11','HIGH','noConvergence','Независимо решение')
for r in t:
 k=r[0];a=m[k]
 assert r[1]==a[1] and all(r[2:6])
 a[3]='ID, раздел, BG/EN полета, брой демонстрации'
 a[5]='Registry.all + статичен индекс'
 a[10]+=' TEXT.tsv'
 if k in flags:
  code,sev,problem,fix=flags[k]
  a[6:10]=['PARTIAL' if code=='F11' else 'FAIL',problem,sev,fix]
  a[10]+=' FINDINGS.md '+code
for k,typ,_ in read('RUNTIME'):
 a=m[k]
 assert a[1]==dict(dc='DC',ac='AC',scene='сцена',transient='преходен процес',logic='логическа схема')[typ]
 a[3]='тип, '+dict(scene='кадри и параметри',logic='стимули и повторяемост').get(typ,'възли и мощност')
 a[5]='Flutter + статичен индекс'
 a[10]='RUNTIME.tsv '+dict(scene='FRAMES.tsv BOUNDS.tsv',logic='LOGIC.tsv').get(typ,'BALANCE.tsv')
 if k=='mech.newton1/0':a[10]+=' MOTION.tsv'
for k,p,x,bad,err in read('BOUNDS'):
 if bad or err:m[k][7:10]=[f'{p}={x} → {bad or err}','INFO','Проверка за особеност и съобщение']
save('AUDIT_MATRIX','ID категория име аспекти източник метод резултат отклонение сериозност поправка доказателство файл:ред',m.values())
for name,mode,attempt,delta,tol,place in read('SPICE'):
 k='/'.join(name.rsplit('_',1))
 a=m[k]
 a[3]+=', ngspice'
 a[10]+=' SPICE.tsv '+name
 if float(delta)>=float(tol):
  a[7:10]=['F12 Δ='+delta,'HIGH','Сверка на модела и стъпката']
for k in ('an.monostable','sd.lascr','sm.gummelpoon'):
 m[k+'/0'][7:10]=m[k][7:10]
for k in ('ics.74ls47','ics.74121','ics.74hc160','ics.74hc189','cb.esp32','cb.esp8266','cb.pico','wr.boards'):
 m[k][10]+=' SOURCES.md'
save('AUDIT_MATRIX','ID категория име аспекти източник метод резултат отклонение сериозност поправка доказателство файл:ред',m.values())
