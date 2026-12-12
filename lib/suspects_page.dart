import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'services/db.dart';

class SuspectsPage extends StatefulWidget {
  final bool isAdmin;
  const SuspectsPage({super.key, required this.isAdmin});

  @override
  State<SuspectsPage> createState() => _SuspectsPageState();
}

class _SuspectsPageState extends State<SuspectsPage> {
  String search = '';
  String statusFilter = 'All';

  Future<void> form(
    BuildContext context, [
    QueryDocumentSnapshot<Map<String, dynamic>>? doc,
  ]) async {
    final formKey = GlobalKey<FormState>();
    final data = doc?.data() ?? {};
    final name = TextEditingController(text: data['fullName'] ?? '');
    final age = TextEditingController(
      text: data['age'] != null ? '${data['age']}' : '28',
    );
    String gender = data['gender'] ?? 'Male';
    String status = data['status'] ?? 'Wanted';

    final crimesSnap = await Db.crimes
        .where('visibility', isEqualTo: 'department')
        .limit(100)
        .get();
    if (!context.mounted) return;

    if (crimesSnap.docs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a crime incident first.')),
      );
      return;
    }

    String crimeId = crimesSnap.docs.any((c) => c.id == data['crimeId'])
        ? data['crimeId']
        : crimesSnap.docs.first.id;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setS) => AlertDialog(
          title: Text(doc == null ? 'Add Suspect' : 'Edit Suspect'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Full name'),
                    validator: (v) =>
                        v == null || v.trim().length < 2 ? 'Enter full name' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: age,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Age'),
                    validator: (v) {
                      final parsed = int.tryParse(v ?? '');
                      if (parsed == null || parsed < 1 || parsed > 120) {
                        return 'Enter valid age (1-120)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: crimeId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Linked Crime'),
                    items: crimesSnap.docs
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(
                              '${c.data()['type']} - ${c.data()['area']}, ${c.data()['city']}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setS(() => crimeId = v!),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: gender,
                    decoration: const InputDecoration(labelText: 'Gender'),
                    items: Db.suspectGenders
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setS(() => gender = v!),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: Db.suspectStatuses
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setS(() => status = v!),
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
                  'fullName': name.text.trim(),
                  'age': int.parse(age.text.trim()),
                  'crimeId': crimeId,
                  'gender': gender,
                  'status': status,
                };
                if (doc == null) {
                  payload['visibility'] = 'department';
                  payload['createdBy'] = Db.currentUid;
                  await Db.suspects.add(payload);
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
        title: const Text('Delete suspect?'),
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
                      hintText: 'Search suspects',
                    ),
                    onChanged: (v) => setState(() => search = v.toLowerCase()),
                  ),
                ),
                const SizedBox(width: 10),
                DropdownButton<String>(
                  value: statusFilter,
                  items: ['All', ...Db.suspectStatuses]
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setState(() => statusFilter = v!),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: Db.suspects
                  .where('visibility', isEqualTo: 'department')
                  .limit(200)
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
                  final text = '${m['fullName']} ${m['status']}'.toLowerCase();
                  return text.contains(search);
                }).toList();

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final d = docs[i];
                    final m = d.data();
                    final color = m['status'] == 'Wanted'
                        ? Colors.red
                        : m['status'] == 'Arrested'
                            ? Colors.blue
                            : Colors.green;
                    return ListTile(
                      leading: Icon(Icons.person, color: color),
                      title: Text(
                        '${m['fullName']} (${m['age']}, ${m['gender']})',
                      ),
                      subtitle: Text('${m['status']}'),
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
