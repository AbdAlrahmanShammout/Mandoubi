import 'dart:async';

import 'package:injectable/injectable.dart';

/// Tells the interface when the server has rejected the stored session.
@lazySingleton
class SessionSignals {
  final StreamController<void> _revoked = StreamController<void>.broadcast();

  /// Fires after a protected request returns unauthenticated.
  Stream<void> get revoked => _revoked.stream;

  /// Marks the current session as ended.
  void revoke() {
    if (!_revoked.isClosed) {
      _revoked.add(null);
    }
  }
}
