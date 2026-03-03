import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  final Connectivity _connectivity = Connectivity();
  final StreamController<bool> _connectionChangeController = StreamController<bool>.broadcast();

  // Initial state is assumed true until checked, or strictly checked
  bool _hasConnection = true;

  Stream<bool> get connectionChange => _connectionChangeController.stream;

  ConnectivityService() {
    _connectivity.onConnectivityChanged.listen(_connectionChange);
    checkConnection();
  }

  Future<bool> checkConnection() async {
    final result = await _connectivity.checkConnectivity();
    _checkStatus(result);
    return _hasConnection;
  }

  void _connectionChange(List<ConnectivityResult> result) {
    _checkStatus(result);
  }

  void _checkStatus(List<ConnectivityResult> result) {
    bool previousConnection = _hasConnection;
    
    // Check if at least one interface is connected
    _hasConnection = result.any((r) => r != ConnectivityResult.none);

    // Only broadcast if status changed
    if (previousConnection != _hasConnection) {
      _connectionChangeController.add(_hasConnection);
    }
  }

  void dispose() {
    _connectionChangeController.close();
  }
}
