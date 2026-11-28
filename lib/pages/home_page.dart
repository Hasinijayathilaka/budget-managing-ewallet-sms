import 'package:flutter/material.dart';

class HomePage extends StatelessWidget {
  static const Color primaryColor = Color(0xFF3B5998); // Deep Blue
  static const Color secondaryColor = Color(0xFF8B9DC3); // Soft Blue
  static const Color backgroundGradientStart = Color(0xFFE3EDF9);
  static const Color backgroundGradientEnd = Color(0xFFC9D6F2);
  static const Color textPrimary = Color(0xFF1C2331);
  static const Color textSecondary = Color(0xFF576675);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [backgroundGradientStart, backgroundGradientEnd],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Icon with shadow for depth
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.8),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 8,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    padding: EdgeInsets.all(24),
                    child: Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 90,
                      color: primaryColor,
                    ),
                  ),

                  SizedBox(height: 30),

                  Text(
                    'Welcome to FinTrack',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                      letterSpacing: 0.8,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  SizedBox(height: 14),

                  Text(
                    'Your calm and simple way to manage money.',
                    style: TextStyle(
                      fontSize: 17,
                      color: textSecondary,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  SizedBox(height: 50),

                  ElevatedButton.icon(
                    icon: Icon(Icons.login_rounded, size: 22),
                    label: Text(
                      'Login',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      padding:
                          EdgeInsets.symmetric(horizontal: 44, vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 4,
                      shadowColor: primaryColor.withOpacity(0.5),
                    ),
                    onPressed: () {
                      Navigator.pushNamed(context, '/login');
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
