import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../core/tx.dart';
import '../digital/board.dart';
import '../storage/calculation.dart';
import '../storage/store.dart';
import '../storage/archive.dart';
import '../visualizations/pen.dart' show RenderQuality;

enum GraphicsProfile {
  low(Tx('Ниско', 'Low')),
  medium(Tx('Средно', 'Medium')),
  high(Tx('Високо', 'High')),
  max(Tx('Максимално', 'Maximum')),
  auto(Tx('Автоматично', 'Automatic'));

  const GraphicsProfile(this.label);
  final Tx label;
}

/// Настройки, любими, последно разглеждани и запазени параметри.
class AppState extends ChangeNotifier {
  AppState(this.store) {
    final m = _read('settings');
    if (m is Map) _load(m.cast<String, dynamic>());
    Lang.current = lang;
    _fav.addAll(_strings('favorites'));
    _recent.addAll(_strings('recent'));
    // Довършва връщането след импорт, прекъснат от отказ или затваряне.
    if (_journal != null) _serialize(() async {}).ignore();
  }

  final Store store;

  // ── Дневник на импорта ──
  //
  // Докато той съществува, меродавни са старите стойности в него: четенето ги
  // връща направо, а следващият запис първо ги възстановява. Изтриването му
  // потвърждава импорта, затова частичен импорт никога не се вижда.

  static const _journalKey = 'import/journal';
  Map<String, Object?>? get _journal {
    final j = store.read(_journalKey);
    return j is Map ? j.cast<String, Object?>() : null;
  }

  Object? _read(String key) {
    final j = _journal;
    return j != null && j.containsKey(key) ? j[key] : store.read(key);
  }

  Future<void> _recover() async {
    final j = _journal;
    if (j == null) return;
    for (final e in j.entries) {
      await store.write(e.key, e.value);
    }
    await store.write(_journalKey, null);
  }

  /// Запис на малък ключ. При незавършен импорт изчаква реда си.
  void _put(String key, Object Function() value) {
    if (_journal == null) {
      store.write(key, value());
    } else {
      _serialize(() => store.write(key, value()));
    }
  }

  String lang = 'bg';
  bool dark = true;
  double textScale = 1;
  double formulaScale = 1;
  GraphicsProfile profile = GraphicsProfile.auto;
  double speed = 1;
  int maxFps = 60;
  double particles = 1;
  bool glow = true;
  bool reducedLoad = false;
  bool batterySaver = false;
  bool reducedMotion = false;

  /// Калкулатор: брой десетични знаци (−1 – автоматично) и научен запис.
  int calcDecimals = -1;
  bool calcScientific = false;

  final List<String> _fav = [], _recent = [];
  List<String> get favorites => List.unmodifiable(_fav);
  List<String> get recent => List.unmodifiable(_recent);

  /// Ниво, избрано от автоматичния профил според измереното време за кадър.
  int _autoLevel = 2;

  List<String> _strings(String k) {
    final v = _read(k);
    return v is List ? v.whereType<String>().toList() : [];
  }

  static double _num(Object? v, double def, double lo, double hi) => v is num ? v.toDouble().clamp(lo, hi) : def;

  void _load(Map<String, dynamic> m) {
    lang = m['lang'] == 'en' ? 'en' : 'bg';
    dark = m['dark'] is bool ? m['dark'] as bool : true;
    textScale = _num(m['textScale'], 1, .8, 1.6);
    formulaScale = _num(m['formulaScale'], 1, .8, 1.8);
    profile = GraphicsProfile.values.asNameMap()[m['profile']] ?? GraphicsProfile.auto;
    speed = _num(m['speed'], 1, .25, 3);
    maxFps = _num(m['maxFps'], 60, 15, 120).round();
    particles = _num(m['particles'], 1, .2, 2);
    glow = m['glow'] != false;
    reducedLoad = m['reducedLoad'] == true;
    batterySaver = m['batterySaver'] == true;
    reducedMotion = m['reducedMotion'] == true;
    calcDecimals = _num(m['calcDecimals'], -1, -1, 10).round();
    calcScientific = m['calcScientific'] == true;
  }

