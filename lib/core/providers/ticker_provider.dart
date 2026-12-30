import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Refreshes relative event intervals at least once per minute while foreground
/// (PRD §4.2). Paused automatically when the app is backgrounded.
class IntervalTicker extends ChangeNotifier with WidgetsBindingObserver {
  IntervalTicker() {
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  Timer? _timer;
  int tick = 0;

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      tick++;
      notifyListeners();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _start();
    } else {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
    }
}

final intervalTickerProvider =
    ChangeNotifierProvider<IntervalTicker>((ref) => IntervalTicker());
