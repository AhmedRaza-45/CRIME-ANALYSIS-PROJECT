import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'services/db.dart';

class UsersPage extends StatefulWidget {
  final String currentUid;
  const UsersPage({super.key, required this.currentUid});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  void editUserDialog(
    BuildContext context,
    String uid,
    String currentName,
    String currentEmail,
  ) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: currentName);
    final emailCtrl = TextEditingController(text: currentEmail);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit User Profile'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Full Name'),
                validator: (v) =>
                    v == null || v.trim().length < 2 ? 'Enter at least 2 characters' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: 'Email Address'),
                validator: (v) =>
                    v == null || v.trim().length < 3 ? 'Enter at least 3 characters' : null,
              ),
            ],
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
              await Db.updateUserDetails(
                uid,
                nameCtrl.text.trim(),
                emailCtrl.text.trim(),
              );
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Db.users.limit(100).snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snap.data!.docs;
        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final d = docs[i];
            final m = d.data();
            final uid = (m['uid'] as String?) ?? d.id;
            final fullName = (m['fullName'] as String?) ?? 'Officer';
            final email = (m['email'] as String?) ?? '';
            final role = (m['role'] as String?) ?? 'user';
            final isSelf = uid == widget.currentUid;
            final ts = m['createdAt'] as Timestamp?;
            final joined = ts == null
                ? ''
                : DateFormat('d MMM y').format(ts.toDate());

            return ListTile(
              leading: Icon(
                role == 'admin' ? Icons.admin_panel_settings : Icons.person,
                color: role == 'admin' ? const Color(0xFFE74C3C) : null,
              ),
              title: Text('$fullName${isSelf ? ' (You)' : ''}'),
              subtitle: Text(
                '$email | ${role == 'admin' ? 'Administrator' : 'Standard User'}${joined.isNotEmpty ? ' | $joined' : ''}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit),
                    tooltip: 'Edit Name & Email',
                    onPressed: () =>
                        editUserDialog(context, uid, fullName, email),
                  ),
                  TextButton(
                    onPressed: isSelf
                        ? null
                        : () => Db.updateUserRole(
                              uid,
                              role == 'admin' ? 'user' : 'admin',
                            ),
                    child: Text(
                      role == 'admin' ? 'Set to User' : 'Promote to Admin',
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
