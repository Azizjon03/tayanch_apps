import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import '../helper/router/app_router.dart';
import '../services/environment_manager.dart';
import '../services/storage_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_loading.dart';

@RoutePage()
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  final StorageService _storageService = StorageService();
  final EnvironmentManager _envManager = EnvironmentManager();
  Timer? _longPressTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkToken());
  }

  Future<void> _checkToken() async {
    try {
      final token = await _storageService
          .getToken()
          .timeout(const Duration(seconds: 10), onTimeout: () => null);
      if (!mounted) return;
      context.router
          .replace(token != null ? const HomeRoute() : const LoginRoute());
    } catch (_) {
      if (!mounted) return;
      context.router.replace(const LoginRoute());
    }
  }

  void _onLongPressStart() {
    final start = DateTime.now().millisecondsSinceEpoch;
    _longPressTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final elapsed = DateTime.now().millisecondsSinceEpoch - start;
      if (elapsed >= 3000) {
        timer.cancel();
        _showEnvironmentDialog();
      }
    });
  }

  void _onLongPressEnd() => _longPressTimer?.cancel();

  Future<void> _showEnvironmentDialog() async {
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Test Menu'),
        content: Text('Current mode: ${_envManager.currentMode}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _envManager.toggleMode();
              if (!context.mounted) return;
              Navigator.pop(context);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Switched to ${_envManager.currentMode} mode'),
                  backgroundColor:
                      _envManager.isTestMode ? Colors.orange : Colors.green,
                ),
              );
            },
            child: Text(
              _envManager.isTestMode
                  ? 'Switch to Production'
                  : 'Switch to Test',
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _longPressTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: GestureDetector(
        onLongPressStart: (_) => _onLongPressStart(),
        onLongPressEnd: (_) => _onLongPressEnd(),
        child: SizedBox.expand(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 104,
                width: 104,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.gold, width: 1.2),
                ),
                alignment: Alignment.center,
                child: ClipOval(
                  child: Image.asset(
                    'assets/app_logo/sguard.jpg',
                    height: 104,
                    width: 104,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              Text('SGuard', style: AppTextStyles.headlineLarge),
              const SizedBox(height: AppSpacing.huge),
              const AppLoading(),
            ],
          ),
        ),
      ),
    );
  }
}
