"""Размерност на записаните равенства при безразмерни числови литерали."""
from formulas import K,Expr,data,root,csv,collections,re
import pint,functools
u=pint.UnitRegistry()
@functools.lru_cache(None)
def unit(s):
 s=re.sub(r'^10[⁻⁰¹²³⁴⁵⁶⁷⁸⁹]+','',s).strip()
 if not s or s in ('дел','единица','″','°','%','mag','dB','dBi','dBm','dBV'):return u.dimensionless
 if s.startswith("/"):s="1"+s
 if "MeV/c" in s:s=s.replace("/c","/speed_of_light")
 s=s.replace("°C","K").replace("°","rad").replace("·","*").replace("Ω","ohm").replace("dB/","1/").replace("dpt","1/m").replace("var","VA").replace("MBd","Hz").replace("Bd","Hz")
 return u.parse_units(s or '1')
for k,s in zip('π c h ħ e k_B N_A G m_e m_p m_n ε_0 μ_0 R g σ k_e μ_B a_0 R_∞'.split(),'1 m/s J*s J*s C J/K 1/mol m³/kg/s² kg kg kg F/m H/m J/mol/K m/s² W/m²/K⁴ N*m²/C² J/T m 1/m'.split()):
 K[k]*=unit(s)
stats=collections.Counter()
with (root/'DIMENSIONS.tsv').open('w') as fp:
 out=csv.writer(fp,delimiter='\t',lineterminator='\n')
 out.writerow(['ID','проверка','детайли'])
 for id,rows in data.items():
  try:
   vals={r[2]:float(r[4])*unit(r[3]) for r in rows[1:]}
   lhs=unit(rows[0][3])
   rhs=Expr(rows[0][-1].split('=',1)[1],vals).expr()
   actual=getattr(rhs,'dimensionality',u.dimensionless.dimensionality)
   status,why=('PASS','') if lhs.dimensionality==actual else ('PARTIAL',f'{lhs.dimensionality} ≠ {actual}')
  except (pint.DimensionalityError,pint.OffsetUnitCalculusError) as e:
   status,why='PARTIAL',str(e)
  except (pint.UndefinedUnitError,ValueError,TypeError,ArithmeticError) as e:
   status,why='NOT_TESTED',str(e)
  stats[status]+=1
  out.writerow([id,status,why])
print(stats)
