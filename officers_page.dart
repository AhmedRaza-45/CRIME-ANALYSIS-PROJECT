import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'services/db.dart';

class OfficersPage extends StatefulWidget {
  final bool isAdmin;
  const OfficersPage({super.key, required this.isAdmin});

  @override
  State<OfficersPage> createState() => _OfficersPageState();
}

class _OfficersPageState extends State<OfficersPage> {
  String search = '';
  String cityFilter = 'All';

  void form(
    BuildContext context, [
    QueryDocumentSnapshot<Map<String, dynamic>>? doc,
  ]) {
    final formKey = GlobalKey<FormState>();
    final m = doc?.data() ?? {};
    final name = TextEditingController(text: m['fullName'] ?? '');
    final badge = TextEditingController(text: m['badgeNumber'] ?? '');
    final rank = TextEditingController(text: m['rank'] ?? '');
    final phone = TextEditingController(text: m['phone'] ?? '');
    String city = m['city'] ?? Db.cities.first;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setS) => AlertDialog(
          title: Text(doc == null ? 'Add Officer' : 'Edit Officer'),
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
                    controller: badge,
                    decoration: const InputDecoration(labelText: 'Badge number'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Enter badge number' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: rank,
                    decoration: const InputDecoration(labelText: 'Rank'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Enter rank' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: phone,
                    decoration: const InputDecoration(labelText: 'Phone'),
                    validator: (v) =>
                        v == null || v.trim().length < 5 ? 'Enter phone number' : null,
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
                  'badgeNumber': badge.text.trim(),
                  'rank': rank.text.trim(),
                  'phone': phone.text.trim(),
                  'city': city,
                };
                if (doc == null) {
                  payload['visibility'] = 'department';
                  payload['createdBy'] = Db.currentUid;
                  await Db.officers.add(payload);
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
        title: const Text('Remove officer?'),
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
            child: const Text('Yes, remove'),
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
                      hintText: 'Search officers',
                    ),
                    onChanged: (v) => setState(() => search = v.toLowerCase()),
                  ),
                ),
                const SizedBox(width: 10),
                DropdownButton<String>(
                  value: cityFilter,
                  items: ['All', ...Db.cities]
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setState(() => cityFilter = v!),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: Db.officers
                  .where('visibility', isEqualTo: 'department')
                  .limit(200)
                  .snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snap.data!.docs.where((d) {
                  final m = d.data();
                  if (cityFilter != 'All' && m['city'] != cityFilter) {
                    return false;
                  }
                  final text =
                      '${m['fullName']} ${m['badgeNumber']} ${m['rank']}'
                          .toLowerCase();
                  return text.contains(search);
                }).toList();

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final d = docs[i];
                    final m = d.data();
                    return ListTile(
                      leading: const Icon(Icons.badge),
                      title: Text('${m['fullName']} - ${m['rank']}'),
                      subtitle: Text(
                        'Badge ${m['badgeNumber']} | ${m['city']} | ${m['phone']}',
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
