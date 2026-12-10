import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'services/db.dart';

class CrimesPage extends StatefulWidget {
  final bool isAdmin;
  const CrimesPage({super.key, required this.isAdmin});

  @override
  State<CrimesPage> createState() => _CrimesPageState();
}

class _CrimesPageState extends State<CrimesPage> {
  String search = '';
  String statusFilter = 'All';

  Future<void> form(
    BuildContext context, [
    QueryDocumentSnapshot<Map<String, dynamic>>? doc,
  ]) async {
    final formKey = GlobalKey<FormState>();
    final data = doc?.data() ?? {};
    String type = data['type'] ?? Db.types.first;
    String city = data['city'] ?? Db.cities.first;
    String severity = data['severity'] ?? 'Medium';
    String status = data['status'] ?? 'Open';
    String officerId = (data['officerId'] as String?) ?? '';
    final area = TextEditingController(text: data['area'] ?? '');

    final officersSnap = await Db.officers
        .where('visibility', isEqualTo: 'department')
        .limit(100)
        .get();
    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setS) => AlertDialog(
          title: Text(doc == null ? 'Add Crime' : 'Edit Crime'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: type,
                    decoration: const InputDecoration(labelText: 'Type'),
                    items: Db.types
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setS(() => type = v!),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: city,
                    decoration: const InputDecoration(labelText: 'City'),
                    items: Db.cities
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setS(() => city = v!),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: area,
                    decoration: const InputDecoration(labelText: 'Area'),
                    validator: (v) =>
                        v == null || v.trim().length < 2 ? 'Enter an area name' : null,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: severity,
                    decoration: const InputDecoration(labelText: 'Severity'),
                    items: Db.severities
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setS(() => severity = v!),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: Db.statuses
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setS(() => status = v!),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: officersSnap.docs.any((o) => o.id == officerId)
                        ? officerId
                        : '',
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Assigned Officer'),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('Unassigned')),
                      ...officersSnap.docs.map(
                        (o) => DropdownMenuItem(
                          value: o.id,
                          child: Text(
                            '${o.data()['fullName']} (${o.data()['badgeNumber']})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (v) => setS(() => officerId = v ?? ''),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final payload = <String, dynamic>{
                  'type': type,
                  'city': city,
                  'area': area.text.trim(),
                  'severity': severity,
                  'status': status,
                  'officerId': officerId,
                };
                if (doc == null) {
                  payload['date'] = Timestamp.now();
                  payload['visibility'] = 'department';
                  payload['createdBy'] = Db.currentUid;
                  await Db.crimes.add(payload);
                } else {
                  await doc.reference.update(payload);
                }
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void confirmDelete(BuildContext context, QueryDocumentSnapshot d) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete crime?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () {
              d.reference.delete();
              Navigator.pop(context);
            },
            child: const Text('Yes, delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: widget.isAdmin
          ? FloatingActionButton(
              onPressed: () => form(context),
              child: const Icon(Icons.add),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search by type, area, or city',
                    ),
                    onChanged: (v) => setState(() => search = v.toLowerCase()),
                  ),
                ),
                const SizedBox(width: 10),
                DropdownButton<String>(
                  value: statusFilter,
                  items: ['All', ...Db.statuses]
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setState(() => statusFilter = v!),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: Db.crimes
                  .where('visibility', isEqualTo: 'department')
                  .limit(250)
                  .snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snap.data!.docs.where((d) {
                  final m = d.data();
                  if (statusFilter != 'All' && m['status'] != statusFilter) {
                    return false;
                  }
                  final text =
                      '${m['type']} ${m['area']} ${m['city']}'.toLowerCase();
                  return text.contains(search);
                }).toList()
                  ..sort((a, b) {
                    final da = (a.data()['date'] as Timestamp).toDate();
                    final db = (b.data()['date'] as Timestamp).toDate();
                    return db.compareTo(da);
                  });

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final d = docs[i];
                    final m = d.data();
                    final color = m['severity'] == 'High'
                        ? Colors.red
                        : m['severity'] == 'Medium'
                            ? Colors.orange
                            : Colors.green;
                    return ListTile(
                      leading: CircleAvatar(backgroundColor: color, radius: 8),
                      title: Text('${m['type']} - ${m['area']}, ${m['city']}'),
                      subtitle: Text(
                        '${m['severity']} | ${m['status']} | ${DateFormat('d MMM y').format((m['date'] as Timestamp).toDate())}',
                      ),
                      trailing: widget.isAdmin
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  onPressed: () => form(context, d),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  onPressed: () => confirmDelete(context, d),
                                ),
                              ],
                            )
                          : null,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
