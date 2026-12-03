import 'package:flutter/widgets.dart';

import 'store.dart';

/// Accumulates active practice time only while the screen is in the foreground,
/// and saves the attempt whenever the app is backgrounded.
mixin ActiveTimer<T extends StatefulWidget> on State<T>, WidgetsBindingObserver {
  final _watch = Stopwatch();

  Attempt get timedAttempt;
  AppStore get timerStore;

  int get liveActiveMs => timedAttempt.activeMs + _watch.elapsedMilliseconds;

  void startTimer() {
    WidgetsBinding.instance.addObserver(this);
    if (!timedAttempt.isSubmitted) _watch.start();
  }

  /// Moves elapsed time into the attempt. Call before saving.
  void flushTimer() {
    timedAttempt.activeMs += _watch.elapsedMilliseconds;
    _watch.reset();
  }

  void stopTimer() {
    flushTimer();
    _watch.stop();
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (timedAttempt.isSubmitted) return;
    if (state == AppLifecycleState.resumed) {
      _watch.start();
    } else {
      _watch.stop();
      flushTimer();
      timerStore.save(timedAttempt);
    }
  }
}
