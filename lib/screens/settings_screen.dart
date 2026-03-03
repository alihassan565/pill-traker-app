import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/medicine_provider.dart';
import '../providers/theme_provider.dart';
import '../models/user.dart';
import '../utils/data_export.dart';
import 'privacy_policy_screen.dart';
import 'terms_of_service_screen.dart';
import 'help_support_screen.dart';
import 'device_optimization_screen.dart';
import '../services/notification_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // --- Dialogs ---

  void _showUserInfoDialog(BuildContext context, User? user) {
    if (user == null) return;

    final firstNameController = TextEditingController(text: user.firstName ?? '');
    final lastNameController = TextEditingController(text: user.lastName ?? '');
    final phoneController = TextEditingController(text: user.phone ?? '');
    final medicalConditionsController = TextEditingController(text: user.medicalConditions ?? '');
    DateTime? selectedDate = user.dateOfBirth;

    final formKey = GlobalKey<FormState>();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('User Information'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildField('First Name', firstNameController),
                    const SizedBox(height: 16),
                    _buildField('Last Name', lastNameController),
                    const SizedBox(height: 16),
                    _buildField('Phone', phoneController, keyboard: TextInputType.phone),
                    const SizedBox(height: 16),
                    
                    // Date Picker Field
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate ?? DateTime.now(),
                          firstDate: DateTime(1900),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setState(() => selectedDate = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Date of Birth',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          suffixIcon: const Icon(Icons.calendar_today),
                        ),
                        child: Text(
                          selectedDate != null
                              ? '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}'
                              : 'Select Date',
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    _buildField('Medical Conditions', medicalConditionsController, maxLines: 3),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isLoading ? null : () async {
                if (!formKey.currentState!.validate()) return;

                setState(() => isLoading = true);

                try {
                  final updatedUser = User(
                    uid: user.uid,
                    email: user.email,
                    firstName: firstNameController.text.trim(),
                    lastName: lastNameController.text.trim(),
                    phone: phoneController.text.trim().isNotEmpty ? phoneController.text.trim() : null,
                    dateOfBirth: selectedDate,
                    medicalConditions: medicalConditionsController.text.trim().isNotEmpty ? medicalConditionsController.text.trim() : null,
                  );

                  final authProvider = Provider.of<AuthProvider>(context, listen: false);
                  await authProvider.updateUserProfile(updatedUser);
                  
                  if (context.mounted) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Profile updated successfully')),
                    );
                  }
                } catch (e) {
                   if (context.mounted) {
                     ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error updating profile: $e')));
                   }
                } finally {
                  if (context.mounted) setState(() => isLoading = false);
                }
              },
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: isLoading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(String label, TextEditingController controller,
      {TextInputType keyboard = TextInputType.text, int maxLines = 1}) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      validator: (value) {
        if (label.contains('Name') && (value == null || value.isEmpty)) {
            return '$label is required';
        }
        return null;
      },
    );
  }

  void _showChangePasswordDialog(BuildContext context) {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isLoading = false;
    bool showPass = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Change Password'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildPasswordField('Current Password', currentPasswordController, showPass, () {
                    setState(() => showPass = !showPass); // This might toggle for all if using same bool, ideally separate but ok for simplicity
                }),
                const SizedBox(height: 16),
                _buildPasswordField('New Password', newPasswordController, showPass, () {
                    setState(() => showPass = !showPass);
                }),
                const SizedBox(height: 16),
                _buildPasswordField('Confirm Password', confirmPasswordController, showPass, () {
                    setState(() => showPass = !showPass);
                }),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isLoading ? null : () async {
                if (!formKey.currentState!.validate()) return;

                if (newPasswordController.text != confirmPasswordController.text) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Passwords do not match')));
                    return;
                }

                setState(() {
                  isLoading = true;
                });

                final authProvider = Provider.of<AuthProvider>(context, listen: false);
                final error = await authProvider.changePassword(
                  currentPasswordController.text,
                  newPasswordController.text,
                );

                setState(() {
                  isLoading = false;
                });

                if (error == null) {
                  if (context.mounted) {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Password changed successfully')),
                      );
                  }
                } else {
                  if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(error)),
                      );
                  }
                }
              },
              child: isLoading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Change Password'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPasswordField(String label, TextEditingController controller, bool show, VoidCallback toggle) {
    return TextFormField(
      controller: controller,
      obscureText: !show,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        suffixIcon: IconButton(
          icon: Icon(show ? Icons.visibility : Icons.visibility_off),
          onPressed: toggle,
        ),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return '$label is required';
        if (label == 'New Password' && value.length < 6) return 'Minimum 6 characters';
        return null;
      },
    );
  }

  void _showExportDialog(BuildContext context, String userId) {
    // Default state: Last 7 days, CSV, Include Summary
    String selectedRange = 'Last 7 Days';
    String selectedFormat = 'CSV';
    bool includeSummary = true;
    DateTime customStartDate = DateTime.now().subtract(const Duration(days: 7));
    DateTime customEndDate = DateTime.now();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Export Data'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   // Range Selection
                   const Text('Export Range:', style: TextStyle(fontWeight: FontWeight.bold)),
                   DropdownButton<String>(
                     isExpanded: true,
                     value: selectedRange,
                     items: const [
                       DropdownMenuItem(value: 'Last 7 Days', child: Text('Last 7 Days')),
                       DropdownMenuItem(value: 'Last 30 Days', child: Text('Last 30 Days')),
                       DropdownMenuItem(value: 'Custom Range', child: Text('Custom Range')),
                     ],
                     onChanged: (value) {
                       setState(() {
                         selectedRange = value!;
                       });
                     },
                   ),
                   if (selectedRange == 'Custom Range') ...[
                     const SizedBox(height: 8),
                     Row(
                       children: [
                         Expanded(
                           child: TextButton(
                             onPressed: () async {
                               final picked = await showDatePicker(
                                 context: context,
                                 initialDate: customStartDate,
                                 firstDate: DateTime(2020),
                                 lastDate: DateTime.now(),
                               );
                               if (picked != null) setState(() => customStartDate = picked);
                             },
                             child: Text(
                               'Start: ${customStartDate.day}/${customStartDate.month}/${customStartDate.year}',
                               style: const TextStyle(fontSize: 12),
                             ),
                           ),
                         ),
                         Expanded(
                           child: TextButton(
                             onPressed: () async {
                               final picked = await showDatePicker(
                                 context: context,
                                 initialDate: customEndDate,
                                 firstDate: DateTime(2020),
                                 lastDate: DateTime.now(),
                               );
                               if (picked != null) setState(() => customEndDate = picked);
                             },
                             child: Text(
                               'End: ${customEndDate.day}/${customEndDate.month}/${customEndDate.year}',
                               style: const TextStyle(fontSize: 12),
                             ),
                           ),
                         ),
                       ],
                     ),
                   ],
                   const SizedBox(height: 16),
                   
                   // Format Selection
                   const Text('Format:', style: TextStyle(fontWeight: FontWeight.bold)),
                   Row(
                     children: [
                       Expanded(
                         child: RadioListTile<String>(
                           title: const Text('CSV'),
                           value: 'CSV',
                           groupValue: selectedFormat,
                           onChanged: (val) => setState(() => selectedFormat = val!),
                           contentPadding: EdgeInsets.zero,
                         ),
                       ),
                       Expanded(
                         child: RadioListTile<String>(
                           title: const Text('PDF'),
                           value: 'PDF',
                           groupValue: selectedFormat,
                           onChanged: (val) => setState(() => selectedFormat = val!),
                           contentPadding: EdgeInsets.zero,
                         ),
                       ),
                     ],
                   ),

                   // Options
                   CheckboxListTile(
                     title: const Text('Include Summary'),
                     value: includeSummary,
                     onChanged: (val) => setState(() => includeSummary = val!),
                     controlAffinity: ListTileControlAffinity.leading,
                     contentPadding: EdgeInsets.zero,
                   ),
                   
                   const SizedBox(height: 8),
                   if (isLoading) const Center(child: CircularProgressIndicator()),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.share),
                label: const Text('Export'),
                onPressed: isLoading ? null : () async {
                  
                  // Validation
                  if (selectedRange == 'Custom Range') {
                      if (customStartDate.isAfter(customEndDate)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Start date must be before end date')),
                          );
                          return;
                      }
                  }

                  setState(() => isLoading = true);
                  
                  try {
                    // Determine dates
                    DateTime start, end;
                    final now = DateTime.now();
                    
                    if (selectedRange == 'Last 7 Days') {
                      start = now.subtract(const Duration(days: 7));
                      end = now;
                    } else if (selectedRange == 'Last 30 Days') {
                      start = now.subtract(const Duration(days: 30));
                      end = now;
                    } else {
                      start = customStartDate;
                      end = customEndDate;
                    }

                    final medicineProvider = Provider.of<MedicineProvider>(context, listen: false);
                    final exportService = DataExportService();

                    if (selectedFormat == 'CSV') {
                       await exportService.exportToCSV(
                         userId, 
                         medicineProvider, 
                         startDate: start, 
                         endDate: end, 
                         includeSummary: includeSummary
                       );
                       // Note: Printing package doesn't share CSVs easily. 
                       // We rely on the toast message telling user where it is.
                       if (context.mounted) {
                         ScaffoldMessenger.of(context).showSnackBar(
                           const SnackBar(content: Text('CSV generated. Please choose where to save or share it.')),
                         );
                       }
                    } else {
                       await exportService.exportToPDF(
                         userId, 
                         medicineProvider, 
                         startDate: start, 
                         endDate: end, 
                         includeSummary: includeSummary
                       );
                       // We can add a toast to confirm.
                        if (context.mounted) {
                         ScaffoldMessenger.of(context).showSnackBar(
                           const SnackBar(content: Text('PDF generated. Please choose where to save or print it.')),
                         );
                       }
                    }
                    
                    if (context.mounted) Navigator.of(context).pop();

                  } catch (e) {
                     if (context.mounted) {
                       ScaffoldMessenger.of(context).showSnackBar(
                         SnackBar(content: Text('Export failed: $e')),
                       );
                     }
                  } finally {
                    if (context.mounted) setState(() => isLoading = false);
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }

  void _showThemeDialog(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final currentTheme = themeProvider.currentTheme;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose Theme'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: ThemeProvider.availableThemes.length,
            itemBuilder: (context, index) {
              final theme = ThemeProvider.availableThemes[index];
              final isSelected = currentTheme == theme['id'];
              
              return Card(
                elevation: isSelected ? 4 : 1,
                margin: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: isSelected ? theme['primaryColor'] : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: theme['primaryColor'],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, color: Colors.white)
                        : null,
                  ),
                  title: Text(
                    theme['name'],
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  subtitle: Text(theme['description']),
                  trailing: theme['isDark']
                      ? const Icon(Icons.dark_mode, size: 20)
                      : const Icon(Icons.light_mode, size: 20),
                  onTap: () {
                    themeProvider.setTheme(theme['id']);
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Theme changed to ${theme['name']}'),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // --- Main Build ---

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // Assuming green/primary theme, adjust as needed or use user preferences if implemented
    final headerColor = colorScheme.primary; 

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        // backgroundColor: Colors.green[800], // Use theme color instead of hardcoded
      ),
      body: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          final user = authProvider.userModel;
          final userId = authProvider.firebaseUser?.uid ?? '';

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Appearance Section
              Text('Appearance', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: headerColor)),
              const SizedBox(height: 8),
              Consumer<ThemeProvider>(
                builder: (context, themeProvider, _) {
                  final currentThemeName = ThemeProvider.availableThemes
                      .firstWhere((t) => t['id'] == themeProvider.currentTheme)['name'];
                  return Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: _buildTile(
                      context,
                      Icons.palette,
                      'Theme',
                      'Current: $currentThemeName',
                      () => _showThemeDialog(context),
                    ),
                  );
                },
              ),

              const SizedBox(height: 24),

              // Accessibility Section
              Text('Accessibility', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: headerColor)),
              const SizedBox(height: 8),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: SwitchListTile(
                  secondary: const Icon(Icons.volume_up),
                  title: const Text('Voice Reminders'),
                  subtitle: const Text('Speak medicine name when alarm rings'),
                  value: user?.isVoiceEnabled ?? false,
                  onChanged: (val) {
                    authProvider.updateVoiceReminders(val);
                  },
                ),
              ),
              const SizedBox(height: 24),

              // Account Section
              Text('Account', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: headerColor)),
              const SizedBox(height: 8),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    _buildTile(context, Icons.person, 'User Information', 'Edit your profile', () => _showUserInfoDialog(context, user)),
                    const Divider(height: 1),
                    _buildTile(context, Icons.lock, 'Change Password', 'Update your password', () => _showChangePasswordDialog(context)),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Data Section
              Text('Data', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: headerColor)),
              const SizedBox(height: 8),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    _buildTile(context, Icons.download, 'Export Data', 'CSV / PDF export', () => _showExportDialog(context, userId)),
                    const Divider(height: 1),
                    _buildTile(context, Icons.medical_services, 'Export for Doctor', 'One-click PDF Report', () async {
                         // Quick Action for Doctor Export
                         try {
                           final medicineProvider = Provider.of<MedicineProvider>(context, listen: false);
                           final exportService = DataExportService();
                           await exportService.exportForDoctor(userId, medicineProvider);
                           if (context.mounted) {
                             ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Doctor Report exported. Check "MedicineExport" folder.')));
                           }
                         } catch (e) {
                           if (context.mounted) {
                             ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
                           }
                         }
                    }),
                    const Divider(height: 1),
                    _buildTile(context, Icons.notifications_active, 'Test Alarm (30 seconds)', 'Verify alarm reliability', () async {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Alarm scheduled for 30 seconds from now! Close the app to test.')),
                          );
                          await NotificationService.scheduleTestAlarm();
                    }),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Support Section
              Text('Support', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: headerColor)),
              const SizedBox(height: 8),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    _buildTile(context, Icons.info_outline, 'About', 'App version & info', () => showAboutDialog(
                          context: context,
                          applicationName: 'Medicine Tracker',
                          applicationVersion: '1.0.0',
                          applicationLegalese: '© 2026 Medicine Tracker',
                        )),
                    const Divider(height: 1),
                    _buildTile(context, Icons.privacy_tip_outlined, 'Privacy Policy', '', () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const PrivacyPolicyScreen()),
                        )),
                    const Divider(height: 1),
                    _buildTile(context, Icons.description_outlined, 'Terms of Service', '', () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const TermsOfServiceScreen()),
                        )),
                    const Divider(height: 1),
                    _buildTile(context, Icons.help_outline, 'Help & Support', '', () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const HelpSupportScreen()),
                        )),
                    const Divider(height: 1),
                    _buildTile(context, Icons.battery_charging_full, 'Device Optimization Help', 'Fix missing alarms', () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const DeviceOptimizationScreen()),
                        )),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Logout
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: _buildTile(context, Icons.logout, 'Logout', 'Sign out of your account', () async {
                  await authProvider.signOut();
                  if (context.mounted) {
                    Navigator.of(context).pushReplacementNamed('/auth');
                  }
                }),
              ),
              const SizedBox(height: 32),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTile(BuildContext context, IconData icon, String title, String subtitle, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary), // Use theme color
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: subtitle.isNotEmpty ? Text(subtitle, style: const TextStyle(fontSize: 12)) : null,
      trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      onTap: onTap,
    );
  }
}
