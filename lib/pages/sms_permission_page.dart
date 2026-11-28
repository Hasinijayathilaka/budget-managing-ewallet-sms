import 'package:flutter/material.dart';
import 'sms_service.dart'; // Your existing SmsService class

class SmsPermissionPage extends StatefulWidget {
  const SmsPermissionPage({Key? key}) : super(key: key);

  @override
  _SmsPermissionPageState createState() => _SmsPermissionPageState();
}

class _SmsPermissionPageState extends State<SmsPermissionPage> {
  final SmsService smsService = SmsService();
  String statusMessage = 'Press the button to read SMS';

  Future<bool> showSmsConsentDialog(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('SMS Access Required'),
            content: const Text(
                'We need access to your SMS messages to help manage your finances securely. Only SMS related to banking will be accessed.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Decline'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Allow'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> requestSmsPermissionAndRead() async {
    bool consentGiven = await showSmsConsentDialog(context);

    if (!consentGiven) {
      setState(() {
        statusMessage = 'Permission denied by user.';
      });
      return;
    }

    try {
      final messages = await smsService.readAllSms();
      setState(() {
        statusMessage = 'Read ${messages.length} messages.';
      });
      // You can process messages here or send them to your server
    } catch (e) {
      setState(() {
        statusMessage = 'Error reading SMS: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SMS Permission Example')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(statusMessage),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: requestSmsPermissionAndRead,
                child: const Text('Request SMS Permission & Read SMS'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
