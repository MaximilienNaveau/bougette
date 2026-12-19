// Sync in the background, with the server, if any, and the member's
// devices nearby: right after each change made here (`syncSoon`), and
// every 30 seconds to get the changes made elsewhere, which nothing
// announces. Screens listen to `synced` to show what came in.

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'src/rust/api.dart';

/// Changes each time a sync brought something new: screens reload then.
final synced = ValueNotifier(0);

App? _app;
var _running = false;
var _again = false;

/// Syncs now, then every `every`, as long as the app runs.
void syncInBackground(App app, {Duration every = const Duration(seconds: 30)}) {
  _app = app;
  syncSoon();
  Timer.periodic(every, (_) => syncSoon());
}

/// Syncs as soon as possible: now, or right after the sync running, so a
/// change made meanwhile isn't left for the next round. Does nothing until
/// `syncInBackground` started (as in the widget tests).
Future<void> syncSoon() async {
  final app = _app;
  if (app == null) return;
  if (_running) {
    _again = true;
    return;
  }
  _running = true;
  try {
    do {
      _again = false;
      try {
        final summary = await app.syncNow();
        if (summary.received > 0) synced.value++;
      } catch (_) {
        // No network, no server and no device nearby: the next round
        // tries again.
      }
    } while (_again);
  } finally {
    _running = false;
  }
}
