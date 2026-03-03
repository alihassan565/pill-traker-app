import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/medicine_provider.dart';
import '../providers/auth_provider.dart';
import '../models/medicine.dart';
import '../utils/report_utils.dart';
import 'package:intl/intl.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  // true = Monthly (Aggregated), false = Weekly (Daily Resolution)
  bool _isMonthly = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
      ),
      body: Column(
        children: [
          // Time period selector (Toggle)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: () => setState(() => _isMonthly = true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isMonthly ? Theme.of(context).colorScheme.primary : Colors.grey[300],
                    foregroundColor: _isMonthly ? Colors.white : Colors.black87,
                  ),
                  child: const Text('Monthly'),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: () => setState(() => _isMonthly = false),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: !_isMonthly ? Theme.of(context).colorScheme.primary : Colors.grey[300],
                    foregroundColor: !_isMonthly ? Colors.white : Colors.black87,
                  ),
                  child: const Text('Weekly'),
                ),
              ],
            ),
          ),
          
          Expanded(
            child: Consumer2<MedicineProvider, AuthProvider>(
              builder: (context, medicineProvider, authProvider, _) {
                if (authProvider.firebaseUser == null) {
                  return const Center(child: Text('Please log in'));
                }

                return FutureBuilder<List<MedicineRecord>>(
                  future: _isMonthly
                      ? medicineProvider.getMonthlyRecords(authProvider.firebaseUser!.uid)
                      : medicineProvider.getWeeklyRecords(authProvider.firebaseUser!.uid),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return Center(child: Text('Error: ${snapshot.error}'));
                    }

                    final records = snapshot.data ?? [];
                    // Even if records is empty, we act based on view type
                    
                    if (_isMonthly) {
                         return _buildMonthlyView(records);
                    } else {
                         return _buildWeeklyView(records);
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- Monthly View (Aggregated) ---
  Widget _buildMonthlyView(List<MedicineRecord> records) {
    if (records.isEmpty) {
        return const Center(child: Text('No data for the last 30 days'));
    }

    final stats = ReportUtils.aggregateRecords(records);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          // 1. Top Level Cards
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Adherence',
                  '${stats.adherence.toStringAsFixed(1)}%',
                  Icons.check_circle,
                  Colors.green,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatCard(
                  'Taken',
                  stats.taken.toString(),
                  Icons.done,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatCard(
                  'Missed',
                  stats.missed.toString(),
                  Icons.close,
                  Colors.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          // 2. Aggregated Charts
          const Text('Performance Overview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          SizedBox(
            height: 250,
            child: PieChart(
              PieChartData(
                sections: [
                  PieChartSectionData(
                    value: stats.taken.toDouble(),
                    title: '${stats.taken}',
                    color: Colors.green,
                    radius: 80,
                    titleStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                    badgeWidget: const Text('Taken', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    badgePositionPercentageOffset: 1.3,
                  ),
                  PieChartSectionData(
                    value: stats.missed.toDouble(),
                    title: '${stats.missed}',
                    color: Colors.red,
                    radius: 80,
                    titleStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                     badgeWidget: const Text('Missed', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                     badgePositionPercentageOffset: 1.3,
                  ),
                ],
                centerSpaceRadius: 40,
                sectionsSpace: 2,
              ),
            ),
          ),
          
          const SizedBox(height: 24),

          // 3. Detailed Stats
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Detailed Statistics', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _buildStatRow('Current Streak', '${stats.currentStreak} days'),
                  _buildStatRow('Longest Streak', '${stats.longestStreak} days'),
                  _buildStatRow('Most Missed Time', stats.mostMissedTime),
                  _buildStatRow('Total Doses', '${stats.total}'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Weekly View (Daily Resolution) ---
  Widget _buildWeeklyView(List<MedicineRecord> records) {
    // Process data: Group by day for the last 7 days
    final now = DateTime.now();
    final start = now.subtract(const Duration(days: 6)); // Last 7 days including today
    final end = now;
    
    final dailyStatsMap = ReportUtils.groupRecordsByDay(records, start, end);
    final sortedDates = dailyStatsMap.keys.toList()..sort();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 24.0),
              child: Text(
                  'Daily Adherence (Last 7 Days)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)
              ),
            ),
            
            // 1. Line Chart (Mandatory)
            SizedBox(
                height: 300,
                child: LineChart(
                    LineChartData(
                        lineBarsData: [
                            LineChartBarData(
                                spots: sortedDates.asMap().entries.map((entry) {
                                    final index = entry.key;
                                    final date = entry.value;
                                    final stat = dailyStatsMap[date]!;
                                    return FlSpot(index.toDouble(), stat.adherence);
                                }).toList(),
                                isCurved: true,
                                color: Colors.blue,
                                barWidth: 4,
                                isStrokeCapRound: true,
                                dotData: FlDotData(show: true),
                                belowBarData: BarAreaData(
                                    show: true,
                                    color: Colors.blue.withValues(alpha: 0.1),
                                ),
                            ),
                        ],
                        titlesData: FlTitlesData(
                            bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                    showTitles: true,
                                    interval: 1,
                                    getTitlesWidget: (value, meta) {
                                        final index = value.toInt();
                                        if (index >= 0 && index < sortedDates.length) {
                                            return Padding(
                                              padding: const EdgeInsets.only(top: 8.0),
                                              child: Text(
                                                  DateFormat('E').format(sortedDates[index]), // Mon, Tue
                                                  style: const TextStyle(fontSize: 12),
                                              ),
                                            );
                                        }
                                        return const Text('');
                                    },
                                ),
                            ),
                            leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                    showTitles: true,
                                    interval: 20,
                                    reservedSize: 40,
                                    getTitlesWidget: (value, meta) {
                                        return Text('${value.toInt()}%', style: const TextStyle(fontSize: 10));
                                    },
                                ),
                            ),
                            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        ),
                        gridData: FlGridData(
                            show: true,
                            horizontalInterval: 20,
                            drawVerticalLine: false,
                        ),
                        borderData: FlBorderData(show: true, border: Border.all(color: Colors.grey.shade300)),
                        minY: 0,
                        maxY: 100,
                    ),
                ),
            ),
             
            const SizedBox(height: 32),
            
            // 2. Daily Breakdown List (Clearer than another chart)
            const Text('Breakdown by Day', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ...sortedDates.reversed.map((date) { // Show newest first
                final stat = dailyStatsMap[date]!;
                return Card(
                    elevation: 1,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    child: ListTile(
                        leading: CircleAvatar(
                            backgroundColor: _getAdherenceColor(stat.adherence),
                            child: Text(
                                '${stat.adherence.toInt()}%',
                                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                        ),
                        title: Text(DateFormat('EEEE, MMM d').format(date)),
                        subtitle: Text('Taken: ${stat.taken}  •  Missed: ${stat.missed}'),
                        trailing: stat.total == 0 
                            ? const Text('No Doses', style: TextStyle(color: Colors.grey))
                            : null,
                    ),
                );
            }),
        ],
      ),
    );
  }

  // --- Helpers ---

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14)),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
  
  Color _getAdherenceColor(double percentage) {
      if (percentage >= 80) return Colors.green;
      if (percentage >= 50) return Colors.orange;
      return Colors.red;
  }
}
