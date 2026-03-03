// ignore_for_file: unused_element

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/medicine_provider.dart';
import '../providers/auth_provider.dart';
import '../models/medicine.dart';

class AddMedicineScreen extends StatefulWidget {
  final Medicine? medicine;

  const AddMedicineScreen({super.key, this.medicine});

  @override
  State<AddMedicineScreen> createState() => _AddMedicineScreenState();
}

class _AddMedicineScreenState extends State<AddMedicineScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _dosageController = TextEditingController();
  final _instructionsController = TextEditingController();
  final _inventoryController = TextEditingController();
  final _thresholdController = TextEditingController();
  final List<DateTime> _times = [];
  late List<int> _daysOfWeek;
  bool _isSerious = false;
  int? _preReminderMinutes;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.medicine != null) {
      _nameController.text = widget.medicine!.name;
      _dosageController.text = widget.medicine!.dosage;
      _instructionsController.text = widget.medicine!.instructions ?? '';
      _times.addAll(widget.medicine!.times);
      // Create a local mutable copy to break reference and ensure clean state
      _daysOfWeek = List<int>.from(widget.medicine!.daysOfWeek);
      _isSerious = widget.medicine!.isSerious;
      _preReminderMinutes = widget.medicine!.preReminderMinutes;
      _inventoryController.text = widget.medicine!.currentInventory.toString();
      _thresholdController.text = widget.medicine!.refillThreshold.toString();
    } else {
      _daysOfWeek = [1, 2, 3, 4, 5, 6, 7]; // Default to all days
      _inventoryController.text = '30'; // Default initial stock
      _thresholdController.text = '5'; // Default threshold
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _instructionsController.dispose();
    _inventoryController.dispose();
    _thresholdController.dispose();
    super.dispose();
  }

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      final now = DateTime.now();
      final selectedTime = DateTime(
        now.year,
        now.month,
        now.day,
        picked.hour,
        picked.minute,
      );
      
      // Check for duplicates
      final isDuplicate = _times.any((time) =>
          time.hour == selectedTime.hour && time.minute == selectedTime.minute);
      
      if (isDuplicate) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This time is already added')),
        );
        return;
      }
      
      setState(() {
        _times.add(selectedTime);
      });
    }
  }

  void _removeTime(int index) {
    setState(() {
      _times.removeAt(index);
    });
  }

  void _addQuickTime(String period) {
    final now = DateTime.now();
    DateTime time;
    switch (period) {
      case 'morning':
        time = DateTime(now.year, now.month, now.day, 8, 0);
        break;
      case 'afternoon':
        time = DateTime(now.year, now.month, now.day, 14, 0);
        break;
      case 'evening':
        time = DateTime(now.year, now.month, now.day, 18, 0);
        break;
      case 'night':
        time = DateTime(now.year, now.month, now.day, 22, 0);
        break;
      default:
        return;
    }
    setState(() {
      _times.add(time);
    });
  }

  Future<void> _showMultiTimePicker() async {
    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Select Multiple Times'),
          content: SizedBox(
            width: double.maxFinite,
            height: 400,
            child: Column(
              children: [
                // Quick presets
                Wrap(
                  spacing: 8,
                  children: [
                    ElevatedButton(
                      onPressed: () {
                        setState(() => _addQuickTime('morning'));
                      },
                      child: const Text('Morning (8:00)'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        setState(() => _addQuickTime('afternoon'));
                      },
                      child: const Text('Afternoon (14:00)'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        setState(() => _addQuickTime('evening'));
                      },
                      child: const Text('Evening (18:00)'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        setState(() => _addQuickTime('night'));
                      },
                      child: const Text('Night (22:00)'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Selected Times:'),
                Expanded(
                  child: ListView.builder(
                    itemCount: _times.length,
                    itemBuilder: (context, index) {
                      final time = _times[index];
                      return ListTile(
                        title: Text(_formatTime(time)),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => setState(() => _removeTime(index)),
                        ),
                      );
                    },
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () async {
                    final TimeOfDay? picked = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.now(),
                    );
                    if (picked != null) {
                      final now = DateTime.now();
                      final selectedTime = DateTime(
                        now.year,
                        now.month,
                        now.day,
                        picked.hour,
                        picked.minute,
                      );
                      setState(() {
                        _times.add(selectedTime);
                      });
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Add Custom Time'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_times.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one time')),
      );
      return;
    }
    
    if (_daysOfWeek.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one day of the week')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final medicineProvider = Provider.of<MedicineProvider>(context, listen: false);

      final medicine = Medicine(
        id: widget.medicine?.id,
        userId: authProvider.firebaseUser!.uid,
        name: _nameController.text.trim(),
        dosage: _dosageController.text.trim(),
        times: _times,
        daysOfWeek: _daysOfWeek,
         isSerious: _isSerious,
         preReminderMinutes: _preReminderMinutes,
         instructions: _instructionsController.text.trim().isEmpty
             ? null
             : _instructionsController.text.trim(),
         currentInventory: int.tryParse(_inventoryController.text) ?? 0,
         refillThreshold: int.tryParse(_thresholdController.text) ?? 5,
      );

      // Pass the alarm tone URI if available
      final soundUri = authProvider.userModel?.alarmToneUri;

      if (widget.medicine != null) {
        await medicineProvider.updateMedicine(medicine, soundUri: soundUri);
      } else {
        await medicineProvider.addMedicine(medicine, soundUri: soundUri);
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        // Navigate back to medicine list on success
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save medicine: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.medicine != null ? 'Edit Medicine' : 'Add Medicine'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Medicine Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter medicine name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _dosageController,
                decoration: const InputDecoration(
                  labelText: 'Dosage',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter dosage';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _inventoryController,
                      decoration: const InputDecoration(
                        labelText: 'Current Stock',
                        border: OutlineInputBorder(),
                        suffixText: 'pills',
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                         // Optional, allow empty (0)
                        if (value != null && value.isNotEmpty && int.tryParse(value) == null) return 'Invalid number';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _thresholdController,
                      decoration: const InputDecoration(
                         labelText: 'Alert Limits', 
                         helperText: 'Notify when low',
                        border: OutlineInputBorder(),
                        suffixText: 'pills',
                      ),
                      keyboardType: TextInputType.number,
                       validator: (value) {
                        if (value != null && value.isNotEmpty && int.tryParse(value) == null) return 'Invalid number';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text('Times:'),
              if (_times.isEmpty)
                const Text('No times selected', style: TextStyle(color: Colors.grey)),
              ..._times.asMap().entries.map((entry) {
                final index = entry.key;
                final time = entry.value;
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.access_time),
                    title: Text(_formatTime(time)),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _removeTime(index),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _showMultiTimePicker,
                      icon: const Icon(Icons.add),
                      label: const Text('Manage Times'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text('Days of Week:'),
              Wrap(
                children: [
                  for (int i = 1; i <= 7; i++)
                    FilterChip(
                      label: Text(_getDayName(i)),
                      selected: _daysOfWeek.contains(i),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _daysOfWeek.add(i);
                          } else {
                            _daysOfWeek.remove(i);
                          }
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              CheckboxListTile(
                title: const Text('Serious Medicine'),
                value: _isSerious,
                onChanged: (value) {
                  setState(() {
                    _isSerious = value ?? false;
                  });
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _instructionsController,
                decoration: const InputDecoration(
                  labelText: 'Instructions (Optional)',
                  border: OutlineInputBorder(),
                ),
                  maxLines: 3,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int?>(
                initialValue: _preReminderMinutes,
                decoration: const InputDecoration(
                  labelText: 'Remind me before',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.notifications_active_outlined),
                ),
                items: const [
                  DropdownMenuItem(value: null, child: Text('At exact time only')),
                  DropdownMenuItem(value: 5, child: Text('5 minutes before')),
                  DropdownMenuItem(value: 10, child: Text('10 minutes before')),
                  DropdownMenuItem(value: 15, child: Text('15 minutes before')),
                  DropdownMenuItem(value: 30, child: Text('30 minutes before')),
                ],
                onChanged: (value) {
                  setState(() {
                    _preReminderMinutes = value;
                  });
                },
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : Text(widget.medicine != null ? 'Update Medicine' : 'Add Medicine'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getDayName(int day) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[day - 1];
  }
}
