import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:auto_route/annotations.dart';
import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Android system services
import 'package:intl/intl.dart';
import 'package:legal_mobile/helper/demo_mask.dart';
import 'package:legal_mobile/screens/by_pass/by_pass.dart' hide AppColors;
import 'package:legal_mobile/screens/home_page/dashboard_page/widget/shimmer_widget.dart';
import 'package:legal_mobile/screens/notification/notification_page.dart';
import 'package:legal_mobile/screens/region_screen.dart';
import 'package:legal_mobile/screens/search_screen.dart';
import 'package:legal_mobile/screens/tasks_screen.dart';
import 'package:location/location.dart' as loc;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart' as perm;
import 'package:url_launcher/url_launcher.dart';
import '../../../helper/api_helper.dart';
import '../../../helper/colors.dart';
import '../../../helper/db_helper.dart';
import '../../../theme/app_colors.dart' as theme;
import '../../../helper/router/app_router.dart';
import '../../../services/locationGetInfo.dart';
import '../../../services/storage_service.dart';
import '../../contract_list_by_company.dart';
import '../../profile/profile_page.dart';
import '../../obhod_tasks_page.dart';
import 'package:badges/badges.dart' as badges;

@RoutePage()
class MainPage extends StatefulWidget {
  const MainPage({super.key});
  @override
  State<MainPage> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainPage> with WidgetsBindingObserver {
  String address = "loading".tr();
  Map<String, dynamic> portfolioData = {};
  Map<String, dynamic> byPassDetails = {};
  bool _isLoading = true;
  bool _isRefreshing = false;
  late String _name = "Имя пользователя";
  LocationService locationService = LocationService();
  int _unsentFormsCount = 0;
  int _unsentAudiosCount = 0;
  int _unsentChecksCount = 0;

  // Cache timestamps to prevent excessive API calls
  DateTime? _lastPortfolioFetch;
  DateTime? _lastByPassFetch;
  static const _cacheValidityDuration = Duration(minutes: 5);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Android specific initialization optimizations
    _enableAndroidOptimizations();

    // Initialize data in background to prevent UI blocking
    _initializeDataSafely();
  }

  // Enable Android specific performance optimizations
  void _enableAndroidOptimizations() {
    // Enable hardware acceleration for better scrolling
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
      overlays: [SystemUiOverlay.top],
    );

