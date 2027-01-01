"""Diagnostic only: compare successful complete native traces; never generate release reference."""
import argparse,bisect,collections,csv,json,math,pathlib
p=argparse.ArgumentParser();p.add_argument('bundle');p.add_argument('directory');p.add_argument('divisor',type=int);p.add_argument('--failed',nargs='*',required=True);p.add_argument('--tsv');args=p.parse_args()
b=json.load(open(args.bundle));tol={'dc':2e-6,'ac':2e-4,'transient':1e-2};failed=set(args.failed);assert failed <= set(b['cases']);result={}
for id,c in b['cases'].items():
 if id=='an.detector_1' or id in failed:continue
 a=c['app'];root=pathlib.Path(args.directory);m=json.load(open(root/(id+'.json')));mode=m['mode'];width=m['nodes']-1;native_width=(2*width if mode=='ac' else width)+1;branches=m.get('breakdownBranches',[])
 rows=[list(map(float,l.split())) for l in open(root/(id+'.dat')) if l.strip()]
 assert all(len(r)==native_width+(2*len(branches) if mode!='ac' else 0) and all(map(math.isfinite,r)) for r in rows)
 if branches and mode!='ac':
  vt=1.380649e-23*300/1.602176634e-19
  assert all((u-v)/(2*vt)<=80 for row in rows for u,v in zip(row[native_width::2],row[native_width+1::2]))
 rows=[r[:native_width] for r in rows]
 if mode=='transient':
  ts=[r[0] for r in rows];assert abs(ts[-1]-m['stop'])<=max(1e-15,m['stop']*1e-10) and all(x<=y for x,y in zip(ts,ts[1:]))
  assert a['t']==[(i-.4142)/12*m['stop'] for i in range(1,13)];native=[]
  for t in a['t']:
   i=bisect.bisect_left(ts,t);assert i<len(ts) and (i>0 or ts[i]==t);assert t not in m['events']
   if ts[i]==t:
    j=bisect.bisect_right(ts,t);assert all(r[1:]==rows[i][1:] for r in rows[i:j]);native.extend(rows[i][1:]);continue
   u,v=rows[i-1],rows[i];assert not any(u[0]<=e<=v[0] for e in m['events']);w=(t-u[0])/(v[0]-u[0]);native.extend(x+(y-x)*w for x,y in zip(u[1:],v[1:]))
  app=[x for r in a['v'] for x in r]
  if id=='pw.bridge_1':raise ValueError('bridge comparison requires differential-node pair treatment')
 else:
  assert len(rows)==1;native=rows[0][1:];app=a['v']
 assert len(native)==len(app) and all(map(math.isfinite,app))
 worst=max(range(len(native)),key=lambda i:abs(native[i]-app[i]));scale=max(1e-6,*map(abs,native));rel=abs(native[worst]-app[worst])/scale
 result[id]={'mode':mode,'rel':rel,'pass':rel<tol[mode],'index':worst,'app':app[worst],'native':native[worst]}
print(args.divisor,len(result),collections.Counter((r['mode'],r['pass']) for r in result.values()))
for k in ('sd.tvs_0','sd.zener_0','ac.harmonics3_0'):
 if k in result:print(k,result[k]['rel'])
for k,r in result.items():
 if not r['pass']:print(k,r)
if args.tsv:
 with open(args.tsv,'w') as f:
  w=csv.writer(f,delimiter='\t');w.writerow(['id','mode','relative_error','pass','worst_index','app','native'])
  for id,r in sorted(result.items()):w.writerow([id,*r.values()])
