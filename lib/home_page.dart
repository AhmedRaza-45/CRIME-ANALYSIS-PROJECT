import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'main.dart';
import 'services/db.dart';
import 'dashboard_page.dart';
import 'crimes_page.dart';
import 'suspects_page.dart';
import 'officers_page.dart';
import 'reports_page.dart';
import 'users_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  bool ready = false;
  Map<String, dynamic> profile = {};

  @override
  void initState() {
    super.initState();
    _initSession();
  }

  Future<void> _initSession() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      profile = await Db.ensureUserProfile(user);
    }
    if (mounted) setState(() => ready = true);
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (!ready || user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: Db.users.doc(user.uid).snapshots(),
      builder: (context, snap) {
        final liveData = snap.data?.data() ?? profile;
        final isAdmin = liveData['role'] == 'admin';
        final fullName = (liveData['fullName'] as String?) ?? 'Officer';
        final email = (liveData['email'] as String?) ?? (user.email ?? '');

        final pages = <Widget>[
          DashboardPage(isAdmin: isAdmin),
          CrimesPage(isAdmin: isAdmin),
          SuspectsPage(isAdmin: isAdmin),
          OfficersPage(isAdmin: isAdmin),
          ReportsPage(isAdmin: isAdmin, userEmail: email),
          if (isAdmin) UsersPage(currentUid: user.uid),
        ];

        final destinations = <NavigationDestination>[
          const NavigationDestination(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          const NavigationDestination(icon: Icon(Icons.warning_amber), label: 'Crimes'),
          const NavigationDestination(icon: Icon(Icons.person_search), label: 'Suspects'),
          const NavigationDestination(icon: Icon(Icons.badge), label: 'Officers'),
          const NavigationDestination(icon: Icon(Icons.picture_as_pdf), label: 'Reports'),
          if (isAdmin)
            const NavigationDestination(icon: Icon(Icons.group), label: 'User Roles'),
        ];

        final safeTab = tab >= pages.length ? 0 : tab;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              isAdmin ? 'Sentinel Crime Analytics (Admin)' : 'Sentinel Crime Analytics',
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Center(
                  child: Text(
                    fullName,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
              IconButton(
                icon: Icon(
                  appThemeMode.value == ThemeMode.dark
                      ? Icons.light_mode
                      : Icons.dark_mode,
                ),
                tooltip: 'Toggle theme',
                onPressed: () {
                  appThemeMode.value = appThemeMode.value == ThemeMode.dark
                      ? ThemeMode.light
                      : ThemeMode.dark;
                },
              ),
              IconButton(
                icon: const Icon(Icons.logout),
                tooltip: 'Sign Out',
                onPressed: () => FirebaseAuth.instance.signOut(),
              ),
            ],
          ),
          body: pages[safeTab],
          bottomNavigationBar: NavigationBar(
            selectedIndex: safeTab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: destinations,
          ),
        );
      },
    );
  }
}
