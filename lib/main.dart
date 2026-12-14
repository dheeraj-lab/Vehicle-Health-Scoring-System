import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_colors.dart';
import 'services/storage/trip_repository.dart';
import 'services/auth/auth_service.dart';
import 'providers/settings_provider.dart';
import 'providers/trip_provider.dart';
import 'providers/history_provider.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/vehicle/vehicle_info_form_screen.dart';
import 'screens/vehicle/vehicle_search_screen.dart';
import 'data/oem_database.dart';
import 'screens/consent_screen.dart';
import 'screens/home_dashboard_screen.dart';
import 'screens/live_trip_screen.dart';
import 'screens/ask_ai_screen.dart';
import 'screens/trip_history_screen.dart';
import 'screens/trip_detail_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/vehicle_profile_screen.dart';
import 'models/trip_record.dart';
import 'widgets/obd_connection_dialog.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    Firebase.initializeApp().catchError((e) {
      debugPrint('Firebase init error: $e');
      return Firebase.app();
    });

    final tripRepository = TripRepository();
    await tripRepository.init();

    final settingsProvider = SettingsProvider();
    await settingsProvider.loadFromPrefs();

    final authService = AuthService();

    runApp(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: authService),
          ChangeNotifierProvider.value(value: settingsProvider),
          ChangeNotifierProvider(
            create: (context) => TripProvider(
              settingsProvider: Provider.of<SettingsProvider>(context, listen: false),
              tripRepository: tripRepository,
            ),
          ),
          ChangeNotifierProvider(
            create: (_) => HistoryProvider(tripRepository: tripRepository),
          ),
        ],
        child: const VHSApp(),
      ),
    );
  } catch (error, stackTrace) {
    runApp(
      MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.black,
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'FATAL STARTUP ERROR:\n$error\n\n$stackTrace',
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class VHSApp extends StatelessWidget {
  const VHSApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const _AppGate(),
    );
  }
}

class _AppGate extends StatefulWidget {
  const _AppGate({Key? key}) : super(key: key);

  @override
  State<_AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<_AppGate> {
  bool _checkingAuth = true;

  @override
  void initState() {
    super.initState();
    _initCheck();
  }

  Future<void> _initCheck() async {
    await Future.delayed(const Duration(milliseconds: 1200));
    if (mounted) setState(() => _checkingAuth = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingAuth) return const SplashScreen();

    final auth = context.watch<AuthService>();
    final settings = context.watch<SettingsProvider>();

    if (!auth.isLoggedIn) {
      return const LoginScreen();
    }

    if (!settings.hasConsented) {
      return ConsentScreen(
        onAccept: () => settings.acceptConsent(),
        onDecline: () {
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              backgroundColor: AppColors.cardBgLight,
              title: const Text('Tracking Required'),
              content: const Text(
                'This app requires sensor data access to compute the Vehicle Health Score.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK', style: TextStyle(color: AppColors.accentMint)),
                ),
              ],
            ),
          );
        },
      );
    }

    if (!settings.hasVehicle) {
      return _VehicleSetupFlow();
    }

    return const MainNavigationShell();
  }
}

