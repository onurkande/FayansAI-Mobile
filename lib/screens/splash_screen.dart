import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../providers/app_provider.dart';
import '../providers/auth_provider.dart';
import '../utils/constants.dart';

/// Splash Screen - Uygulama açılış ekranı
/// İlk açılış kontrolü yapar ve kullanıcıyı uygun sayfaya yönlendirir
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToNextScreen();
  }

  Future<void> _navigateToNextScreen() async {
    // Kısa bir gecikme (splash screen görünsün)
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    final appProvider = context.read<AppProvider>();
    final authProvider = context.read<AuthProvider>();

    // İlk açılış kontrolü
    if (appProvider.isFirstLaunch) {
      context.go(AppConstants.routeOnboarding);
      return;
    }

    // Giriş yapılmış mı kontrolü
    if (authProvider.isAuthenticated) {
      context.go(AppConstants.routeHome);
    } else {
      context.go(AppConstants.routeLogin);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo veya ikon
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.bathroom_outlined,
                size: 60,
                color: Colors.blue.shade700,
              ),
            ),
            const SizedBox(height: 24),
            // Uygulama adı
            const Text(
              'Fayansai',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Banyonuzu hayal edin',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 48),
            // Loading indicator
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
            ),
          ],
        ),
      ),
    );
  }
}

