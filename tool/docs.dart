import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:physilab/catalog/entry.dart';
import 'package:physilab/catalog/registry.dart';
import 'package:physilab/catalog/sources.dart';
import 'package:physilab/electronics/circuit_sim.dart';
import 'package:physilab/electronics/parts.dart';

/// Създава каталозите в docs/ направо от регистъра на приложението, за да не
/// се разминава документацията с действително реализираното:
/// `flutter test tool/docs.dart`.
void main() => test('каталози', () {
  buildDocs().forEach((f, s) => File('docs/$f').writeAsStringSync(s));
});

const _note = '<!-- Файлът се генерира от регистъра: flutter test tool/docs.dart. Не се редактира ръчно. -->\n\n';

Set<String> _keys(String f) => (jsonDecode(File('test/fixtures/$f.json').readAsStringSync()) as Map).keys.cast<String>().toSet();
final _spice = _keys('spice'), _ref = _keys('reference');

String _cell(String s) => s.replaceAll('|', r'\|').replaceAll('\n', ' ');

/// Формулата във вида, който GitHub изчертава.
String _math(String? f) => f == null ? '' : '\$`${_cell(f.replaceAll(r'\t{', r'\text{').replaceAll('ƒ', 'f'))}`\$';

String _demos(Entry e) {
  final n = {
    'сцена': e.demos.whereType<SceneDemo>().length, //
    'пост. ток': e.demos.whereType<CircuitDemo>().where((d) => d.mode == SimMode.dc).length,
    'пром. ток': e.demos.whereType<CircuitDemo>().where((d) => d.mode == SimMode.ac).length,
    'преходен процес': e.demos.whereType<CircuitDemo>().where((d) => d.mode == SimMode.transient).length,
    'логическа схема': e.demos.whereType<LogicDemo>().length,
  };
  return [
    for (final x in n.entries)
      if (x.value > 0) x.value == 1 ? x.key : '${x.key} ×${x.value}',
  ].join(', ');
}

String _checks(Entry e) => [
  if (_ref.any((k) => k.startsWith('${e.id}/'))) 'П',
  if (_spice.any((k) => RegExp('^${RegExp.escape(e.id)}_\\d+\$').hasMatch(k))) 'S',
  if (e.demos.any((d) => d is LogicDemo)) 'Л',
  'Ф',
].join(' ');

String _section(Iterable<Cat> cats) {
  final b = StringBuffer();
  for (final c in cats) {
    final l = Registry.all.where((e) => e.cat == c).toList();
    if (l.isEmpty) continue;
    b.write(
      '\n## ${c.name_.bg} (${l.length})\n\n| № | Модел | Ниво | Водеща формула | Условия и ограничения | Демонстрации | Проверка | Източници |\n|---|---|---|---|---|---|---|---|\n',
    );
    for (final (i, e) in l.indexed) {
      b.write(
        '| ${i + 1} | **${_cell(e.name.bg)}**<br>`${e.id}` | ${e.level.name_.bg} | ${_math(e.formula)} | '
        '${_cell([e.cond.bg, if (e.limits != null) e.limits!.bg].join(' '))} | ${_demos(e)} | ${_checks(e)} | '
        '${e.src.map((s) => '`$s`').join(' ')} |\n',
      );
    }
  }
  return b.toString();
}

const _legend = '''
Означения в колоната „Проверка“:

- **Ф** – автоматичен тест: всяка формула се пресмята независимо от числата, които показва, при начални, крайни и случайни стойности на параметрите.
- **П** – стойностите съвпадат с независимо написан еталон на Python/SciPy (`tool/reference/reference.py`).
- **S** – поне една от схемите съвпада с решението на ngspice.
- **Л** – таблицата на истинност или последователността от състояния се проверява с тест.

Кодовете в „Източници“ са обяснени в [SCIENTIFIC_SOURCES.md](SCIENTIFIC_SOURCES.md).
''';

Map<String, String> buildDocs() {
  final st = Registry.stats();
  final law = Cat.values.where((c) => c.section == Section.laws), other = Cat.values.where((c) => c.section != Section.laws);
  final parts = StringBuffer();
  for (final g in PartGroup.values) {
    final l = PartLib.all.values.where((p) => p.group == g).toList();
    parts.write(
      '\n### ${_groupName[g]} (${l.length})\n\n| Компонент | Модел в ядрото | Параметри (по подразбиране; обхват) | Изводи |\n|---|---|---|---|\n',
    );
    for (final p in l) {
      final ps = p.params.map((s) => '${s.name.bg} `${s.key}` = ${_n(s.def)} ${s.unit} (${_n(s.min)}…${_n(s.max)})').join('<br>');
      parts.write('| ${p.name.bg} (`${p.id}`) | `${p.model.runtimeType}` | ${_cell(ps)} | ${p.pins.map((q) => q.name).join(', ')} |\n');
    }
  }
  final used = <String, Set<String>>{};
  for (final e in Registry.all) {
    for (final s in e.src) {
      (used[s.split(':').first] ??= {}).add(e.id);
    }
  }
  return {
    'PHYSICS_CATALOG.md':
        '$_note# Каталог на физичните закони и модели\n\nРеализирани: **${st['section_laws']}** записа в ${law.length} области. Всеки има поне една интерактивна симулация.\n\n$_legend${_section(law)}',
    'ELECTRONICS_CATALOG.md':
        '$_note# Каталог: електротехника, електроника, цифрови схеми, телекомуникации\n\n'
        '| Раздел | Записи |\n|---|---|\n'
        '${[for (final s in Section.values.skip(1)) '| ${s.name_.bg} | ${st['section_${s.name}']} |\n'].join()}\n'
        'Готови схеми: **${st['circuits']}** аналогови (от тях ${st['circuits_dc']} за постоянен ток) и **${st['logic']}** логически.\n\n'
        '$_legend${_section(other)}\n'
        '## Компоненти във виртуалната лаборатория (${PartLib.all.length})\n\n'
        'Едни и същи модели обслужват готовите схеми и лабораторията. Уравненията са описани в [MATHEMATICAL_MODELS.md](MATHEMATICAL_MODELS.md).\n$parts',
    'SCIENTIFIC_SOURCES.md':
        '$_note$_sourcesIntro\n| Код | Източник | Използван в |\n|---|---|---|\n'
        '${[for (final s in sources.entries) '| `${s.key}` | ${_cell(s.value)} | ${(used[s.key]?.length ?? 0) == 0 ? 'константи и единици' : '${used[s.key]!.length} записа'} |\n'].join()}',
  };
}

String _n(double v) {
  if (v == v.roundToDouble() && v.abs() < 1e6) return '${v.round()}';
  final s = v.abs() >= 1e6 || v.abs() < 1e-3 ? v.toStringAsExponential() : '$v';
  return s.replaceAll('.', ',').replaceAll('e+', 'e');
}

const _groupName = {
  PartGroup.passive: 'Пасивни',
  PartGroup.semiconductor: 'Полупроводникови',
  PartGroup.supply: 'Захранване',
  PartGroup.protection: 'Комутация и защита',
  PartGroup.electromech: 'Електромеханични',
  PartGroup.analog: 'Аналогови интегрални схеми',
  PartGroup.meter: 'Измервателни',
};

const _sourcesIntro = '''
> При разработката на 2.0 съответствията между новите модели, източниците за физичните принципи и контролните задачи се водят в [дневника](PHYSILAB_2.md). Не приемайте илюстративните параметри за измервания на промишлени устройства.

# Научни източници

## Какво означава цитирането тук

- Записът `up1:5` означава глава 5 от източника `up1`. Посочената книга е мястото, където читателят може да намери закона и извода му.
- Текстовете, рисунките и обясненията в приложението са написани специално за PhysiLab. От източниците не са копирани текст, задачи или изображения.
- **Цитатите са подготвени по памет на библиографските данни, без да са отваряни самите книги.** Преди използване в дипломна работа страниците и изданията трябва да се проверят на място. Номерата на главите от OpenStax са проверени автоматично само за допустим диапазон.
- Верността на изчисленията не се опира на цитатите, а на тестовете: сверка с ngspice, независим еталон на SciPy и аналитични решения (вж. [TESTING.md](TESTING.md)).

## Константи

Физичните константи и неопределеностите им съвпадат с таблицата CODATA 2022, вградена в библиотеката SciPy 1.18 (`scipy.constants`). Производните константи (σ, R, F, Φ₀ …) се изчисляват от дефиниращите константи на SI. Астрономичните стойности следват резолюциите на IAU от 2012 и 2015 г.

## Списък
''';
