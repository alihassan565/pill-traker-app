import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:csv/csv.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/medicine_provider.dart';
import '../models/medicine.dart';
import 'package:intl/intl.dart';

class DataExportService {
  
  // Helper to get formatted date string for filenames
  String _getDateString(DateTime date) {
    return DateFormat('yyyyMMdd').format(date);
  }

  // Normalize dates to ensure full day coverage
  DateTime _startOfDay(DateTime date) => DateTime(date.year, date.month, date.day);
  DateTime _endOfDay(DateTime date) => DateTime(date.year, date.month, date.day, 23, 59, 59);

  // Helper to get export directory
  Future<Directory> _getExportDirectory() async {
     if (kIsWeb) {
      throw UnsupportedError('Export is only supported on Android and iOS.');
    }
    // Use temporary directory for sharing
    return await getTemporaryDirectory();
  }
  
  // Generate summary statistics
  Map<String, dynamic> _generateSummary(List<MedicineRecord> records) {
    if (records.isEmpty) {
      return {
        'totalScheduled': 0,
        'totalTaken': 0,
        'totalMissed': 0,
        'adherence': 0.0,
        'bestDay': 'N/A',
        'worstDay': 'N/A',
      };
    }

    final totalScheduled = records.length;
    final totalTaken = records.where((r) => r.isTaken).length;
    final totalMissed = records.where((r) => r.isMissed).length;
    final adherence = totalScheduled > 0 ? (totalTaken / totalScheduled) * 100 : 0.0;

    // Best/Worst Day Logic
    final Map<String, List<MedicineRecord>> recordsByDay = {};
    for (var r in records) {
      final dayKey = DateFormat('EEEE').format(r.scheduledTime); // Monday, Tuesday...
      recordsByDay.putIfAbsent(dayKey, () => []).add(r);
    }

    String bestDay = 'N/A';
    String worstDay = 'N/A';
    double bestRate = -1.0;
    double worstRate = 101.0;

    recordsByDay.forEach((day, dayRecords) {
      final taken = dayRecords.where((r) => r.isTaken).length;
      final total = dayRecords.length;
      final rate = total > 0 ? (taken / total) * 100 : 0.0;

      if (rate > bestRate) {
        bestRate = rate;
        bestDay = day;
      }
      if (rate < worstRate) {
        worstRate = rate;
        worstDay = day;
      }
    });

    return {
      'totalScheduled': totalScheduled,
      'totalTaken': totalTaken,
      'totalMissed': totalMissed,
      'adherence': adherence,
      'bestDay': bestDay,
      'worstDay': worstDay,
    };
  }

  // --- Doctor Export Helper ---
  Future<void> exportForDoctor(String userId, MedicineProvider medicineProvider) async {
      // Preset: Last 30 Days + Summary + PDF
      final end = DateTime.now();
      final start = end.subtract(const Duration(days: 30));
      await exportToPDF(userId, medicineProvider, startDate: start, endDate: end, includeSummary: true, isDoctorMode: true);
  }

