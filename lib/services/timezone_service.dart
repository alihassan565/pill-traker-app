import 'package:logging/logging.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Service for initializing timezone data for notifications
class TimezoneService {
  static final Logger _logger = Logger('TimezoneService');
  static bool _initialized = false;
  
  /// Initialize timezone database
  static Future<void> init() async {
    if (_initialized) return;
    
    try {
      tz.initializeTimeZones();
      // Set local timezone - using Asia/Karachi for this app
      tz.setLocalLocation(tz.getLocation('Asia/Karachi'));
      _initialized = true;
    } catch (e) {
      _logger.severe('Error initializing timezone: $e');
      // Fallback to UTC if specific timezone initialization fails
      try {
        tz.setLocalLocation(tz.getLocation('UTC'));
      } catch (_) {}
      _initialized = true;
    }
  }
}
