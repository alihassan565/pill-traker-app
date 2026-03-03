import 'package:flutter/material.dart';

/// Shows a confirmation dialog for marking a medicine dose as taken.
/// Returns true if confirmed, false if canceled, null if dismissed.
Future<bool?> showMarkTakenDialog(BuildContext context, String medicineName) {
  return showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Confirm Dose'),
      content: Text('Have you taken "$medicineName" now?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Mark as Taken'),
        ),
      ],
    ),
  );
}