class _VehicleSetupFlow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const VehicleInfoFormScreen();
  }
}

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({Key? key}) : super(key: key);

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  // Bottom Nav Tabs: 0=Dashboard, 1=Live Trip, 2=Ask AI, 3=History, 4=Settings
  int _currentIndex = 0;
  TripRecord? _selectedDetailTrip;
  bool _showVehicleProfile = false;

  @override
  Widget build(BuildContext context) {
    final tripProvider = Provider.of<TripProvider>(context);

    if (tripProvider.isTripRunning && _currentIndex != 1 && _selectedDetailTrip == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _currentIndex = 1);
      });
    }

    if (_showVehicleProfile) {
      return Scaffold(
        body: VehicleProfileScreen(
          onBack: () => setState(() => _showVehicleProfile = false),
        ),
        bottomNavigationBar: _buildBottomNav(tripProvider),
      );
    }

    if (_selectedDetailTrip != null) {
      return Scaffold(
        body: TripDetailScreen(
          trip: _selectedDetailTrip!,
          onBackPressed: () => setState(() => _selectedDetailTrip = null),
        ),
        bottomNavigationBar: _buildBottomNav(tripProvider),
      );
    }

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          // 0: Dashboard
          HomeDashboardScreen(
            onStartTripPressed: () => _handleStartTrip(context, tripProvider),
            onViewHistoryPressed: () => setState(() => _currentIndex = 3),
            onOpenSmartTestPressed: () => setState(() => _currentIndex = 2),
          ),

          // 1: Live Trip
          LiveTripScreen(
            onTripCompleted: (completedTrip) {
              Provider.of<HistoryProvider>(context, listen: false).loadTrips();
              setState(() => _selectedDetailTrip = completedTrip);
            },
            onTripDiscarded: () => setState(() => _currentIndex = 0),
          ),

          // 2: Ask AI Valuation & Health Advisor
          const AskAIScreen(),

          // 3: Trip History
          TripHistoryScreen(
            onSelectTrip: (selectedTrip) => setState(() => _selectedDetailTrip = selectedTrip),
          ),

          // 4: Settings & Garage
          SettingsScreen(
            onVehicleProfileTap: () => setState(() => _showVehicleProfile = true),
            onOpenSmartTestTap: () => setState(() => _currentIndex = 2),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(tripProvider),
    );
  }

  Future<void> _handleStartTrip(BuildContext context, TripProvider tripProvider) async {
    if (tripProvider.isTripRunning) {
      setState(() => _currentIndex = 1);
      return;
    }

    if (tripProvider.isTestingMode) {
      final error = await tripProvider.startTestingTrip();
      if (error == null && mounted) {
        setState(() => _currentIndex = 1);
      }
      return;
    }

    final chosenState = await showOBDConnectionDialog(context);
    if (chosenState == null) return;

    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
          child: CircularProgressIndicator(color: AppColors.accentMint),
        ),
      );
    }

    final error = await tripProvider.startTrip(connectionState: chosenState);

    if (mounted) Navigator.of(context).pop();
    if (error != null && mounted) {
      showDialog(
        context: context,
        builder: (dCtx) => AlertDialog(
          backgroundColor: AppColors.cardBgLight,
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.warningAmber, size: 22),
              SizedBox(width: 10),
              Expanded(
                child: Text('Live OBD Required', style: TextStyle(color: AppColors.textPrimary)),
              ),
            ],
          ),
          content: Text(error, style: const TextStyle(color: AppColors.textSecondary, height: 1.5)),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dCtx).pop();
                setState(() => _currentIndex = 2); // Jump straight to Ask AI!
              },
              child: const Text('OPEN ASK AI', style: TextStyle(color: Colors.amberAccent)),
            ),
            TextButton(
              onPressed: () => Navigator.of(dCtx).pop(),
              child: const Text('OK', style: TextStyle(color: AppColors.accentMint)),
            ),
          ],
        ),
      );
      return;
    }
    if (mounted) setState(() => _currentIndex = 1);
  }

  Widget _buildBottomNav(TripProvider tripProvider) {
    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      currentIndex: _selectedDetailTrip != null
          ? 3
          : (_showVehicleProfile ? 4 : _currentIndex),
      onTap: (index) {
        setState(() {
          _selectedDetailTrip = null;
          _showVehicleProfile = false;
          _currentIndex = index;
        });
      },
      items: [
        const BottomNavigationBarItem(
          icon: Icon(Icons.dashboard_rounded),
          label: 'Dashboard',
        ),
        BottomNavigationBarItem(
          icon: Stack(
            children: [
              const Icon(Icons.sensors),
              if (tripProvider.isTripRunning)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.accentMint,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          label: 'Live Trip',
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.auto_awesome_rounded),
          label: 'Ask AI',
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.history_rounded),
          label: 'History',
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.settings_rounded),
          label: 'Settings',
        ),
      ],
    );
  }
}
