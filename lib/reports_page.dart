import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'services/db.dart';

class ReportsPage extends StatelessWidget {
  final bool isAdmin;
  final String userEmail;
  const ReportsPage({
    super.key,
    this.isAdmin = false,
    required this.userEmail,
  });

  Future<void> exportPdf(BuildContext context) async {
    final snap = await Db.crimes
        .where('visibility', isEqualTo: 'department')
        .limit(250)
        .get();
    final crimes = snap.docs.map((d) => d.data()).toList()
      ..sort((a, b) {
        final da = (a['date'] as Timestamp).toDate();
        final db = (b['date'] as Timestamp).toDate();
        return db.compareTo(da);
      });

    final total = crimes.length;
    final solved = crimes.where((c) => c['status'] == 'Closed').length;
    final byArea = <String, int>{};
    for (final c in crimes) {
      final area = c['area'] as String;
      byArea[area] = (byArea[area] ?? 0) + 1;
    }
    final risky = byArea.entries.where((e) => e.value >= 10).toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final font = await PdfGoogleFonts.robotoRegular();
    final bold = await PdfGoogleFonts.robotoBold();
    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: font, bold: bold),
    );

    doc.addPage(
      pw.Page(
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Crime Analysis Report',
              style: pw.TextStyle(fontSize: 26, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              'Generated ${DateFormat('d MMM y, HH:mm').format(DateTime.now())} | By $userEmail',
            ),
            pw.SizedBox(height: 20),
            pw.Text('Total crimes: $total'),
            pw.Text('Cases solved: $solved'),
            pw.Text('Open or investigating: ${total - solved}'),
            pw.SizedBox(height: 20),
            pw.Text(
              'High-risk areas (10+ incidents)',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            if (risky.isEmpty) pw.Text('None detected'),
            for (final r in risky) pw.Text('${r.key}: ${r.value} crimes'),
          ],
        ),
      ),
    );

    doc.addPage(
      pw.MultiPage(
        build: (_) => [
          pw.Text(
            'Detailed Crimes (Most Recent 20)',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            headers: ['Date', 'Type', 'Area', 'City', 'Severity', 'Status'],
            data: [
              for (final c in crimes.take(20))
                [
                  DateFormat('d MMM y').format((c['date'] as Timestamp).toDate()),
                  '${c['type']}',
                  '${c['area']}',
                  '${c['city']}',
                  '${c['severity']}',
                  '${c['status']}',
                ],
            ],
            cellStyle: const pw.TextStyle(fontSize: 9),
          ),
        ],
      ),
    );

    final user = FirebaseAuth.instance.currentUser!;
    await Db.reports.add({
      'generatedBy': userEmail.isNotEmpty ? userEmail : (user.email ?? user.uid),
      'generatedByUid': user.uid,
      'generatedAt': FieldValue.serverTimestamp(),
      'reportType': 'Summary + Crimes list',
    });

    await Printing.layoutPdf(onLayout: (_) => doc.save());
  }

  @override
  Widget build(BuildContext context) {
    final uid = Db.currentUid;
    final stream = isAdmin
        ? Db.reports.limit(100).snapshots()
        : Db.reports.where('generatedByUid', isEqualTo: uid).limit(100).snapshots();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton.icon(
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('Export PDF Report'),
            onPressed: () => exportPdf(context),
          ),
        ),
        const Divider(),
        const Text(
          'Report history (audit log)',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: stream,
            builder: (context, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snap.data!.docs.toList()
                ..sort((a, b) {
                  final ta = a.data()['generatedAt'] as Timestamp?;
                  final tb = b.data()['generatedAt'] as Timestamp?;
                  return (tb?.toDate() ?? DateTime.now())
                      .compareTo(ta?.toDate() ?? DateTime.now());
                });

              return ListView(
                children: docs.map((d) {
                  final m = d.data();
                  final ts = m['generatedAt'] as Timestamp?;
                  final formatted = ts == null
                      ? 'Pending'
                      : DateFormat('d MMM y, HH:mm').format(ts.toDate());
                  return ListTile(
                    leading: const Icon(Icons.description),
                    title: Text('${m['reportType']}'),
                    subtitle: Text('${m['generatedBy']} | $formatted'),
                  );
                }).toList(),
              );
            },
          ),
        ),
      ],
    );
  }
}
