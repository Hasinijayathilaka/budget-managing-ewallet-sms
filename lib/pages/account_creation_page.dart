import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AccountCreationPage extends StatefulWidget {
  @override
  _AccountCreationPageState createState() => _AccountCreationPageState();
}

class _AccountCreationPageState extends State<AccountCreationPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController cardNumberController = TextEditingController();

  String selectedBank = 'BOC';
  String selectedCardType = 'Debit';

  final List<String> sriLankanBanks = [
    'BOC',
    'Peoples Bank',
    'Sampath',
    'HNB',
    'Commercial Bank',
    'NSB',
    'Seylan',
    'DFCC',
    'NDB',
    'Pan Asia',
    'Union Bank',
    'HSBC Sri Lanka',
  ];

  void submitAccount() {
    if (_formKey.currentState!.validate()) {
      Navigator.pop(context, {
        'bankName': selectedBank,
        'cardType': selectedCardType,
        'cardNumber': cardNumberController.text.trim(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account created successfully!')),
      );
    }
  }

  @override
  void dispose() {
    cardNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;
    final onPrimary = theme.colorScheme.onPrimary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Bank Account'),
        centerTitle: true,
        backgroundColor: primaryColor,
        elevation: 0,
      ),
      backgroundColor: theme.colorScheme.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 12,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Icon and Title
                  Center(
                    child: Column(
                      children: [
                        ShaderMask(
                          shaderCallback: (bounds) => LinearGradient(
                            colors: [primaryColor, Colors.indigo],
                          ).createShader(bounds),
                          child: const Icon(Icons.account_balance_wallet,
                              size: 60, color: Colors.white),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Enter Account Details',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),

                  // Bank Dropdown
                  _buildLabel(context, 'Select Bank'),
                  DropdownButtonFormField<String>(
                    value: selectedBank,
                    icon: const Icon(Icons.keyboard_arrow_down),
                    decoration: _buildInputDecoration(
                      context,
                      icon: Icons.account_balance,
                    ),
                    items: sriLankanBanks
                        .map((bank) => DropdownMenuItem(
                              value: bank,
                              child: Text(bank),
                            ))
                        .toList(),
                    onChanged: (val) => setState(() => selectedBank = val!),
                  ),
                  const SizedBox(height: 20),

                  // Card Type Dropdown
                  _buildLabel(context, 'Card Type'),
                  DropdownButtonFormField<String>(
                    value: selectedCardType,
                    icon: const Icon(Icons.keyboard_arrow_down),
                    decoration: _buildInputDecoration(
                      context,
                      icon: Icons.credit_card,
                    ),
                    items: ['Debit', 'Credit']
                        .map((type) => DropdownMenuItem(
                              value: type,
                              child: Text(type),
                            ))
                        .toList(),
                    onChanged: (val) => setState(() => selectedCardType = val!),
                  ),
                  const SizedBox(height: 20),

                  // Card Number
                  _buildLabel(context, 'Card Number'),
                  TextFormField(
                    controller: cardNumberController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(20),
                    ],
                    decoration: _buildInputDecoration(
                      context,
                      hintText: 'Enter last 5+ digits of card',
                      icon: Icons.numbers,
                    ),
                    style: theme.textTheme.bodyLarge,
                    validator: (value) {
                      if (value == null || value.trim().length < 5) {
                        return 'Please enter at least 5 digits';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 30),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: submitAccount,
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Create Account'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }

  InputDecoration _buildInputDecoration(
    BuildContext context, {
    required IconData icon,
    String? hintText,
  }) {
    return InputDecoration(
      prefixIcon: Icon(icon, color: Theme.of(context).colorScheme.primary),
      hintText: hintText,
      filled: true,
      fillColor: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }
}
