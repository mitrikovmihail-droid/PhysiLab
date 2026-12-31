import 'package:flutter/services.dart';

/// Запис на файл чрез системния диалог на Android. Не иска разрешения и мрежа.
/// Връща false, ако потребителят се откаже.
Future<bool> saveFile(String name, String mime, Uint8List bytes) async =>
    await const MethodChannel('com.mitrikov.physilab/archive').invokeMethod<String>('save', {'name': name, 'mime': mime, 'bytes': bytes}) == 'ok';
