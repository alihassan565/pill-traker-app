import '../models/medicine.dart';

class DailyStats {
  final DateTime date;
  final int total;
  final int taken;
  final int missed;
  final double adherence;

  DailyStats({
    required this.date,
    required this.total,
    required this.taken,
    required this.missed,
  }) : adherence = total > 0 ? (taken / total) * 100 : 0.0;
}

class SummaryStats {
  final int total;
  final int taken;
  final int missed;
  final double adherence;
  final int currentStreak;
  final int longestStreak;
  final String mostMissedTime;

  SummaryStats({
    required this.total,
    required this.taken,
    required this.missed,
    required this.currentStreak,
    required this.longestStreak,
    required this.mostMissedTime,
  }) : adherence = total > 0 ? (taken / total) * 100 : 0.0;
}

class ReportUtils {
  /// Groups records by day for the last 7 days (rolling window) for Weekly View.
  /// ensuring every day in the range [start, end] has an entry, even if 0 records.
  static Map<DateTime, DailyStats> groupRecordsByDay(
    List<MedicineRecord> records,
    DateTime start,
    DateTime end,
  ) {
    final Map<DateTime, DailyStats> statsMap = {};
    
    // Normalize range to dates only
    final startDate = DateTime(start.year, start.month, start.day);
    final endDate = DateTime(end.year, end.month, end.day);
    
    // Pre-fill all days in range
    for (int i = 0; i <= endDate.difference(startDate).inDays; i++) {
        final date = startDate.add(Duration(days: i));
        statsMap[date] = DailyStats(date: date, total: 0, taken: 0, missed: 0);
    }

    // Bucket records
    final Map<DateTime, List<MedicineRecord>> dailyRecords = {};
    for (final record in records) {
      final date = DateTime(record.scheduledTime.year, record.scheduledTime.month, record.scheduledTime.day);
      if (date.isAfter(endDate) || date.isBefore(startDate)) continue;
      
      dailyRecords.putIfAbsent(date, () => []).add(record);
    }

    // Compute stats
    dailyRecords.forEach((date, dayRecords) {
        final total = dayRecords.length;
        final taken = dayRecords.where((r) => r.isTaken).length;
        final missed = dayRecords.where((r) => r.isMissed).length;
        
        // Only overwrite if we actually found records, though essentially we are updating the existing entry
        statsMap[date] = DailyStats(
            date: date,
            total: total,
            taken: taken,
            missed: missed,
        );
    });

    return statsMap;
  }

  /// Aggregates records into a single summary for Monthly View.
  static SummaryStats aggregateRecords(List<MedicineRecord> records) {
    if (records.isEmpty) {
      return SummaryStats(
        total: 0,
        taken: 0,
        missed: 0,
        currentStreak: 0,
        longestStreak: 0,
        mostMissedTime: 'None',
      );
    }

    final total = records.length;
    final taken = records.where((r) => r.isTaken).length;
    final missed = records.where((r) => r.isMissed).length;
    
    return SummaryStats(
      total: total,
      taken: taken,
      missed: missed,
      currentStreak: _calculateCurrentStreak(records),
      longestStreak: _calculateLongestStreak(records),
      mostMissedTime: _getMostMissedTime(records),
    );
  }

  static int _calculateCurrentStreak(List<MedicineRecord> records) {
    final sortedRecords = records.where((r) => r.isTaken).toList()
      ..sort((a, b) => b.takenAt!.compareTo(a.takenAt!)); // Descending by taken time

    if (sortedRecords.isEmpty) return 0;

    int streak = 1;
    // Normalize to date to count daily streaks, assuming multiple meds per day count as "participating" in the streak
    // But typically streak is "days in a row with FULL adherence" or "days in a row with ANY medicine".
    // MedicineDetails logic was: consecutive days with >0 taken meds. Let's stick to that logic to allow existing tests to pass.
    
    DateTime currentDate = sortedRecords[0].takenAt!;
    currentDate = DateTime(currentDate.year, currentDate.month, currentDate.day);

    for (int i = 1; i < sortedRecords.length; i++) {
      // Logic copied from ReportsScreen to maintain consistency
      final recordDate = DateTime(
        sortedRecords[i].takenAt!.year,
        sortedRecords[i].takenAt!.month,
        sortedRecords[i].takenAt!.day,
      );

      final difference = currentDate.difference(recordDate).inDays;
      if (difference == 0) continue; // Same day, ignore
      
      if (difference == 1) {
        streak++;
        currentDate = recordDate;
      } else {
        break;
      }
    }

    return streak;
  }

  static int _calculateLongestStreak(List<MedicineRecord> records) {
    final sortedRecords = records.where((r) => r.isTaken).toList()
      ..sort((a, b) => a.takenAt!.compareTo(b.takenAt!)); // Ascending

    if (sortedRecords.isEmpty) return 0;

    int longestStreak = 1;
    int currentStreak = 1;
    
    DateTime prevDate = DateTime(
        sortedRecords[0].takenAt!.year,
        sortedRecords[0].takenAt!.month,
        sortedRecords[0].takenAt!.day,
    );

    for (int i = 1; i < sortedRecords.length; i++) {
        final currentDate = DateTime(
            sortedRecords[i].takenAt!.year,
            sortedRecords[i].takenAt!.month,
            sortedRecords[i].takenAt!.day,
        );
        
        final diff = currentDate.difference(prevDate).inDays;
        
        if (diff == 0) continue; // Same day

        if (diff == 1) {
            currentStreak++;
            if (currentStreak > longestStreak) longestStreak = currentStreak;
        } else {
            currentStreak = 1;
        }
        prevDate = currentDate;
    }

    return longestStreak;
  }

  static String _getMostMissedTime(List<MedicineRecord> records) {
    final missedRecords = records.where((r) => r.isMissed).toList();
    if (missedRecords.isEmpty) return 'None';

    final timeCounts = <String, int>{};
    for (final record in missedRecords) {
      final timeKey = '${record.scheduledTime.hour.toString().padLeft(2, '0')}:${record.scheduledTime.minute.toString().padLeft(2, '0')}';
      timeCounts[timeKey] = (timeCounts[timeKey] ?? 0) + 1;
    }

    if (timeCounts.isEmpty) return 'None';

    final mostMissedTime = timeCounts.entries.reduce((a, b) => a.value > b.value ? a : b).key;
    return mostMissedTime;
  }
}
