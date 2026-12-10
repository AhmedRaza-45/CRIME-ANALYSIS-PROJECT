# Sentinel Crime Analytics — Flutter & Firebase App

Complete Flutter & Dart conversion of the Crime Analysis and Safety Dashboard, pre-wired to Firebase project `exalted-bay-1n2tx` and Firestore database `ai-studio-d1c52365-725c-4b55-95cd-19a47f3c21f7`.

## Included Screens & Features
- **Authentication (`lib/login_page.dart`)**: Validated Email/Password Sign In & Registration + Google Sign-In on Web.
- **Dashboard (`lib/dashboard_page.dart`)**: City, Crime Type, Severity, and Date Range filters, High-Risk Area alert banner (`>= 10` incidents), 4 KPI cards, Bar/Pie/Line `fl_chart` visualizations, and 1-click sample dataset seeding for admins.
- **Crimes (`lib/crimes_page.dart`)**: Search, status filtering, officer assignment, and validated Add/Edit/Delete forms (admin-only mutations).
- **Suspects (`lib/suspects_page.dart`)**: Search, status filtering, linked crime selector, and validated Add/Edit/Delete forms.
- **Officers (`lib/officers_page.dart`)**: Search, city filter, and validated Add/Edit/Delete forms.
- **Reports (`lib/reports_page.dart`)**: 2-page PDF report export (`pdf` + `printing`) and Firestore audit log.
- **User Roles (`lib/users_page.dart`)**: Admin-only user management to edit names/emails and promote/demote roles.

## Run in Chrome (No Android Studio Needed)
```bash
cd flutter_app
flutter pub get
flutter run -d chrome
```

> **Note on Email/Password Login:** If you use Email/Password sign-in, enable the **Email/Password** provider in Firebase Console -> Authentication -> Sign-in method. Google Sign-In works immediately.
