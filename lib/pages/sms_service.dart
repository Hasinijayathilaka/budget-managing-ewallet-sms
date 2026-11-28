import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:telephony/telephony.dart';
import 'package:http/http.dart' as http;

class SmsService {
  final Telephony telephony = Telephony.instance;

  Future<List<SmsMessage>> readAllSms() async {
    final bool? permissionsGranted =
        await telephony.requestPhoneAndSmsPermissions;

    if (permissionsGranted != true) {
      throw Exception("SMS permission not granted");
    }

    final List<SmsMessage> messages = await telephony.getInboxSms(
      columns: [
        SmsColumn.ADDRESS,
        SmsColumn.BODY,
        SmsColumn.DATE,
        SmsColumn.DATE_SENT,
      ],
      sortOrder: [OrderBy(SmsColumn.DATE, sort: Sort.DESC)],
    );

    return messages;
  }
}

class SmsSender {
  final String backendUrl;

  SmsSender({required this.backendUrl});

  Future<void> sendSmsList(List<SmsMessage> messages) async {
    final smsList = messages.map((msg) {
      final timestamp = DateTime.fromMillisecondsSinceEpoch(
        msg.date ?? msg.dateSent ?? 0,
      ).toIso8601String();

      return {
        "text": msg.body ?? "",
        "timestamp": timestamp,
      };
    }).toList();

    final response = await http.post(
      Uri.parse(backendUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({"sms_list": smsList}),
    );

    if (response.statusCode == 200) {
      print("\u2705 Backend Response: \${response.body}");
    } else {
      print("\u274C Failed to send SMS list: \${response.statusCode}");
      throw Exception('Failed to send SMS list');
    }
  }
}

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final SmsService smsService = SmsService();
  final SmsSender smsSender = SmsSender(
    backendUrl: 'https://1509bd052dbc.ngrok-free.app/parse_sms_bulk',
  );

  String status = "Press the button to fetch and send SMS";

  Future<void> fetchAndSendSms() async {
    setState(() {
      status = "Requesting SMS permissions...";
    });

    try {
      final messages = await smsService.readAllSms();
      setState(() {
        status = "Fetched \${messages.length} messages. Sending to backend...";
      });

      await smsSender.sendSmsList(messages);

      setState(() {
        status = "\u2705 SMS sent successfully!";
      });
    } catch (e) {
      setState(() {
        status = "\u274C Error: \$e";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SMS Fetch & Send',
      home: Scaffold(
        appBar: AppBar(
          title: const Text('SMS Fetch & Send'),
        ),
        body: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              Text(
                status,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: fetchAndSendSms,
                child: const Text("Fetch SMS & Send"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
