import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'sms_service.dart';

final smsService = SmsService();

Future<void> fetchAndSendSmsToServer() async {
  try {
    final messages = await smsService.readAllSms();

    final smsList = messages
        .map((sms) => sms.body)
        .where((body) => body != null && body.isNotEmpty)
        .cast<String>()
        .toList();

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception("User not logged in");

    final idToken = await user.getIdToken();

    final response = await http
        .post(
          Uri.parse("https://1509bd052dbc.ngrok-free.app/parse_sms_bulk"),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $idToken', // Firebase auth header
          },
          body: jsonEncode({'sms_list': smsList}),
        )
        .timeout(Duration(seconds: 10));

    if (response.statusCode == 200) {
      print("Server Response: ${response.body}");
    } else {
      print("Failed to send SMS data. Status: ${response.statusCode}");
    }
  } catch (e) {
    print("Error sending SMS: $e");
  }
}
