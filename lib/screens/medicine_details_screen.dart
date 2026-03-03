// ignore_for_file: unused_local_variable

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../providers/medicine_provider.dart';
import '../providers/auth_provider.dart';
import '../models/medicine.dart';
import '../utils/dialogs.dart';
import 'add_medicine_screen.dart';

class MedicineDetailsScreen extends StatefulWidget {
  final Medicine medicine;

  const MedicineDetailsScreen({super.key, required this.medicine});

  @override
  State<MedicineDetailsScreen> createState() => _MedicineDetailsScreenState();
}

class _MedicineDetailsScreenState extends State<MedicineDetailsScreen> {
  @override
  Widget build(BuildContext context) {
    final medicine = widget.medicine;

    return Scaffold(
      appBar: AppBar(
        title: Text(medicine.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () => _editMedicine(context),
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () => _deleteMedicine(context),
          ),
        ],
      ),
      body: Consumer<MedicineProvider>(
        builder: (context, medicineProvider, _) {
          final todaysRecords = medicineProvider.todaysRecords
              .where((record) => record.medicineId == medicine.id)
              .toList();

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Dosage: ${medicine.dosage}', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Text('Times per day: ${medicine.times.length}'),
                        const SizedBox(height: 8),
                        Text('Days: ${_getDaysString(medicine.daysOfWeek)}'),
                        const SizedBox(height: 8),
                        if (medicine.instructions != null)
                          Text('Instructions: ${medicine.instructions}'),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Text('Serious: '),
                            Icon(
                              medicine.isSerious ? Icons.check : Icons.close,
                              color: medicine.isSerious ? Colors.green : Colors.red,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                // Inventory Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Inventory', style: Theme.of(context).textTheme.titleMedium),
                            OutlinedButton.icon(
                              onPressed: () => _showRefillDialog(context),
                              icon: const Icon(Icons.add),
                              label: const Text('Refill'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                           children: [
                              Icon(
                                Icons.medication, 
                                size: 32,
                                color: medicine.currentInventory <= medicine.refillThreshold ? Colors.red : Colors.blue
                              ),
                              const SizedBox(width: 16),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${medicine.currentInventory} left', 
                                    style: TextStyle(
                                      fontSize: 24, 
                                      fontWeight: FontWeight.bold,
                                      color: medicine.currentInventory <= medicine.refillThreshold ? Colors.red : null,
                                    )
                                  ),
                                  if (medicine.currentInventory <= medicine.refillThreshold)
                                    const Text('Low Stock Warning', style: TextStyle(color: Colors.red, fontSize: 12)),
                                ],
                              ),
                           ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Adherence Statistics
                Consumer<AuthProvider>(
                  builder: (context, authProvider, _) {
                    if (authProvider.firebaseUser == null) {
                      return const SizedBox();
                    }

                    return FutureBuilder<List<MedicineRecord>>(
                      future: Provider.of<MedicineProvider>(context, listen: false)
                          .getMedicineRecordsForMedicine(
                            medicine.id!,
                            DateTime.now().subtract(const Duration(days: 30)),
                            DateTime.now(),
                          ),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }

                        final records = snapshot.data ?? [];
                        final takenCount = records.where((r) => r.isTaken).length;
                        final missedCount = records.where((r) => r.isMissed).length;
                        final totalCount = records.length;
                        final adherencePercentage = totalCount > 0 ? (takenCount / totalCount) * 100 : 0.0;
                        final currentStreak = _calculateCurrentStreak(records);
                        final longestStreak = _calculateLongestStreak(records);

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Adherence Statistics (Last 30 Days)', style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildStatCard(
                                    'Overall',
                                    '${adherencePercentage.toStringAsFixed(1)}%',
                                    Icons.analytics,
                                    Colors.blue,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildStatCard(
                                    'Current Streak',
                                    '$currentStreak days',
                                    Icons.local_fire_department,
                                    Colors.orange,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildStatCard(
                                    'Best Streak',
                                    '$longestStreak days',
                                    Icons.emoji_events,
                                    Colors.purple,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 200,
                              child: _buildAdherenceChart(records),
                            ),
                            const SizedBox(height: 16),
                          ],
                        );
                      },
                    );
                  },
                ),
                Text('Today\'s Records', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Expanded(
                  child: todaysRecords.isEmpty
                      ? const Center(child: Text('No records for today'))
                      : ListView.builder(
                          itemCount: todaysRecords.length,
                          itemBuilder: (context, index) {
                            final record = todaysRecords[index];
                            return Card(
                              child: ListTile(
                                title: Text('Scheduled: ${_formatTime(record.scheduledTime)}'),
                                subtitle: Text(
                                  record.isTaken
                                      ? 'Taken at ${_formatTime(record.takenAt!)}'
                                      : record.isMissed
                                          ? 'Missed'
                                          : 'Pending',
                                ),
                                trailing: record.isTaken
                                    ? const Icon(Icons.check_circle, color: Colors.green)
                                    : ElevatedButton(
                                        onPressed: () async {
                                          final confirmed = await showMarkTakenDialog(context, widget.medicine.name);
                                          if (confirmed == true) {
                                            await _updateRecordStatus(context, record, true);
                                          }
                                        },
                                        child: const Text('Mark as Taken'),
                                      ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _editMedicine(BuildContext context) {
    // Navigate to add medicine screen with existing medicine data
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddMedicineScreen(medicine: widget.medicine),
      ),
    ).then((_) => Navigator.of(context).pop()); // Refresh details screen
  }

  void _deleteMedicine(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        bool isDeleting = false;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Delete Medicine'),
              content: isDeleting
                  ? const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Deleting medicine...'),
                      ],
                    )
                  : const Text('Are you sure you want to delete this medicine?'),
              actions: [
                if (!isDeleting)
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                if (!isDeleting)
                  ElevatedButton(
                    onPressed: () async {
                      setDialogState(() => isDeleting = true);
                      try {
                        final medicineProvider =
                            Provider.of<MedicineProvider>(context, listen: false);
                        await medicineProvider.deleteMedicine(widget.medicine.id!);
                        if (context.mounted) {
                          Navigator.of(context).pop(); // Close dialog
                          Navigator.of(context).pop(); // Go back to medicine list
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Medicine deleted')),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          setDialogState(() => isDeleting = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error deleting medicine: $e')),
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                    child: const Text('Delete', style: TextStyle(color: Colors.white)),
                  ),
              ],
            );
          },
        );
      },
    );
  }


