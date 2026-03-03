import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/medicine_provider.dart';
import '../providers/auth_provider.dart';
import '../models/medicine.dart';
import '../data/medicine_templates.dart';
import 'add_medicine_screen.dart';
import 'medicine_details_screen.dart';

class MedicineListScreen extends StatefulWidget {
  const MedicineListScreen({super.key});

  @override
  State<MedicineListScreen> createState() => _MedicineListScreenState();
}

class _MedicineListScreenState extends State<MedicineListScreen> {
  final Set<String> _markingMedicines = {};

  @override
  void initState() {
    super.initState();
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final medicineProvider = Provider.of<MedicineProvider>(context, listen: false);
    if (authProvider.firebaseUser != null) {
      medicineProvider.loadMedicines(authProvider.firebaseUser!.uid, soundUri: authProvider.userModel?.alarmToneUri);
    }

  }

  MedicineRecord? _getNextDose(Medicine medicine, List<MedicineRecord> records) {
    final now = DateTime.now().add(const Duration(minutes: 5)); // Buffer for timing
    final medicineRecords = records
        .where((r) => r.medicineId == medicine.id && !r.isTaken)
        .toList()
      ..sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));
    return medicineRecords.isNotEmpty && medicineRecords.first.scheduledTime.isBefore(now)
        ? medicineRecords.first
        : null;
  }

  Widget _buildTrailing(Medicine medicine, MedicineProvider provider) {
    final nextDose = _getNextDose(medicine, provider.todaysRecords);
    final isMarking = _markingMedicines.contains(medicine.id);

    Widget? actionWidget;
    if (nextDose != null) {
      final isManuallyOverridden = nextDose.updatedManually;
      actionWidget = Tooltip(
        message: isManuallyOverridden ? 'Manual override applied' : 'Mark next dose as taken',
        child: IconButton(
          icon: Icon(
            Icons.check,
            color: isManuallyOverridden ? Colors.grey : Colors.green,
          ),
          onPressed: (isMarking || isManuallyOverridden)
              ? null
              : () async {
                  setState(() => _markingMedicines.add(medicine.id!));
                  try {
                    await provider.markRecordTaken(nextDose.id!);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${medicine.name} marked as taken')),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(e.toString().replaceAll('Exception: ', '')),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  } finally {
                    setState(() => _markingMedicines.remove(medicine.id!));
                  }
                },
        ),
      );
    } else {
      // All doses taken or no doses today
      final allTaken = provider.todaysRecords
          .where((r) => r.medicineId == medicine.id)
          .every((r) => r.isTaken);
      if (allTaken) {
        actionWidget = const Icon(Icons.check_circle, color: Colors.green);
      }
    }

    if (medicine.isSerious) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (actionWidget != null) actionWidget,
          const Icon(Icons.warning, color: Colors.red, size: 20),
        ],
      );
    } else {
      return actionWidget ?? const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Medicines'),
      ),
      body: Consumer<MedicineProvider>(
        builder: (context, medicineProvider, child) {
          if (medicineProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // User's medicines section
                if (medicineProvider.medicines.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      'Your Medicines',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                if (medicineProvider.medicines.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32.0),
                      child: Text('No medicines added yet. Tap + to add one.'),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: medicineProvider.medicines.length,
                    itemBuilder: (context, index) {
                      final medicine = medicineProvider.medicines[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: ListTile(
                          title: Text(medicine.name),
                          subtitle: Text('${medicine.dosage} - ${medicine.times.length} times daily'),
                          trailing: _buildTrailing(medicine, medicineProvider),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => MedicineDetailsScreen(medicine: medicine),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),

                // Template section
                const SizedBox(height: 20),
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text(
                    "Suggested Medicines for Serious Conditions",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ),
                const SizedBox(height: 10),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: seriousMedicineTemplates.length,
                  itemBuilder: (context, index) {
                    final template = seriousMedicineTemplates[index];

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: ListTile(
                        title: Text(template.condition),
                        subtitle: Text(template.medicines.join(", ")),
                        trailing: ElevatedButton(
                          child: const Text("Add"),
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text("Disclaimer"),
                                content: const Text(
                                  "These are example medicines and NOT medical advice. "
                                  "Consult a doctor before taking any medicine.\n\n"
                                  "Do you want to add these to your list?",
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context, false),
                                    child: const Text("Cancel"),
                                  ),
                                  ElevatedButton(
                                    onPressed: () => Navigator.pop(context, true),
                                    child: const Text("Add"),
                                  ),
                                ],
                              ),
                            );

                            if (confirm == true) {
                              for (var med in template.medicines) {
                                final now = DateTime.now();
                                await medicineProvider.addMedicine(
                                  Medicine(
                                    userId: Provider.of<AuthProvider>(context, listen: false).firebaseUser!.uid,
                                    name: med,
                                    dosage: "As prescribed",
                                    times: [DateTime(now.year, now.month, now.day, 9, 0)],
                                    daysOfWeek: [1, 2, 3, 4, 5, 6, 7], // Daily
                                    isSerious: template.isSerious,
                                  ),
                                );
                              }

                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('${template.medicines.length} medicines added from ${template.condition}'),
                                  ),
                                );
                              }
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AddMedicineScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
