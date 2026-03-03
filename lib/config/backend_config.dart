import '../services/data_service.dart';
import '../services/firestore_service.dart';
import '../services/api_service.dart';

enum BackendType { firestore, api }

class BackendConfig {
  // Toggle this to switch backends
  static const BackendType activeBackend = BackendType.firestore;
  
  // API Base URL (Update this when deploying to your domain)
  static const String apiBaseUrl = 'http://localhost:3000';

  static DataService get dataService {
    switch (activeBackend) {
      case BackendType.api:
        return ApiService(baseUrl: apiBaseUrl);
      case BackendType.firestore:
        return FirestoreService();
    }
  }
}
