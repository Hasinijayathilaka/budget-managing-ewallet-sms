import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart'; // Firebase config

// Pages
import 'pages/home_page.dart';
import 'pages/login_page.dart';
import 'pages/signup_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/account_creation_page.dart';
import 'pages/card_detail_page.dart'; // Used with MaterialPageRoute
import 'pages/sms_parser_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(MyApp()); // No const here
}

class MyApp extends StatelessWidget {
  // No const if any children aren't constant
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sri Lankan Bank App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.teal,
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => HomePage(),
        '/login': (context) => LoginPage(),
        '/signup': (context) => SignupPage(),
        '/dashboard': (context) => DashboardPage(),
        '/create_account': (context) => AccountCreationPage(),
        '/parse_sms': (context) => SmsParserPage(),
      },
    );
  }
}
