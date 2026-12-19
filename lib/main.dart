import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'login.dart';
import 'register.dart';
import 'dashboard.dart';
import 'student_management.dart';
import 'absence_management.dart';
import 'department_management.dart';
import 'class_management.dart';
import 'absence_prevision.dart';
import 'class_effectif.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Scolarité ISETN',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginPage(),
        '/register': (context) => const RegisterPage(),
        '/dashboard': (context) => const DashboardPage(),
        '/students': (context) => const StudentManagementPage(),
        '/absences': (context) => const AbsenceManagementPage(),
        '/departments': (context) => const DepartmentManagementPage(),
        '/classes': (context) => const ClassManagementPage(),
        '/absence-prevision': (context) => const AbsencePrevisionPage(),
        '/class-effectif': (context) => const ClassEffectifPage(),
      },
    );
  }
}
