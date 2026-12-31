#!/usr/bin/env python3
"""Матрица на 678-те предложения за PhysiLab 3.1.0.

  tool/matrix.py            проверява матрицата и обновява броячите в PROGRESS.md
  tool/matrix.py set FILE   прилага редове „номера<TAB>поле=стойност<TAB>…“
Номерата са „54“, „1-5“ или „1,3,7-9“. Заглавията идват само от анекса.
"""
import collections, csv, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
DIR = ROOT / 'docs/physilab-3.1'
PATH = DIR / 'MATRIX.tsv'
STATUS = ['IMPLEMENTED_VERIFIED', 'ALREADY_EXISTS_VERIFIED', 'PARTIAL', 'BLOCKED', 'NOT_APPLICABLE', 'NOT_STARTED']
FLAGS = ['calc', 'lab', 'experiment']  # yes / no / todo
FIELDS = ['id', 'review', 'group', 'title', 'status', 'model', 'path', *FLAGS, 'limits', 'next']
GROUPS = [('Закони', [(1, 111), (574, 577), (578, 675)]), ('Електротехника', [(112, 141)]), ('Електроника', [(142, 192)]),
          ('Компоненти', [(193, 325)]), ('Цифрова електроника', [(326, 446)]), ('Телекомуникации', [(447, 544), (676, 677)]),
          ('Виртуална лаборатория', [(545, 573), (678, 678)])]


def group(n):
    return next(g for g, spans in GROUPS if any(a <= n <= b for a, b in spans))


def annex():
    text = (DIR / 'SCIENCE_REVIEW_678.txt').read_text('utf-8')
    return [(int(m[1]), m[2].strip(), m[3]) for m in re.finditer(r'^\[(\d{3})\] (.*?) \| PDF стр\. [^|]*\| (\w+) ', text, re.M)]


def load():
    old = {}
    if PATH.exists():
        with PATH.open(encoding='utf-8', newline='') as f:
            old = {int(r['id']): r for r in csv.DictReader(f, delimiter='\t', quoting=csv.QUOTE_NONE)}
    rows = []
    for n, title, review in annex():
        r = {k: '' for k in FIELDS} | {'status': 'NOT_STARTED'} | {k: 'todo' for k in FLAGS} | old.get(n, {})
        r.update(id=f'{n:03}', title=title, review=review, group=group(n))
        rows.append(r)
    return rows


def numbers(spec):
    for part in spec.split(','):
        a, _, b = part.partition('-')
        yield from range(int(a), int(b or a) + 1)


def main():
    rows = load()
    by = {int(r['id']): r for r in rows}
    if len(sys.argv) == 3 and sys.argv[1] == 'set':
        for line in pathlib.Path(sys.argv[2]).read_text('utf-8').splitlines():
            if not line.strip() or line.startswith('#'):
                continue
            spec, *pairs = line.split('\t')
            for n in numbers(spec):
                for pair in pairs:
                    k, _, v = pair.partition('=')
                    assert k in FIELDS[4:], f'unknown field {k}'
                    by[n][k] = v
    assert len(rows) == 678 and sorted(by) == list(range(1, 679)), 'матрицата няма точно 678 уникални реда'
    entries = '\n'.join(p.read_text('utf-8') for p in (ROOT / 'lib').rglob('*.dart'))
    for r in rows:
        assert r['status'] in STATUS, r
        assert all(r[f] in ('yes', 'no', 'todo') for f in FLAGS), r
        if r['status'] in STATUS[:3]:
            assert r['model'], f"{r['id']}: липсва модел"
            for m in re.split(r'[ ,;]+', r['model']):
                assert f"'{m}'" in entries or m.split('.')[-1] in entries or m.split('.')[-1].upper() in entries, f"{r['id']}: няма {m}"
            for p in filter(None, re.split(r'[ ,;]+', r['path'])):
                assert (ROOT / p).exists(), f"{r['id']}: няма {p}"
        if r['status'] in ('PARTIAL', 'BLOCKED'):
            assert r['next'], f"{r['id']}: липсва какво остава"
    with PATH.open('w', encoding='utf-8', newline='') as f:
        w = csv.DictWriter(f, FIELDS, delimiter='\t', quoting=csv.QUOTE_NONE, quotechar=None, lineterminator='\n')
        w.writeheader()
        w.writerows(rows)
    names = [g for g, _ in GROUPS]
    table = ['| Група | ' + ' | '.join(STATUS) + ' | Общо |', '|---|' + '---:|' * (len(STATUS) + 1)]
    for g in names + [None]:
        c = collections.Counter(r['status'] for r in rows if g in (None, r['group']))
        table.append(f"| {g or '**Общо**'} | " + ' | '.join(str(c[s]) for s in STATUS) + f' | {sum(c.values())} |')
    yes = {f: sum(r[f] == 'yes' for r in rows) for f in FLAGS}
    table += ['', f"С калкулатор: {yes['calc']} · със свободна лаборатория: {yes['lab']} · с физичен опит: {yes['experiment']}"]
    p = DIR / 'PROGRESS.md'
    if p.exists():
        t = re.sub(r'(<!-- counts -->\n).*?(\n<!-- /counts -->)', lambda m: m[1] + '\n'.join(table) + m[2], p.read_text('utf-8'), flags=re.S)
        p.write_text(t, 'utf-8')
    print('\n'.join(table))


main()