  Map<String, Object> toJson() => {
    'lang': lang, 'dark': dark, 'textScale': textScale, 'formulaScale': formulaScale, //
    'profile': profile.name, 'speed': speed, 'maxFps': maxFps, 'particles': particles,
    'glow': glow, 'reducedLoad': reducedLoad, 'batterySaver': batterySaver, 'reducedMotion': reducedMotion,
    'calcDecimals': calcDecimals, 'calcScientific': calcScientific,
  };

  void update(void Function(AppState s) f) {
    f(this);
    Lang.current = lang;
    _put('settings', toJson);
    notifyListeners();
  }

  void resetSettings() => update((s) => s._load(const {}));

  int get _level {
    final base = profile == GraphicsProfile.auto ? _autoLevel : profile.index;
    if (reducedLoad) return 0;
    return batterySaver && base > 1 ? 1 : base;
  }

  /// Качеството засяга само украсата – никога стойностите или маркерите.
  RenderQuality get quality => RenderQuality(level: _level, glow: glow && _level > 0, particles: particles * const [.4, .7, 1.0, 1.5][_level]);

  int get effectiveFps => batterySaver ? 30 : (reducedLoad ? maxFps.clamp(15, 30) : maxFps);

  bool isFavorite(String id) => _fav.contains(id);
  void toggleFavorite(String id) {
    _fav.contains(id) ? _fav.remove(id) : _fav.insert(0, id);
    _put('favorites', () => _fav);
    notifyListeners();
  }

  void visited(String id) {
    _recent
      ..remove(id)
      ..insert(0, id);
    if (_recent.length > 20) _recent.removeLast();
    store.write('recent', _recent);
    notifyListeners();
  }

  void clearRecent() {
    _recent.clear();
    store.write('recent', _recent);
    notifyListeners();
  }

  /// Запазени параметри на експеримент (по запис и демонстрация).
  // Преди поправката два стари модела пазят ъглите в градуси, а не в
  // радиани. Мигрираме само при четене на стария запис; маркерът се
  // записва атомарно заедно с новите стойности и не достига до модела.
  static const _legacyAngleParams = {'me.servo/0': 'θ_0', 'cp.varcap/0': 'φ'};
  static const _angleSchema = '__anglesRadiansV1';

  Map<String, double> savedParams(String key) {
    final v = store.read('params/$key');
    final result = v is Map
        ? {
            for (final e in v.entries)
              if (e.value is num) '${e.key}': (e.value as num).toDouble(),
          }
        : <String, double>{};
    final angle = _legacyAngleParams[key], marker = result.remove(_angleSchema);
    if (angle != null && marker != 1 && result.containsKey(angle)) {
      result[angle] = result[angle]! * math.pi / 180;
    }
    return result;
  }

  void saveParams(String key, Map<String, double>? p) =>
      store.write('params/$key', p != null && _legacyAngleParams.containsKey(key) ? {...p, _angleSchema: 1} : p);

  // ── Схеми от лабораторията ──

  /// Запазени схеми, най-новата първа: {id, name, at, data}.
  List<Map<String, dynamic>> get circuits {
    final v = _read('circuits');
    return v is List
        ? [
            for (final e in v)
              if (e is Map && e['id'] is String && e['name'] is String && e['data'] is Map) e.cast<String, dynamic>(),
          ]
        : [];
  }

