import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'services/db.dart';

class DashboardPage extends StatefulWidget {
  final bool isAdmin;
  const DashboardPage({super.key, required this.isAdmin});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  String city = 'All';
  String type = 'All';
  String severity = 'All';
  DateTimeRange? range;
  bool seeding = false;

  static const colors = [
    Color(0xFFE74C3C),
    Color(0xFF3498DB),
    Color(0xFF2ECC71),
    Color(0xFFF39C12),
    Color(0xFF9B59B6),
    Color(0xFF1ABC9C),
  ];

  Widget dropdown(
    String label,
    String value,
    List<String> items,
    void Function(String) onChanged,
  ) {
    return SizedBox(
      width: 150,
      child: DropdownButtonFormField<String>(
        value: value,
        decoration: InputDecoration(labelText: label),
        items: ['All', ...items]
            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
            .toList(),
        onChanged: (v) => setState(() => onChanged(v!)),
      ),
    );
  }

  Widget stat(String label, String value, Color c) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: c,
                  ),
                ),
                Text(label, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Db.crimes
          .where('visibility', isEqualTo: 'department')
          .limit(250)
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final rawDocs = snap.data!.docs.map((d) => d.data()).toList();
        final docs = rawDocs.where((d) {
          if (city != 'All' && d['city'] != city) return false;
          if (type != 'All' && d['type'] != type) return false;
          if (severity != 'All' && d['severity'] != severity) return false;
          if (range != null) {
            final dt = (d['date'] as Timestamp).toDate();
            if (dt.isBefore(range!.start) ||
                dt.isAfter(range!.end.add(const Duration(days: 1)))) {
              return false;
            }
          }
          return true;
        }).toList();

        final total = docs.length;
        final solved = docs.where((d) => d['status'] == 'Closed').length;

        final byArea = <String, int>{};
        final byType = <String, int>{};
        final byMonth = <int, int>{};

        for (final d in docs) {
          final area = d['area'] as String;
          final cType = d['type'] as String;
          byArea[area] = (byArea[area] ?? 0) + 1;
          byType[cType] = (byType[cType] ?? 0) + 1;
          final m = (d['date'] as Timestamp).toDate();
          final key = m.year * 12 + m.month;
          byMonth[key] = (byMonth[key] ?? 0) + 1;
        }

        final areas = byArea.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final high = areas.where((e) => e.value >= 10).toList();
        final types = byType.entries.toList();
        final months = byMonth.keys.toList()..sort();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (rawDocs.isEmpty && widget.isAdmin) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'No crime records found. Load sample multi-city data to explore charts and alerts.',
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed: seeding
                            ? null
                            : () async {
                                setState(() => seeding = true);
                                try {
                                  await Db.seedSampleDataset();
                                } finally {
                                  if (mounted) setState(() => seeding = false);
                                }
                              },
                        child: Text(seeding ? 'Loading...' : 'Load Sample Dataset'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                dropdown('City', city, Db.cities, (v) => city = v),
                dropdown('Type', type, Db.types, (v) => type = v),
                dropdown('Severity', severity, Db.severities, (v) => severity = v),
                OutlinedButton.icon(
                  icon: const Icon(Icons.date_range),
                  label: Text(
                    range == null
                        ? 'Date range'
                        : '${DateFormat('d MMM').format(range!.start)} - ${DateFormat('d MMM').format(range!.end)}',
                  ),
                  onPressed: () async {
                    final r = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 1)),
                    );
                    if (r != null) setState(() => range = r);
                  },
                ),
                TextButton(
                  onPressed: () => setState(() {
                    city = 'All';
                    type = 'All';
                    severity = 'All';
                    range = null;
                  }),
                  child: const Text('Clear'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: high.isEmpty
                    ? Colors.green.withValues(alpha: 0.2)
                    : Colors.red.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                high.isEmpty
                    ? 'No high-risk areas detected'
                    : '${high.length} high-risk area(s): ${high.map((e) => '${e.key} (${e.value})').join(', ')}',
              ),
            ),
            const SizedBox(height: 12),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: Db.suspects.where('visibility', isEqualTo: 'department').snapshots(),
              builder: (c, s1) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: Db.officers.where('visibility', isEqualTo: 'department').snapshots(),
                builder: (c, s2) => Row(
                  children: [
                    stat('Total Crimes', '$total', const Color(0xFFE74C3C)),
                    stat('Solved', '$solved', const Color(0xFF2ECC71)),
                    stat('Suspects', '${s1.data?.docs.length ?? 0}', const Color(0xFFF39C12)),
                    stat('Officers', '${s2.data?.docs.length ?? 0}', const Color(0xFF3498DB)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Crimes by Area',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            SizedBox(
              height: 220,
              child: areas.isEmpty
                  ? const Center(child: Text('No area data'))
                  : BarChart(
                      BarChartData(
                        barGroups: [
                          for (int i = 0; i < areas.length; i++)
                            BarChartGroupData(
                              x: i,
                              barRods: [
                                BarChartRodData(
                                  toY: areas[i].value.toDouble(),
                                  color: const Color(0xFFE74C3C),
                                  width: 16,
                                ),
                              ],
                            ),
                        ],
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(),
                          rightTitles: const AxisTitles(),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 28,
                              getTitlesWidget: (v, m) {
                                final idx = v.toInt();
                                if (idx < 0 || idx >= areas.length) {
                                  return const SizedBox();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    areas[idx].key.split(' ').first,
                                    style: const TextStyle(fontSize: 9),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 20),
            const Text('Crime Types',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            SizedBox(
              height: 220,
              child: types.isEmpty
                  ? const Center(child: Text('No type data'))
                  : PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 30,
                        sections: [
                          for (int i = 0; i < types.length; i++)
                            PieChartSectionData(
                              value: types[i].value.toDouble(),
                              color: colors[i % colors.length],
                              title: '${types[i].key}\n${types[i].value}',
                              radius: 70,
                              titleStyle: const TextStyle(fontSize: 10),
                            ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 20),
            const Text('Monthly Trend',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            SizedBox(
              height: 220,
              child: months.isEmpty
                  ? const Center(child: Text('No monthly data'))
                  : LineChart(
                      LineChartData(
                        lineBarsData: [
                          LineChartBarData(
                            spots: [
                              for (int i = 0; i < months.length; i++)
                                FlSpot(i.toDouble(), byMonth[months[i]]!.toDouble()),
                            ],
                            isCurved: true,
                            color: const Color(0xFF3498DB),
                            barWidth: 3,
                            belowBarData: BarAreaData(
                              show: true,
                              color: const Color(0xFF3498DB).withValues(alpha: 0.2),
                            ),
                          ),
                        ],
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(),
                          rightTitles: const AxisTitles(),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: 1,
                              getTitlesWidget: (v, m) {
                                final i = v.toInt();
                                if (i < 0 || i >= months.length) {
                                  return const SizedBox();
                                }
                                final mm = (months[i] - 1) % 12 + 1;
                                return Text(
                                  DateFormat('MMM').format(DateTime(2000, mm)),
                                  style: const TextStyle(fontSize: 9),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}
