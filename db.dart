import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

class Db {
  static const String databaseId =
      'ai-studio-d1c52365-725c-4b55-95cd-19a47f3c21f7';
  static const String bootstrappedAdminEmail = 'zarakhandk400@gmail.com';

  static final FirebaseFirestore _f = FirebaseFirestore.instanceFor(
    app: Firebase.app(),
    databaseId: databaseId,
  );

  static CollectionReference<Map<String, dynamic>> get users =>
      _f.collection('users');
  static CollectionReference<Map<String, dynamic>> get crimes =>
      _f.collection('crimes');
  static CollectionReference<Map<String, dynamic>> get suspects =>
      _f.collection('suspects');
  static CollectionReference<Map<String, dynamic>> get officers =>
      _f.collection('officers');
  static CollectionReference<Map<String, dynamic>> get reports =>
      _f.collection('reports');

  static const cities = ['Abbottabad', 'Haripur', 'Mansehra'];
  static const types = [
    'Robbery',
    'Assault',
    'Burglary',
    'Car Theft',
    'Fraud',
    'Kidnapping',
  ];
  static const severities = ['Low', 'Medium', 'High'];
  static const statuses = ['Open', 'Investigating', 'Closed'];
  static const suspectGenders = ['Male', 'Female'];
  static const suspectStatuses = ['Wanted', 'Arrested', 'Released'];

  static String get currentUid => FirebaseAuth.instance.currentUser!.uid;

  static Future<bool> isAdmin() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    final d = await users.doc(user.uid).get();
    return d.data()?['role'] == 'admin';
  }

  static Future<Map<String, dynamic>> ensureUserProfile(
    User user, {
    String? preferredName,
  }) async {
    final ref = users.doc(user.uid);
    final snap = await ref.get();
    final isBootstrapAdmin = user.emailVerified &&
        (user.email?.toLowerCase() == bootstrappedAdminEmail.toLowerCase());

    if (snap.exists) {
      final data = snap.data()!;
      var fullName = (data['fullName'] as String?) ?? 'Officer';
      var email = (data['email'] as String?) ?? (user.email ?? '');
      final updates = <String, dynamic>{};

      if (user.email?.toLowerCase() == bootstrappedAdminEmail.toLowerCase()) {
        if (fullName.trim().toLowerCase() == 'zara khan') {
          fullName = 'Ahmed Raza';
          updates['fullName'] = fullName;
        }
        if (email.trim().toLowerCase() == bootstrappedAdminEmail.toLowerCase()) {
          email = 'ahmedraza@gmail.com';
          updates['email'] = email;
        }
        if (updates.isNotEmpty) {
          await ref.update(updates);
        }
      }

      return {
        ...data,
        'fullName': fullName,
        'email': email,
      };
    }

    final role = isBootstrapAdmin ? 'admin' : 'user';
    final rawName = (preferredName ??
            (isBootstrapAdmin ? 'Ahmed Raza' : user.displayName) ??
            user.email?.split('@').first ??
            'Officer')
        .trim();
    final fullName =
        rawName.toLowerCase() == 'zara khan' ? 'Ahmed Raza' : rawName;
    final email = isBootstrapAdmin
        ? 'ahmedraza@gmail.com'
        : (user.email ?? '${user.uid}@local.user').trim();

    final payload = {
      'uid': user.uid,
      'fullName': fullName,
      'email': email,
      'role': role,
      'createdAt': FieldValue.serverTimestamp(),
    };

    await ref.set(payload);
    return payload;
  }

  static Future<void> updateUserRole(String uid, String role) async {
    await users.doc(uid).update({'role': role});
  }

  static Future<void> updateUserDetails(
    String uid,
    String fullName,
    String email,
  ) async {
    await users.doc(uid).update({
      'fullName': fullName.trim(),
      'email': email.trim(),
    });
  }

  static Future<void> seedSampleDataset() async {
    final snap = await crimes.limit(1).get();
    if (snap.docs.isNotEmpty) return;

    final uid = currentUid;
    final areas = {
      'Abbottabad': ['Mandian', 'Supply Bazar', 'Nawan Shehr'],
      'Haripur': ['Khalabat', 'Ghazi', 'Sarai Saleh'],
      'Mansehra': ['Shinkiari', 'Balakot', 'Oghi'],
    };
    final ranks = ['Inspector', 'Sub-Inspector', 'DSP', 'ASI', 'SP', 'SHO'];
    final names = [
      'Ali Khan',
      'Usman Shah',
      'Bilal Ahmed',
      'Imran Abbasi',
      'Zahid Mehmood',
      'Faisal Raza',
    ];

    final b1 = _f.batch();
    final officerIds = <String>[];
    for (int i = 0; i < 6; i++) {
      final ref = officers.doc();
      officerIds.add(ref.id);
      b1.set(ref, {
        'fullName': names[i],
        'badgeNumber': 'B-10${i + 1}',
        'rank': ranks[i],
        'city': cities[i % 3],
        'phone': '0300123456$i',
        'visibility': 'department',
        'createdBy': uid,
      });
    }

    final now = DateTime.now();
    final crimeIds = <String>[];
    for (int i = 0; i < 36; i++) {
      final isHotspot = i < 11;
      final city = isHotspot ? 'Abbottabad' : cities[i % 3];
      final list = areas[city]!;
      final area = isHotspot ? 'Mandian' : list[(i ~/ 3) % list.length];
      final ref = crimes.doc();
      crimeIds.add(ref.id);
      b1.set(ref, {
        'type': types[i % types.length],
        'area': area,
        'city': city,
        'officerId': officerIds[i % officerIds.length],
        'severity': severities[(i * 7) % 3],
        'status': statuses[(i * 5) % 3],
        'date': Timestamp.fromDate(now.subtract(Duration(days: (i * 9) % 330))),
        'visibility': 'department',
        'createdBy': uid,
      });
    }
    await b1.commit();

    final b2 = _f.batch();
    const suspectNames = [
      'Tariq Javed',
      'Salman Qureshi',
      'Kamran Niazi',
      'Waqas Gul',
      'Nadeem Akhtar',
      'Sajid Malik',
      'Rizwan Yousaf',
      'Asadullah Khan',
      'Farhan Siddiqui',
      'Hamza Afridi',
      'Zeeshan Mughal',
      'Adeel Bhatti',
      'Yasir Tanoli',
      'Junaid Lodhi',
      'Babar Swati',
    ];
    for (int i = 0; i < 15; i++) {
      b2.set(suspects.doc(), {
        'crimeId': crimeIds[i],
        'fullName': suspectNames[i],
        'age': 21 + ((i * 3) % 28),
        'gender': i % 5 == 0 ? 'Female' : 'Male',
        'status': suspectStatuses[i % suspectStatuses.length],
        'visibility': 'department',
        'createdBy': uid,
      });
    }
    await b2.commit();
  }
}
