import 'dart:convert';
import 'dart:typed_data';

import '../core/tx.dart';

/// CSV по RFC 4180 с UTF-8 BOM. При български език десетичният знак е
/// запетая, а разделителят – точка и запетая, както очакват таблиците.
String csvText(List<List<Object?>> rows) {
  final sep = Lang.bg ? ';' : ',';
  String cell(Object? v) {
    var s = switch (v) {
      null => '',
      final double d => Lang.bg ? '$d'.replaceAll('.', ',') : '$d',
      _ => '$v',
    };
    // Текст, започващ като формула, не бива да се изпълни в таблица.
    if (v is String && s.isNotEmpty && '=+-@'.contains(s[0])) s = "'$s";
    return s.contains(sep) || s.contains(RegExp('["\n\r]')) ? '"${s.replaceAll('"', '""')}"' : s;
  }

  return [for (final r in rows) r.map(cell).join(sep)].join('\r\n');
}

Uint8List csvBytes(List<List<Object?>> rows) => Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(csvText(rows))]);
