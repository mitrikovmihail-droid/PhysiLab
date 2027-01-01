"""Свързване с оригиналните TSV, без запис върху тях. Изпълнява се от корена."""
import csv
import io
import pathlib
import subprocess
import tempfile

P = pathlib.Path
audit = '07c311ec7193b0becd5ec634ff977b46bcdd8eb3'
folder = 'docs/audit-3.1.0'
here = P(__file__).parent

def read(name):
    return subprocess.check_output(['git', 'show', f'{audit}:{folder}/{name}'])

def parse(data):
    return list(csv.reader(io.StringIO(data.decode()), delimiter='\t'))

def group(rows):
    return {row[0]: row for row in rows[1:]}

with tempfile.TemporaryDirectory() as tmp:
    out = P(tmp)
    for name in ['index.py', 'check.py', 'formulas.py', 'dimensions.py', 'CALC.tsv']:
        (out / name).write_bytes(read(name))
    # Проверяваме ефекта само от двете нови единици. Не подменяме архивни корени.
    calc = parse(read('CALC.tsv'))
    for row in calc:
        if row[:3] == ['tc.pfm/f', 'tc.pfm', 'K']:
            row[3] = 'Hz/V'
        if row[:3] == ['mt.optpower/L', 'mt.optpower', 'L']:
            row[3] = 'dBm'
    with (out / 'CALC.tsv').open('w') as fp:
        csv.writer(fp, delimiter='\t').writerows(calc)
    for script in ['check.py', 'dimensions.py']:
        subprocess.run(['python3', str(out / script)], check=True)
    current = group(parse((out / 'AUDIT_MATRIX.tsv').read_bytes()))
    dims = group(parse((out / 'DIMENSIONS.tsv').read_bytes()))
    vectors = {tuple(r[:3]): r for r in parse((out / 'VECTORS.tsv').read_bytes())[1:]}

routes = {
    'BALANCE': 'KCL и мощност, test/solver/refinement_test.dart, независим обход остава',
    'BOUNDS': 'test/audit_vectors_test.dart, еднопараметричен обход в текущите граници',
    'CALC': 'test/calculator/calculator_test.dart, пълнота на корените не е доказана',
    'CONTROLS': 'test/calculator/audit_regression_test.dart F05/F06',
    'DUPBG': 'ръчно сравнение на текстовете BG',
    'DUPEN': 'ръчно сравнение на текстовете EN',
    'EQUATIONS': 'архивен корен, не е нов износ',
    'EXPERIMENTS': 'статичен индекс check.py, очаква физически опит',
    'FRAMES': 'test/simulation, изисква сравнение на кадри',
    'LOGIC': 'test/digital, очаква сверка на всички състояния',
    'MOTION': 'F01/F02, очаква нов растерен трак',
    'PARTS': 'test/laboratory/every_part_test.dart, изисква сверка с паспорт',
    'REPEATS': 'еднакъв запис на формула, изисква контекст',
    'RUNTIME': 'test/ui, test/simulation, изисква ръчен преглед',
    'SPECIAL': 'test/audit_vectors_test.dart SPECIAL',
    'SPICE': 'виж NATIVE_BG.tsv и REVIEW_BG.md, без автоматично приемане на стария еталон',
    'TEXT': 'test/docs_test.dart, изисква ръчен научен и езиков преглед',
    'UNITS': 'test/calculator, очаква повторен пълен износ на преобразуванията',
}
names = subprocess.check_output(['git', 'ls-tree', '--name-only', audit + ':' + folder], text=True).splitlines()
with (here / 'TRACE_BG.tsv').open('w') as fp:
    write = csv.writer(fp, delimiter='\t', lineterminator='\n').writerow
    write(['файл', 'редове включително', 'ID или обхват', 'проверка или оставаща работа'])
    for name in sorted(n for n in names if n.endswith('.tsv')):
        key = name[:-4]
        rows = parse(read(name))
        offset = 1 if key == 'REPEATS' else 2
        links = []
        for i, row in enumerate(rows[offset-1:], offset):
            ref = row[0]
            note = routes.get(key)
            if key == 'AUDIT_MATRIX':
                note = 'статичен индекс ' + current[ref][-1] + ', ръчен преглед остава'
                if row[6] == 'FAIL':
                    note += ' — ' + row[7] + ' → CHECKS_BG.md'
            elif key == 'VECTORS':
                check = vectors[tuple(row[:3])]
                note = 'нов Python AST ' + check[5] + ' ' + check[6]
            elif key == 'DIMENSIONS':
                note = 'архив + Hz/V и dBm, Pint ' + dims[ref][1]
                if row[1] == 'PARTIAL':
                    note += ' → DIMENSION_REVIEW.md'
            elif key == 'BOUNDS' and row[3]:
                note = 'BOUNDS_BG.tsv → test/audit_vectors_test.dart'
            elif key in ['CALC', 'EQUATIONS'] and row[6] != 'PASS':
                note = 'F07/F08 → REVIEW_BG.md, ' + row[1 if key == 'EQUATIONS' else 2]
            assert note
            if key not in ['AUDIT_MATRIX', 'VECTORS', 'DIMENSIONS', 'SPECIAL', 'CONTROLS'] and note == routes.get(key):
                ref = 'по ID от посочените редове'
            if links and links[-1][2:] == [ref, note]:
                links[-1][1] = i
            else:
                links.append([i, i, ref, note])
        assert sum(b-a+1 for a,b,_,_ in links) == len(rows)-offset+1
        for a,b,ref,note in links:
            write([name, str(a) if a == b else f'{a}-{b}', ref, note])