  // Последователни операции върху списъка, за да не се загуби
  // едновременен запис. Отказът на една не блокира повторния опит.
  Future<void> _pending = Future.value();
  Future<T> _serialize<T>(Future<T> Function() action) {
    final result = _pending.then((_) async {
      await _recover();
      return action();
    });
    _pending = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  bool get temporary => store is MemoryStore;
  Future<String> saveCircuit(String name, Map<String, Object> data, {String? id}) => _serialize(() async {
    final now = DateTime.now();
    final k = id ?? 'c${now.microsecondsSinceEpoch}';
    await store.write('circuits', [
      {'id': k, 'name': name, 'at': now.toIso8601String(), 'data': data},
      ...circuits.where((e) => e['id'] != k),
    ]);
    notifyListeners();
    return k;
  });

  Future<void> deleteCircuit(String id) => _serialize(() async {
    await store.write('circuits', circuits.where((e) => e['id'] != id).toList());
    notifyListeners();
  });

  // ── История на калкулатора ──

  static const calculationLimit = 10;
  static const _calcKey = 'calc/history';

  /// Последните завършени изчисления, най-новото първо.
  List<Calculation> get calculations {
    final v = _read(_calcKey);
    return v is List ? [for (final e in v) ?Calculation.tryRead(e)] : const [];
  }

  Future<void> addCalculation(Calculation c) => _serialize(() async {
    final old = calculations;
    if (old.isNotEmpty && old.first.same(c)) return;
    await store.write(_calcKey, [
      for (final e in [c, ...old].take(calculationLimit)) e.json(),
    ]);
    notifyListeners();
  });

  Future<void> clearCalculations() => _serialize(() async {
    await store.write(_calcKey, null);
    notifyListeners();
  });

  static const _boardsKey = 'logic/boards';
  List<Object?> get _savedBoards {
    final raw = _read(_boardsKey);
    if (raw == null) return [];
    if (raw is! List) throw const FormatException('logic/boards');
    return List<Object?>.of(raw);
  }

  List<Board> get boards => _savedBoards.map(Board.read).toList();
  int get boardCount => _savedBoards.length;
  Board boardAt(int index) => Board.read(_savedBoards[index]);

  Future<int> saveBoard(Board board) => _serialize(() async {
    final next = _savedBoards..add(board.json());
    await store.write(_boardsKey, next);
    notifyListeners();
    return next.length;
  });

  Future<String> exportArchive() => _serialize(() async {
    final text = LabArchive(circuits, favorites, toJson(), boards: boards, calculations: calculations).encode();
    LabArchive.decode(text);
    return text;
  });

  // При съвпадащ ID пазим локалната схема и импортираме отделно копие.
  Future<void> importArchive(String text) => _serialize(() async {
    final backup = LabArchive.decode(text);
    final merged = circuits;
    final used = merged.map((c) => c['id']).toSet();
    for (final item in backup.circuits) {
      var id = item['id'] as String;
      while (!used.add(id)) {
        id = '${id}_copy';
      }
      merged.add({...item, 'id': id});
    }
    final fav = {..._fav, ...backup.favorites}.toList();
    final changes = <String, Object>{
      'circuits': merged,
      if (backup.boards.isNotEmpty) _boardsKey: [..._savedBoards, for (final b in backup.boards) b.json()],
      if (backup.calculations.isNotEmpty)
        _calcKey: [
          for (final c in ([
            ...calculations,
            ...backup.calculations.where((c) => !calculations.any(c.same)),
          ]..sort((a, b) => b.at.compareTo(a.at))).take(calculationLimit))
            c.json(),
        ],
      'favorites': fav,
      'settings': backup.settings,
    };
    await store.write(_journalKey, {for (final k in changes.keys) k: store.read(k)});
    try {
      for (final e in changes.entries) {
        await store.write(e.key, e.value);
      }
      await store.write(_journalKey, null);
    } catch (_) {
      // Ако и връщането откаже, дневникът остава и пази старите данни.
      try {
        await _recover();
      } catch (_) {}
      rethrow;
    }
    // Любима, променена по време на импорта, се запазва.
    final now = {..._fav, ...backup.favorites}.toList();
    _fav
      ..clear()
      ..addAll(now);
    _load(backup.settings);
    Lang.current = lang;
    notifyListeners();
  });

  // ── Автоматичен графичен профил ──

  final List<double> _frames = [];
  void watchFrames() => SchedulerBinding.instance.addTimingsCallback(_timings);

  void _timings(List<FrameTiming> l) {
    if (profile != GraphicsProfile.auto) return;
    for (final f in l) {
      _frames.add(f.totalSpan.inMicroseconds / 1000 - f.vsyncOverhead.inMicroseconds / 1000);
    }
    if (_frames.length < 90) return;
    _frames.sort();
    final p80 = _frames[(_frames.length * .8).floor()];
    _frames.clear();
    final next = p80 > 22 ? _autoLevel - 1 : (p80 < 9 ? _autoLevel + 1 : _autoLevel);
    final v = next.clamp(0, 2);
    if (v != _autoLevel) {
      _autoLevel = v;
      notifyListeners();
    }
  }

  static AppState of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static AppState read(BuildContext c) => c.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);
}
