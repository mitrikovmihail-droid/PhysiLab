import 'dart:convert';

import '../catalog/registry.dart';
import '../electronics/parts.dart';
import '../digital/board.dart';
import '../laboratory/lab_model.dart';
import 'calculation.dart';

/// Собствен формат. Не подава произволни ключове към хранилището.
class LabArchive {
  const LabArchive(this.circuits, this.favorites, this.settings, {this.boards = const [], this.calculations = const []});
  final List<Calculation> calculations;
  final List<Board> boards;
  final List<Map<String, dynamic>> circuits;
  final List<String> favorites;
  final Map<String, dynamic> settings;
  String encode() => jsonEncode({
    'format': 'PhysiLab',
    'version': calculations.isNotEmpty ? 3 : (boards.isEmpty ? 1 : 2),
    if (calculations.isNotEmpty) 'calculations': [for (final c in calculations) c.json()],
    if (boards.isNotEmpty || calculations.isNotEmpty) 'boards': [for (final b in boards) b.json()],
    'circuits': circuits,
    'favorites': favorites,
    'settings': settings,
  });

  static void _check(bool ok) {
    if (!ok) throw const FormatException('Invalid PhysiLab archive');
  }

  static LabArchive decode(String text) {
    _check(utf8.encode(text).length <= 4194304);
    final j = jsonDecode(text) as Map<String, dynamic>;
    _check(j['format'] == 'PhysiLab' && j['version'] is int && j['version'] >= 1 && j['version'] <= 3);
    final boards = <Board>[];
    if (j['version'] == 1) {
      _check(!j.containsKey('boards'));
    } else {
      final raw = j['boards'];
      _check(raw is List && raw.length <= 4096);
      for (final record in raw as List) {
        boards.add(Board.read(record));
      }
    }
    final calculations = <Calculation>[];
    if (j['version'] == 3) {
      final raw = j['calculations'];
      _check(raw is List && raw.isNotEmpty && raw.length <= 1000);
      for (final record in raw as List) {
        final c = Calculation.tryRead(record);
        _check(c != null);
        calculations.add(c!);
      }
    } else {
      _check(!j.containsKey('calculations'));
    }
    final favorites = (j['favorites'] as List).cast<String>().toList();
    _check(favorites.every((id) => Registry.byId(id) != null) && favorites.toSet().length == favorites.length);
    final circuits = (j['circuits'] as List).cast<Map<String, dynamic>>().toList();
    final ids = <String>{};
    for (final record in circuits) {
      final id = record['id'] as String;
      _check(id.isNotEmpty && ids.add(id) && (record['name'] as String).trim().isNotEmpty);
      final data = record['data'] as Map<String, dynamic>, net = data['sch'] as Map<String, dynamic>;
      _check(net['v'] == 1 && (net['parts'] as List).length <= 512 && (net['wires'] as List).length <= 2048);
      final partIds = <String>{};
      void point(List p) => _check(p.length == 2 && p.every((v) => v is int && v.abs() <= 100000));
      for (final part in net['parts'] as List) {
        final type = PartLib.all[part['type']];
        _check(type != null && partIds.add(part['id'] as String) && part['rot'] is int && part['rot'] >= 0 && part['rot'] <= 3);
        point(part['at'] as List);
        final params = part['p'] as Map;
        _check(params.values.every((v) => v is num && v.isFinite));
        for (final spec in type!.params) {
          final value = params[spec.key];
          if (value == null) continue;
          final raw = (value as num) / spec.scale;
          _check(raw >= spec.min - 1e-10 && raw <= spec.max + 1e-10);
          if (spec.integer || spec.toggle) _check(raw == raw.roundToDouble());
        }
      }
      var points = 0;
      for (final path in net['wires'] as List) {
        _check(path is List && path.length >= 2);
        for (final xy in path as List) {
          _check(++points <= 8192);
          point(xy as List);
        }
      }
      final scale = data['scale'];
      _check(scale is num && scale.isFinite && scale > 0 && scale <= 10);
      final lab = LabModel();
      try {
        lab.restore(data);
        final probes = (data['probes'] as List? ?? const []);
        _check(probes.length <= 4 && lab.probes.length == probes.length && lab.probes.every((p) => const {'I', 'U', 'i', 'φ'}.contains(p.kind)));
      } finally {
        lab.dispose();
      }
    }
    final settings = j['settings'] as Map<String, dynamic>;
    _check(const ['bg', 'en'].contains(settings['lang']) && settings.values.every((v) => v is String || v is bool || v is num && v.isFinite));
    return LabArchive(circuits, favorites, settings, boards: boards, calculations: calculations);
  }
}