  Future<void> exportToCSV(
    String userId, 
    MedicineProvider medicineProvider, {
    required DateTime startDate,
    required DateTime endDate,
    bool includeSummary = true,
  }) async {
    if (kIsWeb) {
      throw UnsupportedError('Export is only supported on Android and iOS.');
    }

    final medicines = medicineProvider.medicines;
    if (medicines.isEmpty) throw Exception('No medicines to export');

    final normalizedStart = _startOfDay(startDate);
    final normalizedEnd = _endOfDay(endDate);

    final records = await medicineProvider.getRecordsByDateRange(userId, normalizedStart, normalizedEnd);
    if (records.isEmpty) throw Exception('No records found for this range');

    List<List<dynamic>> csvData = [];

    // 1. Summary Section
    if (includeSummary) {
      final summary = _generateSummary(records);
      csvData.add(['SUMMARY STATISTICS']);
      csvData.add(['Period', '${DateFormat('yyyy-MM-dd').format(normalizedStart)} to ${DateFormat('yyyy-MM-dd').format(normalizedEnd)}']);
      csvData.add(['Total Doses', summary['totalScheduled']]);
      csvData.add(['Total Taken', summary['totalTaken']]);
      csvData.add(['Total Missed', summary['totalMissed']]);
      csvData.add(['Adherence %', '${summary['adherence'].toStringAsFixed(1)}%']);
      csvData.add([]); // Empty line
    }

    // 2. Details Section
    csvData.add(['DETAILS']);
    csvData.add(['Medicine Name', 'Dosage', 'Scheduled Time', 'Status', 'Taken Time', 'Date', 'Day']);

    // Sort records by time
    records.sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));

    for (var record in records) {
      final medicine = medicines.firstWhere((m) => m.id == record.medicineId, orElse: () => 
          Medicine(userId: userId, name: 'Unknown', dosage: '', times: [], daysOfWeek: [], isSerious: false, createdAt: DateTime.now(), updatedAt: DateTime.now())
      );

      csvData.add([
        medicine.name,
        medicine.dosage,
        DateFormat('yyyy-MM-dd HH:mm').format(record.scheduledTime),
        record.isTaken ? 'Taken' : record.isMissed ? 'Missed' : 'Pending',
        record.takenAt != null ? DateFormat('HH:mm').format(record.takenAt!) : '',
        DateFormat('yyyy-MM-dd').format(record.scheduledTime),
        DateFormat('EEE').format(record.scheduledTime),
      ]);
    }

    String csv = const ListToCsvConverter().convert(csvData);

    // Use Temporary Directory + Share Plus for reliable export on Android
    final directory = await _getExportDirectory(); // Now returns temp dir safely
    final fileName = 'medicine_export_${_getDateString(normalizedStart)}_${_getDateString(normalizedEnd)}.csv';
    final file = File('${directory.path}/$fileName');
    await file.writeAsString(csv);
    
    // ignore: deprecated_member_use
    await Share.shareXFiles([XFile(file.path)], text: 'Medicine Tracker CSV Export');
  }

  Future<void> exportToPDF(
    String userId, 
    MedicineProvider medicineProvider, {
    required DateTime startDate,
    required DateTime endDate,
    bool includeSummary = true,
    bool isDoctorMode = false,
  }) async {
    if (kIsWeb) {
      throw UnsupportedError('Export is only supported on Android and iOS.');
    }

    final medicines = medicineProvider.medicines;
    if (medicines.isEmpty) throw Exception('No medicines to export');

    final normalizedStart = _startOfDay(startDate);
    final normalizedEnd = _endOfDay(endDate);

    final records = await medicineProvider.getRecordsByDateRange(userId, normalizedStart, normalizedEnd);
    if (records.isEmpty) throw Exception('No records found for this range');

    // Sort records
    records.sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));
    
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          final List<pw.Widget> content = [];

          // Header
          content.add(pw.Header(
            level: 0,
            child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                    pw.Text(isDoctorMode ? 'Medicine Compliance Report' : 'Medicine Tracker Report', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 18)),
                    if (isDoctorMode) pw.Text('For Doctor Review', style: pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
                ]
            ),
          ));

          content.add(pw.Text('Period: ${DateFormat('MMM dd, yyyy').format(normalizedStart)} - ${DateFormat('MMM dd, yyyy').format(normalizedEnd)}'));
          content.add(pw.SizedBox(height: 20));

          // Summary Section
          if (includeSummary) {
            final summary = _generateSummary(records);
            content.add(pw.Text('Summary Statistics', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)));
            content.add(pw.SizedBox(height: 10));
            
            // ignore: deprecated_member_use
            content.add(pw.Table.fromTextArray(
              context: context,
              headers: ['Metric', 'Value'],
              data: [
                ['Total Predicted Doses', '${summary['totalScheduled']}'],
                ['Total Taken', '${summary['totalTaken']}'],
                ['Total Missed', '${summary['totalMissed']}'],
                ['Adherence', '${summary['adherence'].toStringAsFixed(1)}%'],
              ],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerRight,
              },
            ));
            content.add(pw.SizedBox(height: 20));
          }

          // Doctor Mode: Notes Field
          if (isDoctorMode) {
              content.add(pw.Text('Doctor / Medical Notes:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)));
              content.add(pw.Container(
                  height: 100,
                  decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey400)),
                  margin: const pw.EdgeInsets.only(top: 5, bottom: 20),
              ));
          }

          // Details Section
          content.add(pw.Text('Detailed Records', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)));
          content.add(pw.SizedBox(height: 10));

          final tableData = records.map((record) {
             final medicine = medicines.firstWhere((m) => m.id == record.medicineId, orElse: () => 
                Medicine(userId: userId, name: 'Unknown', dosage: '', times: [], daysOfWeek: [], isSerious: false, createdAt: DateTime.now(), updatedAt: DateTime.now())
             );
             // Doctor mode highlights missed doses
             final isMissed = record.isMissed;
             final statusColor = isMissed ? PdfColors.red : (record.isTaken ? PdfColors.green : PdfColors.black);
             
             return [
               medicine.name,
               medicine.dosage,
               DateFormat('MM/dd HH:mm').format(record.scheduledTime),
               pw.Text(
                 record.isTaken ? 'Taken' : record.isMissed ? 'Missed' : 'Pending',
                 style: pw.TextStyle(color: statusColor, fontWeight: isMissed ? pw.FontWeight.bold : null),
               ),
             ];
          }).toList();

          // ignore: deprecated_member_use
          content.add(pw.Table.fromTextArray(
            headers: ['Medicine', 'Dosage', 'Time', 'Status'],
            data: tableData,
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            cellStyle: const pw.TextStyle(fontSize: 10),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            columnWidths: {
              0: const pw.FlexColumnWidth(2),
              1: const pw.FlexColumnWidth(1),
              2: const pw.FlexColumnWidth(1.5),
              3: const pw.FlexColumnWidth(1),
            },
          ));

          return content;
        },
      ),
    );

    final fileName = 'medicine_export_${_getDateString(normalizedStart)}_${_getDateString(normalizedEnd)}.pdf';
    
    // Use Printing package to layout and share/print the PDF
    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: fileName,
    );
  }
}
