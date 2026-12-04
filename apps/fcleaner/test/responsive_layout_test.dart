import 'package:fclean/fclean.dart';
import 'package:fcleaner/providers/clean_provider.dart';
import 'package:fcleaner/providers/doctor_provider.dart';
import 'package:fcleaner/providers/scan_provider.dart';
import 'package:fcleaner/providers/settings_provider.dart';
import 'package:fcleaner/screens/analytics_screen.dart';
import 'package:fcleaner/screens/clean_screen.dart';
import 'package:fcleaner/screens/dashboard_screen.dart';
import 'package:fcleaner/screens/doctor_screen.dart';
import 'package:fcleaner/theme/app_theme.dart';
import 'package:fcleaner/widgets/sidebar_nav.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _MockDoctorProvider extends DoctorProvider {
  _MockDoctorProvider(this._customChecks);

  final List<DoctorCheck> _customChecks;

  @override
  List<DoctorCheck> get checks => _customChecks;

  @override
  bool get loading => false;
}

Widget _buildTestApp(Widget child, {SettingsProvider? settings}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: settings ?? SettingsProvider()),
      ChangeNotifierProvider(create: (_) => ScanProvider()),
      ChangeNotifierProvider(create: (_) => CleanProvider()),
      ChangeNotifierProvider(create: (_) => DoctorProvider()),
    ],
    child: MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SidebarNav Responsiveness', () {
    testWidgets('renders compact rail when isCompact is true', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: SidebarNav(
              selectedIndex: 0,
              onDestinationSelected: (_) {},
              isCompact: true,
            ),
          ),
        ),
      );
      await tester.pump();

      final animatedContainer = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer).first,
      );
      final constraints = animatedContainer.constraints;
      expect(constraints?.minWidth, equals(68));
      expect(constraints?.maxWidth, equals(68));
      expect(find.byType(Tooltip), findsWidgets);
    });

    testWidgets('renders full sidebar when isCompact is false', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: SidebarNav(
              selectedIndex: 0,
              onDestinationSelected: (_) {},
              isCompact: false,
            ),
          ),
        ),
      );
      await tester.pump();

      final animatedContainer = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer).first,
      );
      final constraints = animatedContainer.constraints;
      expect(constraints?.minWidth, equals(220));
      expect(constraints?.maxWidth, equals(220));
      expect(find.text('FCleaner'), findsOneWidget);
    });
  });

  group('DashboardScreen Responsiveness', () {
    testWidgets('adapts layout without overflow on narrow 500x600 screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(500, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildTestApp(DashboardScreen(onNavigate: (_) {})),
      );
      await tester.pumpAndSettle();

      expect(find.text('Welcome to FCleaner'), findsOneWidget);
      expect(find.text('Scan & Clean'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders side-by-side on wide 1200x800 screen', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildTestApp(DashboardScreen(onNavigate: (_) {})),
      );
      await tester.pumpAndSettle();

      expect(find.text('Welcome to FCleaner'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('CleanScreen Responsiveness', () {
    testWidgets(
      'renders idle state on narrow 500x550 screen without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(500, 550);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_buildTestApp(const CleanScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Scan & Clean'), findsOneWidget);
        expect(find.text('Current Workspace'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('DoctorScreen Responsiveness and Text Wrapping', () {
    testWidgets('wraps long diagnostic message without ellipsis', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(600, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final mockProvider = _MockDoctorProvider([
        const DoctorCheck(
          name: 'Flutter SDK Diagnostics',
          available: false,
          message:
              'Flutter SDK not detected in standard paths or environment variables. Please install Flutter from https://flutter.dev and configure PATH.',
        ),
      ]);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<DoctorProvider>.value(value: mockProvider),
            ChangeNotifierProvider(create: (_) => SettingsProvider()),
            ChangeNotifierProvider(create: (_) => ScanProvider()),
            ChangeNotifierProvider(create: (_) => CleanProvider()),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const Scaffold(body: DoctorScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final messageFinder = find.text(
        'Flutter SDK not detected in standard paths or environment variables. Please install Flutter from https://flutter.dev and configure PATH.',
      );
      expect(messageFinder, findsOneWidget);

      final textWidget = tester.widget<Text>(messageFinder);
      expect(textWidget.softWrap, isTrue);
      expect(textWidget.overflow, isNot(TextOverflow.ellipsis));
      expect(tester.takeException(), isNull);
    });
  });

  group('AnalyticsScreen Responsiveness', () {
    testWidgets('renders stacked layout on narrow screen < 780px', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(600, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp(const AnalyticsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Analytics'), findsOneWidget);
      expect(find.text('No scan data available'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
