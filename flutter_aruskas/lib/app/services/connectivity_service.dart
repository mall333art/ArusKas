import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

class ConnectivityService {
  final Connectivity _connectivity = Connectivity();
  final ValueNotifier<bool> isOnline = ValueNotifier<bool>(false);
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  Future<void> init() async {
    final current = await _connectivity.checkConnectivity();
    isOnline.value = _hasNetwork(current);
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      isOnline.value = _hasNetwork(results);
    });
  }

  bool _hasNetwork(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  void dispose() {
    _subscription?.cancel();
    isOnline.dispose();
  }
}
