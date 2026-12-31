"""Решава с ngspice списъците, изнесени от приложението.

SPICE_OUT=/tmp/n.json flutter test test/laboratory/spice_test.dart
python3 tool/reference/spice_reference.py /tmp/n.json
"""
import json, pathlib, re, subprocess, sys, tempfile

src = json.loads(pathlib.Path(sys.argv[1]).read_text())
res = {}
for name, text in src.items():
    run = text.replace('.end\n', '.options gmin=1e-15 reltol=1e-7\n.control\nop\nprint all\n.endc\n.end\n')
    with tempfile.TemporaryDirectory() as d:
        f = pathlib.Path(d) / 'a.cir'
        f.write_text(run)
        o = subprocess.run(['ngspice', '-b', str(f)], capture_output=True, text=True, cwd=d)
    v = {n: float(x) for n, x in re.findall(r'^v\((\d+)\) = (\S+)', o.stdout, re.M)} or {n: float(x) for n, x in re.findall(r'^V?\(?(\d+)\)? = (\S+)', o.stdout, re.M)}
    assert v, o.stdout + o.stderr
    res[name] = {'text': text, 'v': v}
p = pathlib.Path(__file__).parents[2] / 'test/fixtures/spice_reference.json'
p.write_text(json.dumps(res, indent=1, ensure_ascii=False) + '\n')
print({k: v['v'] for k, v in res.items()})