  void markAsTaken(BuildContext context, String recordId) async {
    final medicineProvider = Provider.of<MedicineProvider>(context, listen: false);
    await medicineProvider.markRecordTaken(recordId);
  }

  void markAsMissed(BuildContext context, String recordId) async {
    final medicineProvider = Provider.of<MedicineProvider>(context, listen: false);
    await medicineProvider.markRecordMissed(recordId);
  }

  String _getDaysString(List<int> days) {
    const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days.map((day) => dayNames[day - 1]).join(', ');
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 10,
              color: color.withValues(alpha: 0.8),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildAdherenceChart(List<MedicineRecord> records) {
    if (records.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    // Group records by day
    final Map<DateTime, List<MedicineRecord>> dailyRecords = {};
    for (final record in records) {
      final date = DateTime(record.scheduledTime.year, record.scheduledTime.month, record.scheduledTime.day);
      dailyRecords.putIfAbsent(date, () => []).add(record);
    }

    final sortedDates = dailyRecords.keys.toList()..sort();
    final last7Days = sortedDates.length > 7 ? sortedDates.sublist(sortedDates.length - 7) : sortedDates;

    return LineChart(
      LineChartData(
        lineBarsData: [
          LineChartBarData(
            spots: last7Days.map((date) {
              final dayRecords = dailyRecords[date]!;
              final taken = dayRecords.where((r) => r.isTaken).length;
              final total = dayRecords.length;
              final adherence = total > 0 ? (taken / total) * 100 : 0.0;
              return FlSpot(last7Days.indexOf(date).toDouble(), adherence);
            }).toList(),
            isCurved: true,
            color: Colors.blue,
            barWidth: 3,
            belowBarData: BarAreaData(show: false),
            dotData: FlDotData(show: true),
          ),
        ],
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < last7Days.length) {
                  return Text(DateFormat('dd/MM').format(last7Days[index]));
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                return Text('${value.toInt()}%');
              },
            ),
          ),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: true),
        gridData: FlGridData(show: true),
        minY: 0,
        maxY: 100,
      ),
    );
  }

  int _calculateCurrentStreak(List<MedicineRecord> records) {
    if (records.isEmpty) return 0;
    
    // Group taken records by date
    final takenByDate = <DateTime, bool>{};
    for (final record in records.where((r) => r.isTaken)) {
      final date = DateTime(
        record.takenAt!.year,
        record.takenAt!.month,
        record.takenAt!.day,
      );
      takenByDate[date] = true;
    }
    
    if (takenByDate.isEmpty) return 0;
    
    // Sort dates in descending order
    final sortedDates = takenByDate.keys.toList()..sort((a, b) => b.compareTo(a));
    
    // Count consecutive days from most recent
    int streak = 1;
    for (int i = 1; i < sortedDates.length; i++) {
      final diff = sortedDates[i - 1].difference(sortedDates[i]).inDays;
      if (diff == 1) {
        streak++;
      } else {
        break;
      }
    }
    
    return streak;
  }

  int _calculateLongestStreak(List<MedicineRecord> records) {
    if (records.isEmpty) return 0;
    
    // Group taken records by date
    final takenByDate = <DateTime, bool>{};
    for (final record in records.where((r) => r.isTaken)) {
      final date = DateTime(
        record.takenAt!.year,
        record.takenAt!.month,
        record.takenAt!.day,
      );
      takenByDate[date] = true;
    }
    
    if (takenByDate.isEmpty) return 0;
    
    // Sort dates in ascending order
    final sortedDates = takenByDate.keys.toList()..sort();
    
    int longestStreak = 1;
    int currentStreak = 1;
    
    for (int i = 1; i < sortedDates.length; i++) {
      final diff = sortedDates[i].difference(sortedDates[i - 1]).inDays;
      if (diff == 1) {
        currentStreak++;
        if (currentStreak > longestStreak) {
          longestStreak = currentStreak;
        }
      } else {
        currentStreak = 1;
      }
    }
    
    return longestStreak;
  }

  Future<void> _updateRecordStatus(BuildContext context, MedicineRecord record, bool isTaken) async {
    final medicineProvider = Provider.of<MedicineProvider>(context, listen: false);
    final previousIsTaken = record.isTaken;
    await medicineProvider.updateRecordStatus(record, isTaken: isTaken);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isTaken ? 'Dose marked as taken' : 'Dose marked as not taken'),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            await medicineProvider.updateRecordStatus(record, isTaken: previousIsTaken);
          },
        ),
      ),
    );
  }
  Future<void> _showRefillDialog(BuildContext context) async {
    final controller = TextEditingController();
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Refill Medicine'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Medicines Added',
            suffixText: 'pills',
          ),
          keyboardType: TextInputType.number,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final added = int.tryParse(controller.text);
              if (added != null && added > 0) {
                 final provider = Provider.of<MedicineProvider>(context, listen: false);
                 // We need to update the medicine with new inventory
                 // Calculate new total
                 final newTotal = widget.medicine.currentInventory + added;
                 // Use specialized update to avoid version increment
                 await provider.updateMedicineInventory(widget.medicine.id!, newTotal);
                 if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}
