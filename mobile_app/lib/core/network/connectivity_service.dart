import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  ConnectivityService({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  static bool hasNetwork(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  Future<bool> checkOnline() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return hasNetwork(results);
    } catch (_) {
      // Fall back to true so test/desktop environments without platform
      // connectivity plugins still attempt network calls normally.
      return true;
    }
  }

  Stream<bool> get onStatusChanged {
    try {
      return _connectivity.onConnectivityChanged
          .map(hasNetwork)
          .distinct();
    } catch (_) {
      return const Stream<bool>.empty();
    }
  }
}
