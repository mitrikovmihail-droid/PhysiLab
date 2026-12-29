import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Единен часовник на демонстрацията. Анимацията, формулите и показанията
/// са функции на [time], затова пауза, стъпка назад/напред, повторение и
/// промяна на скоростта винаги действат едновременно на всички тях.
class DemoController extends ChangeNotifier {
  double _t = 0;
  bool _playing = false;
  double speed = 1;
  List<double> _cues = const [0];

  /// Край на еднократна демонстрация; безкрайност за непрекъснатите.
  double _end = double.infinity;
  bool loop = false;

  double get time => _t;
  bool get playing => _playing;
  double get end => _end;
  List<double> get cues => _cues;
  bool get started => _t > 0 || _playing;
  bool get finished => _t >= _end;

  /// Брой вече показани стъпки.
  int get visibleSteps => started ? _cues.where((c) => c <= _t + 1e-9).length : 0;

  /// Нова подредба на стъпките (напр. след смяна на параметър). Мястото в
  /// обяснението се запазва: същата стъпка, същата част от нея.
  void setTimeline(List<double> cues, double end) {
    final k = visibleSteps - 1;
    var t = _t;
    if (k >= 0 && _cues.isNotEmpty && cues.isNotEmpty) {
      final a = _cues[k], b = k + 1 < _cues.length ? _cues[k + 1] : a + 3;
      final f = ((_t - a) / math.max(b - a, 1e-6)).clamp(0.0, 1.0);
      if (k >= cues.length - 1) {
        t = _end.isFinite && end.isFinite ? cues.last + (end - cues.last) * f : math.max(_t, cues.last);
      } else {
        t = cues[k] + (cues[k + 1] - cues[k]) * f;
      }
    }
    _cues = cues.isEmpty ? const [0] : cues;
    _end = end;
    _t = math.min(t, end);
    notifyListeners();
  }

  void tick(double dt) {
    if (!_playing) return;
    _t += dt * speed;
    if (_t >= _end) {
      if (loop) {
        _t = 0;
      } else {
        _t = _end;
        _playing = false;
      }
    }
    notifyListeners();
  }

  void play() {
    if (finished) _t = 0;
    _playing = true;
    notifyListeners();
  }

  void pause() {
    _playing = false;
    notifyListeners();
  }

  void toggle() => _playing ? pause() : play();

  void restart() {
    _t = 0;
    _playing = true;
    notifyListeners();
  }

  void reset() {
    _t = 0;
    _playing = false;
    notifyListeners();
  }

  void seek(double t) {
    _t = t.clamp(0, _end);
    notifyListeners();
  }

  void next() {
    final n = _cues.where((c) => c > _t + 1e-6);
    seek(n.isEmpty ? (_end.isFinite ? _end : _t) : n.first + 1e-6);
  }

  void previous() {
    final k = visibleSteps - 1;
    seek(k <= 0 ? 1e-6 : _cues[k - 1] + 1e-6);
  }

  void showAll() => seek(_end.isFinite ? _end : math.max(_t, _cues.last + 1e-6));

  void setSpeed(double s) {
    speed = s;
    notifyListeners();
  }
}