    // Android specific memory optimization
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
    );
  }

  // Safe initialization with proper error handling
  Future<void> _initializeDataSafely() async {
    if (!mounted) return;

    try {
      setState(() => _isLoading = true);

      // 0. Vaqt tekshirish
      await _checkDeviceTime();

      // 1. Form countni birinchi chaqirish
      await _refreshFormCount();

      // Android specific memory optimization
      try {
        final freeMemory = await _checkFreeMemory();
        if (freeMemory < 100) {
          // Less than 100MB free
          print('Low memory detected: ${freeMemory}MB free');
          // Use minimal initialization for low memory devices
          await _minimalInitialization();
          return;
        }
      } catch (e) {
        print('Memory check error: $e');
        // Continue with normal initialization if memory check fails
      }

      // Load critical data in parallel for better performance
      await Future.wait([_getUserInfo(), getByPass()], eagerError: true);

      // Load other data in background without blocking UI
      _loadBackgroundData();
    } catch (e) {
      print('Critical initialization error: $e');
      if (mounted) {
        _showError('Initialization failed: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Add refresh functionality
  Future<void> _refreshData() async {
    if (!mounted || _isRefreshing) return;

    setState(() => _isRefreshing = true);

    try {
      // Force refresh all data
      await Future.wait([
        _getUserInfo(),
        getByPass(forceRefresh: true),
        _fetchPortfolioDataSafely(forceRefresh: true),
      ]);

      await _refreshFormCount();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('data_refreshed_successfully'.tr()),
            duration: const Duration(seconds: 1),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('Refresh error: $e');
      if (mounted) {
        _showError('refresh_failed'.tr());
      }
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  // Check device time against server time
  Future<void> _checkDeviceTime() async {
    try {
      final api = ApiHelper();
      final response = await api.get('/reference/times/get_current_time');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final serverTimeStr = data['result']['now'];

        // Parse server time
        final serverTime = DateTime.parse(serverTimeStr);
        final deviceTime = DateTime.now();

        // Calculate difference in minutes
        final difference = deviceTime.difference(serverTime).inMinutes.abs();

        // If difference is more than 5 minutes, show warning
        if (difference > 5 && mounted) {
          _showTimeWarningDialog();
        }
      }
    } catch (e) {
      debugPrint('Error checking device time: $e');
    }
  }

  void _showTimeWarningDialog() {
    showDialog(
      context: context,
      // prevent tapping outside to dismiss
      barrierDismissible: false,
      builder: (context) => WillPopScope(
        // prevent back button from dismissing the dialog
        onWillPop: () async => false,
        child: AlertDialog(
          title: Row(
            children: [
              Icon(Icons.access_time, color: Colors.orange, size: 28),
              SizedBox(width: 8),
              Text('attention'.tr()),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('time_sync_warning'.tr(), style: TextStyle(fontSize: 16)),
              SizedBox(height: 12),
              Text(
                'time_sync_instruction'.tr(),
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
            ],
          ),
          actions: [
            ElevatedButton.icon(
              onPressed: () async {
                // Do NOT close the dialog here so user cannot dismiss it by the button.
                // Open system settings to allow user to change device time.
                await perm.openAppSettings();
              },
              icon: Icon(Icons.settings),
              label: Text('settings'.tr()),
              style: ElevatedButton.styleFrom(
                backgroundColor: _goldAccent,
                foregroundColor: theme.AppColors.textOnGold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> getByPass({bool forceRefresh = false}) async {
    // Check cache validity
    if (!forceRefresh &&
        _lastByPassFetch != null &&
        DateTime.now().difference(_lastByPassFetch!) < _cacheValidityDuration &&
        byPassDetails.isNotEmpty) {
      print('Using cached bypass data');
      return;
    }

    try {
      final api = ApiHelper();
      final response = await api.get('/agents/get_by_pass_statistics');
      if (response.statusCode == 200) {
        // Handle successful response
        final data = json.decode(response.body);
        print('Bypass statistics fetched: ${data['result']}');
        if (mounted) {
          setState(() {
            byPassDetails = data['result'];
            _lastByPassFetch = DateTime.now();
          });
        }
      } else {
        // Handle error response
        debugPrint('Failed to fetch bypass statistics: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error fetching bypass statistics: $e');
    }
  }

  // Check available memory - Android specific implementation
  Future<double> _checkFreeMemory() async {
    try {
      // Android specific memory check using /proc/meminfo
      final process = await Process.run('cat', ['/proc/meminfo']);
      if (process.exitCode == 0) {
        final memInfo = process.stdout.toString();
        final memAvailable = RegExp(
          r'MemAvailable:\s+(\d+)\s+kB',
        ).firstMatch(memInfo);
        if (memAvailable != null) {
          final availableKB = int.parse(memAvailable.group(1)!);
          return availableKB / 1024; // Convert to MB
        }

        // Fallback method for Android
        final memFree = RegExp(r'MemFree:\s+(\d+)\s+kB').firstMatch(memInfo);
        if (memFree != null) {
          final freeKB = int.parse(memFree.group(1)!);
          return freeKB / 1024; // Convert to MB
        }
      }

      return 500; // Safe default for Android
    } catch (e) {
      print('Android memory check failed: $e');
      return 500; // Safe default
    }
  }

  // Minimal initialization for low memory devices
  Future<void> _minimalInitialization() async {
    try {
      // Only load critical user info
      await _getUserInfo();

      // Show low memory warning
      if (mounted) {
        _showError('Low memory detected. Some features are limited.');
      }
    } catch (e) {
      print('Minimal initialization error: $e');
    }
  }

  // Load non-critical data in background
  void _loadBackgroundData() {
    // Use Future.microtask to avoid blocking UI thread
    Future.microtask(() async {
      try {
        // Only proceed if widget is still mounted
        if (!mounted) return;

        await Future.wait([
          _fetchLocationSafely(),
          _fetchPortfolioDataSafely(),
          _fetchResultSafely(),
        ]);
      } catch (e) {
        print('Background data loading error: $e');
        if (mounted) {
          _showError('Some data could not be loaded');
        }
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    // Handle app lifecycle to prevent memory issues
    switch (state) {
      case AppLifecycleState.paused:
        // App is going to background
        break;
      case AppLifecycleState.resumed:
        // App came back to foreground - refresh data if needed
        if (mounted) {
          _loadBackgroundData();
        }
        break;
      case AppLifecycleState.detached:
        // App is being terminated
        break;
      default:
        break;
    }
  }

  Future<void> fetchResult() async {
    final api = ApiHelper();
    final response = await api.get('/calls/tasks/types?origin=hard');

    if (response.statusCode == 200) {
      final jsonData = jsonDecode(response.body);

      final results = jsonData['result'];
      await DatabaseStatusHelper.instance.insertTaskTranslationsFromApi(
        results,
      );
    } else {
      throw Exception('Failed to load client');
    }
  }

  // Safe wrapper methods with timeout and error handling
  Future<void> _fetchLocationSafely() async {
    try {
      await _fetchLocation().timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          print('Location fetch timeout');
          if (mounted) {
            setState(() => address = "Location timeout");
          }
        },
      );
    } catch (e) {
      print('Location fetch error: $e');
      if (mounted) {
        setState(() => address = "Location unavailable");
      }
    }
  }

  Future<void> _fetchPortfolioDataSafely({bool forceRefresh = false}) async {
    try {
      await _fetchPortfolioData(forceRefresh: forceRefresh).timeout(
        const Duration(seconds: 15),
        onTimeout: () => print('Portfolio data fetch timeout'),
      );
    } catch (e) {
      print('Portfolio data fetch error: $e');
    }
  }

  Future<void> _fetchResultSafely() async {
    try {
      await fetchResult().timeout(
        const Duration(seconds: 15),
        onTimeout: () => print('Result fetch timeout'),
      );
    } catch (e) {
      print('Result fetch error: $e');
    }
  }

  Future<void> _fetchLocation({int retryCount = 0}) async {
    final loc.Location location = loc.Location();
    const int maxRetries = 3;
    try {
      if (!await location.serviceEnabled() &&
          !await location.requestService()) {
        print("Location xizmati o'chirilgan.");
        return;
      }
      final loc.PermissionStatus permissionStatus = await location
          .hasPermission();
      if (permissionStatus == loc.PermissionStatus.denied) {
        final loc.PermissionStatus requestedPermission = await location
            .requestPermission();
        if (requestedPermission != loc.PermissionStatus.granted) {
          _showPermissionDialog();
          return;
        }
      } else if (permissionStatus == loc.PermissionStatus.deniedForever) {
        _showPermissionDialog();
        return;
      }

      // Location olish
      await _getLocationAndSetAddress(location);
    } catch (e) {
      print('Location olishda xatolik: $e');

      if (retryCount < maxRetries) {
        print("Qayta urinish... (${retryCount + 1})");

        // 5 soniyadan keyin qayta urinish (40 soniya emas)
        await Future.delayed(const Duration(seconds: 5));
        await _fetchLocation(retryCount: retryCount + 1);
      } else {
        print("Max urinishlar soniga yetdi.");
        if (mounted) {
          setState(() => address = "Location unavailable");
        }
      }
    }
  }

  Future<void> _getLocationAndSetAddress(loc.Location location) async {
    try {
      final loc.LocationData locationData = await location.getLocation();

      final fetchedAddress = await locationService.getAddressFromCoordinates(
        locationData.latitude!,
        locationData.longitude!,
      );

      setState(() => address = fetchedAddress);
    } catch (e) {
      print('Manzil olishda xatolik: $e');
      rethrow;
    }
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Location ruxsatini berish'),
          content: const Text(
            'Ilova location ma\'lumotlarini olish uchun ruxsat talab qiladi. '
            'Sozlamalarga o‘tib, ruxsat bering.',
          ),
          actions: [
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                await perm.openAppSettings();

                if (await perm.Permission.locationWhenInUse.status.isGranted ||
                    await perm.Permission.locationAlways.status.isGranted) {
                  _fetchLocation(); // Ruxsat berilgan bo‘lsa, location olishni davom ettiramiz
                } else {
                  print('Foydalanuvchi ruxsat bermadi');
                }
              },
              child: const Text('Sozlamalarga o‘tish'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _fetchPortfolioData({bool forceRefresh = false}) async {
    // Check cache validity
    if (!forceRefresh &&
        _lastPortfolioFetch != null &&
        DateTime.now().difference(_lastPortfolioFetch!) <
            _cacheValidityDuration &&
        portfolioData.isNotEmpty) {
      print('Using cached portfolio data');
      return;
    }

    try {
      final api = ApiHelper();
      final response = await api.get('/agents/current_amount');
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (mounted) {
          setState(() {
            portfolioData = data;
            _lastPortfolioFetch = DateTime.now();
          });
        }
      }
    } catch (e) {
      print('Error fetching portfolio data: $e');
    }
  }

  String _formatCurrency(dynamic amount) {
    try {
      if (amount == null) return '0';

      // Handle different types safely
      final double parsedAmount;
      if (amount is String) {
        if (amount.isEmpty) return '0';
        parsedAmount = double.tryParse(amount) ?? 0.0;
      } else if (amount is num) {
        parsedAmount = amount.toDouble();
      } else {
        return '0';
      }

      // Format with proper number formatting
      final formatter = NumberFormat('#,##0', 'en_US');
      return formatter.format(parsedAmount).replaceAll(',', ' ');
    } catch (e) {
      print('Currency formatting error: $e');
      return '0';
    }
  }

  void getToken() async {
    String? token = await FirebaseMessaging.instance.getToken();
    final api = ApiHelper();
    if (token != null) {
      print("FCM Token: $token");
      final firebaseToken = await api.patch('/firebase/update_fcm_token', {
        "fcm_token": token,
      });
      if (firebaseToken.statusCode == 200) {
        print('Firebase token updated');
      } else {
        print('Error updating firebase token: ${firebaseToken.statusCode}');
      }
    } else {
      print("FCM Token mavjud emas.");
    }
  }

  void showLoggedOutDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text("attention".tr()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("account_block".tr()),
            const SizedBox(height: 8),
            Text(
              message,
              style: TextStyle(
                color: Colors.red[700],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () async {
              // Clear storage and logout
              final store = StorageService();
              await store.deleteUser();
              await store.deleteToken();

              // Navigate to login page using AutoRoute
              if (context.mounted) {
                print('work');
                context.router.navigate(const LoginRoute());
              }
            },
            child: Text("logout".tr()),
          ),
        ],
      ),
    );
  }

  Future<void> _getUserInfo() async {
    final store = StorageService();
    final api = ApiHelper();
    final String dataBaseUrl = ApiHelper.dataBaseUrl;

    try {
      // Add timeout to prevent hanging
      final response = await api
          .get(
            "/users/me",
            queryParameters: {
              'unsent_bypass': _unsentFormsCount.toString(),
              'unsent_audios': _unsentAudiosCount.toString(),
              'unsent_checks': _unsentChecksCount.toString(),
            },
          )
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              throw Exception('User info request timeout');
            },
          );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final result = data['result'];
        print('User info retrieved successfully: $result');

        // Save user data
        await store.saveUser(result);

        // Update FCM token if needed (non-blocking)
        if (result['fcm_token'] == null) {
          Future.microtask(() => getToken());
        }

        _updateUserInfo(result);

        // Check app version (non-blocking)
        final latestAppVersion = result['latest_app_version'];
        final baseUrl = "$dataBaseUrl/storage/public/app/";
        Future.microtask(
          () => checkAppVersion(
            context,
            latestVersion: latestAppVersion['version'],
            updateUrl: baseUrl + latestAppVersion['url'],
          ),
        );
      } else {
        throw Exception("Unexpected status code: ${response.statusCode}");
      }
    } catch (e, stackTrace) {
      print('Error fetching user info: $e');
      print(stackTrace);

      if (mounted) {
        if (e.toString().contains('400')) {
          final errorStr = e.toString();
          String message = '';

          final jsonStart = errorStr.indexOf('{');
          if (jsonStart != -1) {
            final jsonPart = errorStr.substring(jsonStart);
            final data = jsonDecode(jsonPart);
            final errors = data['errors'];
            if (errors is List && errors.isNotEmpty) {
              message = errors[0]['message'] ?? '';
            }
          }
          showLoggedOutDialog(context, message);
        } else {
          // Show internet connection error for other errors
          _showError('no_internet_connection'.tr());
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _updateUserInfo(Map<String, dynamic> user) {
    setState(() {
      _name = user['name'] ?? "Имя пользователя";
    });
  }

  void _showError(String message) {
    try {
      if (!mounted) return;

      // Android optimized error display (including Honor X9C)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.only(bottom: 20, left: 16, right: 16),
          backgroundColor: Colors.red[700], // Android specific styling
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    } catch (e) {
      print('Error showing message: $e');
      print('Error showing message: $e');
    }
  }

  bool isVersionLower(String currentVersion, String latestVersion) {
    List<String> currentParts = currentVersion.split('.');
    List<String> latestParts = latestVersion.split('.');

    for (int i = 0; i < currentParts.length && i < latestParts.length; i++) {
      int currentPart = int.parse(currentParts[i]);
      int latestPart = int.parse(latestParts[i]);
      // Versiyalarni solishtiramiz

      if (currentPart < latestPart) {
        return true;
      } else if (currentPart > latestPart) {
        return false;
      }
    }

    // Agar barcha qismlar teng bo‘lsa, versiyalar teng
    // Agar latestVersion uzunroq bo‘lsa, u yangiroq deb hisoblash mumkin
    return latestParts.length > currentParts.length;
  }

  bool isForceUpdateNeeded(String currentVersion, String latestVersion) {
    List<int> currentParts = currentVersion.split('.').map(int.parse).toList();
    List<int> latestParts = latestVersion.split('.').map(int.parse).toList();

    for (int i = 0; i < 3; i++) {
      if (latestParts[i] > currentParts[i]) {
        return true;
      } else if (latestParts[i] < currentParts[i]) {
        return false;
      }
    }

    return false;
  }

  Future<void> checkAppVersion(
    BuildContext context, {
    required String latestVersion,
    required String updateUrl,
  }) async {
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    String currentVersion = packageInfo.version;
    bool forceUpdate = isForceUpdateNeeded(currentVersion, latestVersion);
    if (isVersionLower(currentVersion, latestVersion)) {
      if (forceUpdate) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) {
            return AlertDialog(
              title: Text('update'.tr()),
              content: Text('update_message'.tr()),
              actions: [
                TextButton(
                  child: Text('download'.tr()),
                  onPressed: () async {
                    final Uri uri = Uri.parse(updateUrl);
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
                ),
              ],
            );
          },
        );
      } else {
        showDialog(
          context: context,
          barrierDismissible: true,
          builder: (context) {
            return AlertDialog(
              title: Text('update'.tr()),
              content: Text('update_message'.tr()),
              actions: [
                TextButton(
                  child: Text('download'.tr()),
                  onPressed: () async {
                    final Uri uri = Uri.parse(updateUrl);
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
                ),
                TextButton(
                  child: Text('next'.tr()),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
              ],
            );
          },
        );
      }
    }
  }

  static const Color _gradientStart = theme.AppColors.navy;
  static const Color _gradientEnd = theme.AppColors.surfaceElevated;
  static const Color _surfaceColor = theme.AppColors.background;
  static const Color _cardColor = theme.AppColors.surface;
  static const Color _goldAccent = theme.AppColors.gold;
  static const Color _successColor = theme.AppColors.success;
  static const Color _pendingColor = theme.AppColors.warning;
  static const Color _rejectedColor = theme.AppColors.error;
  static const Color _subtleDivider = theme.AppColors.divider;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: _surfaceColor,
        body: _isLoading ? const DashboardShimmer() : _buildContent(),
        resizeToAvoidBottomInset: false,
      ),
    );
  }

  Widget _buildContent() {
    return RefreshIndicator(
      onRefresh: _refreshData,
      color: _goldAccent,
      backgroundColor: _cardColor,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _buildHeader()),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Column(
                children: [
                  _buildPortfolioCard(),
                  const SizedBox(height: 16),
                  _buildStatsRow(),
                  const SizedBox(height: 16),
                  _buildCompanySummary(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_gradientStart, _gradientEnd],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            children: [
              Row(
                children: [
                  _buildAvatarButton(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'portfel'.tr(),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildHeaderIcon(
                    icon: Icons.notifications_outlined,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => NotificationListPage(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  _buildHeaderIcon(
                    icon: Icons.search_rounded,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => SearchScreen()),
                      ).then((_) => _refreshFormCount());
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildLocationBadge(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarButton() {
    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => ProfileScreen()),
        );
        if (result == true) {
          setState(() {
            DatabaseHelperThree.instance.fetchAllForms();
          });
        } else {
          setState(() {
            DatabaseHelperThree.instance.fetchAllForms();
          });
        }
        _refreshFormCount();
      },
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.4),
            width: 2,
          ),
        ),
        child: CircleAvatar(
          radius: 20,
          backgroundColor: Colors.white.withValues(alpha: 0.18),
          foregroundColor: Colors.white,
          child: Text(
            _getInitials(_name),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderIcon({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  Future<void> _refreshFormCount() async {
    try {
      final formsCount = await DatabaseHelperThree.instance.getFormCount();
      final audios = await DatabaseHelperFour.instance.getUnuploadedAudios();
      final checks = await DatabaseHelperCheckFiles.instance
          .fetchUnsyncedCheckFiles();

      if (mounted) {
        setState(() {
          _unsentFormsCount = formsCount;
          _unsentAudiosCount = audios.length;
          _unsentChecksCount = checks.length;
        });
      }
    } catch (e) {
      debugPrint('Error refreshing form count: $e');
    }
  }

  String _getInitials(String? fullName) {
    if (fullName == null || fullName.trim().isEmpty) return '';
    final names = fullName.trim().split(' ').where((n) => n.isNotEmpty).toList();
    if (names.isEmpty) return '';
    return names.length > 1
        ? '${names[0][0]}${names[1][0]}'.toUpperCase()
        : names[0][0].toUpperCase();
  }

  Widget _buildLocationBadge() {
    final bool loadingAddress = address == "Загрузка..." ||
        address == "loading".tr() ||
        address == "Location timeout" ||
        address == "Location unavailable";

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          if (loadingAddress)
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          else
            const Icon(Icons.location_on_rounded,
                size: 18, color: Colors.white),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              address,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortfolioCard() {
    final dynamic rawAmount = portfolioData['all_amount'];
    final double amount = rawAmount is num
        ? rawAmount.toDouble()
        : double.tryParse(rawAmount?.toString() ?? '') ?? 0;
    final clients = portfolioData['all_clients']?.toString() ?? '0';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _subtleDivider, width: 0.5),
        boxShadow: [
          BoxShadow(
            color: _goldAccent.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_gradientStart, _gradientEnd],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'portfel'.tr(),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.subTextColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$clients ${'contracts'.tr()}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textColorBlack,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: amount),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: _formatCurrency(value),
                      style: const TextStyle(
                        color: AppColors.textColorBlack,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const TextSpan(
                      text: '  UZS',
                      style: TextStyle(
                        color: AppColors.subTextColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          const Divider(height: 1, color: _subtleDivider),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildQuickAction(
                  icon: Icons.description_rounded,
                  label: 'contracts'.tr(),
                  color: _goldAccent,
                  onTap: () => _onActionTap('contract'),
                ),
              ),
              Expanded(
                child: _buildQuickAction(
                  icon: Icons.hourglass_bottom_rounded,
                  label: 'proses_contracts'.tr(),
                  color: _pendingColor,
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('in_development'.tr())),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textColorBlack,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    if (byPassDetails.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: _buildStatsCard(
        title: 'statistic_bypass'.tr(),
        data: byPassDetails,
        icon: Icons.route_rounded,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ByPassPage()),
        ),
      ),
    );
  }

  Widget _buildStatsCard({
    required String title,
    required Map<String, dynamic> data,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final accepted = (data['accepted'] as num?)?.toInt() ?? 0;
    final pending = (data['pending'] as num?)?.toInt() ?? 0;
    final rejected = (data['rejected'] as num?)?.toInt() ?? 0;
    final total = accepted + pending + rejected;
    final acceptedPct =
        total == 0 ? 0.0 : (accepted / total * 100).clamp(0.0, 100.0);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _subtleDivider, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: _goldAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: _goldAccent, size: 16),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textColorBlack,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Center(
              child: SizedBox(
                width: 110,
                height: 110,
                child: CustomPaint(
                  painter: _DonutPainter(
                    accepted: accepted.toDouble(),
                    pending: pending.toDouble(),
                    rejected: rejected.toDouble(),
                    acceptedColor: _successColor,
                    pendingColor: _pendingColor,
                    rejectedColor: _rejectedColor,
                    trackColor: _subtleDivider,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${acceptedPct.toStringAsFixed(0)}%',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textColorBlack,
                          ),
                        ),
                        Text(
                          '$total',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.subTextColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            _buildLegendRow(
              color: _successColor,
              label: 'accepted'.tr(),
              count: accepted,
            ),
            const SizedBox(height: 6),
            _buildLegendRow(
              color: _pendingColor,
              label: 'pending'.tr(),
              count: pending,
            ),
            const SizedBox(height: 6),
            _buildLegendRow(
              color: _rejectedColor,
              label: 'rejected'.tr(),
              count: rejected,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendRow({
    required Color color,
    required String label,
    required int count,
  }) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.subTextColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          '$count',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textColorBlack,
          ),
        ),
      ],
    );
  }

  Widget _buildCompanySummary() {
    if (portfolioData.isEmpty || portfolioData['company_data'] == null) {
      return const SizedBox.shrink();
    }

    final List<Map<String, dynamic>> companies =
        List<Map<String, dynamic>>.from(portfolioData['company_data']);

    if (companies.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
            child: Row(
              children: [
                const Icon(
                  Icons.apartment_rounded,
                  size: 18,
                  color: AppColors.textColorBlack,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'portfolio_by_organizations'.tr(),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textColorBlack,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _goldAccent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${companies.length}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _goldAccent,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ...companies.map(_buildCompanyCard),
        ],
      ),
    );
  }

  Widget _buildCompanyCard(Map<String, dynamic> company) {
    final String name = DemoMask.company(company['name']) ?? '';
    final String amount = company['amount']?.toString() ?? '0';
    final String acceptedAmount = company['accepted_amount']?.toString() ?? '0';
    final String clients = company['client']?.toString() ?? '0';
    final String acceptedClients =
        company['accepted_client']?.toString() ?? '0';

    final double amountNum = double.tryParse(amount) ?? 0;
    final double acceptedNum = double.tryParse(acceptedAmount) ?? 0;
    final double progress =
        amountNum > 0 ? (acceptedNum / amountNum).clamp(0.0, 1.0) : 0.0;
    final int progressPct = (progress * 100).round();

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ContractScreen(company: company),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _subtleDivider, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textColorBlack,
                      height: 1.3,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: progress >= 0.7
                          ? [_successColor, _successColor.withValues(alpha: 0.7)]
                          : [_gradientStart, _gradientEnd],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$progressPct%',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 8,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: progress),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  builder: (_, value, _) => LinearProgressIndicator(
                    value: value,
                    backgroundColor: _subtleDivider,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      progress >= 0.7 ? _successColor : _goldAccent,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildCompanyMetric(
                    label: 'portfel'.tr(),
                    amount: amount,
                    count: clients,
                    align: CrossAxisAlignment.start,
                  ),
                ),
                Container(
                  width: 1,
                  height: 36,
                  color: _subtleDivider,
                ),
                Expanded(
                  child: _buildCompanyMetric(
                    label: 'accepted'.tr(),
                    amount: acceptedAmount,
                    count: acceptedClients,
                    align: CrossAxisAlignment.end,
                    highlight: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompanyMetric({
    required String label,
    required String amount,
    required String count,
    required CrossAxisAlignment align,
    bool highlight = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(
        left: align == CrossAxisAlignment.start ? 0 : 12,
        right: align == CrossAxisAlignment.end ? 0 : 12,
      ),
      child: Column(
        crossAxisAlignment: align,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.subTextColor,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${_formatCurrency(amount)} UZS',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: highlight ? _successColor : AppColors.textColorBlack,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$count ${'client'.tr()}',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.subTextColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  String safeCastToString(dynamic value) {
    return value?.toString() ?? '';
  }

  void _onActionTap(String action) {
    if (action == 'contract') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const RegionPage()),
      );
    } else if (action == 'task') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => TasksScreen()),
      );
    }
  }
}

class _DonutPainter extends CustomPainter {
  final double accepted;
  final double pending;
  final double rejected;
  final Color acceptedColor;
  final Color pendingColor;
  final Color rejectedColor;
  final Color trackColor;

  static const double strokeWidth = 12;

  const _DonutPainter({
    required this.accepted,
    required this.pending,
    required this.rejected,
    required this.acceptedColor,
    required this.pendingColor,
    required this.rejectedColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt
      ..color = trackColor;
    canvas.drawCircle(center, radius, trackPaint);

    final total = accepted + pending + rejected;
    if (total <= 0) return;

    const startAngle = -math.pi / 2;
    const gap = 0.06;

    final segments = <_Segment>[
      _Segment(accepted, acceptedColor),
      _Segment(pending, pendingColor),
      _Segment(rejected, rejectedColor),
    ].where((s) => s.value > 0).toList();

    double current = startAngle;
    final totalGap = gap * segments.length;
    final available = 2 * math.pi - totalGap;

    for (final seg in segments) {
      final sweep = (seg.value / total) * available;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = seg.color;
      canvas.drawArc(rect, current, sweep, false, paint);
      current += sweep + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.accepted != accepted ||
      old.pending != pending ||
      old.rejected != rejected;
}

class _Segment {
  final double value;
  final Color color;
  const _Segment(this.value, this.color);
}
