"""Compare standalone probe with exact ngspice samples. Never call a modified-model reference a pass."""
import json
import sys

ORDER = {
    'an.amreceiver_0': [0, 1, 2, 4, 3],
    'pw.boost_0': [0, 1, 2],
    'pw.chargepump_1': [0, 1, 2],
    'pw.sepic_0': [0, 2, 1, 3],
    'sd.scs_0': [0, 4, 1, 3, 2],
}
PRODUCTION = {k: 4 if k == 'an.amreceiver_0' else 1 for k in ORDER}
reference = json.load(open(sys.argv[1]))
rows = [json.loads(line) for line in open(sys.argv[2])]
failed = False
for name, mapping in ORDER.items():
    actual = next(row for row in rows if row['id'] == name and row['m'] == PRODUCTION[name])
    ref = reference[name]
    if 'error' in actual:
        print(name, actual['error']); failed = True; continue
    assert len(actual['v']) == len(ref['v'])
    predicted = [[v[i] for i in mapping] for v in actual['v']]
    scale = max(1e-6, *(abs(v) for row in ref['v'] for v in row))
    error = max(abs(a - b) for row, expected in zip(predicted, ref['v']) for a, b in zip(row, expected)) / scale
    same = ref.get('try', 0) == 0
    ok = same and error < .01
    print(f'{name}: {error:.6%}, try={ref.get("try")}, {"PASS" if ok else "NOT VERIFIED"}')
    failed |= not ok
sys.exit(1 if failed else 0)
