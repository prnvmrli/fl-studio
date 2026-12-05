import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';

final _plugin = FlutterLocalNotificationsPlugin();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _plugin.initialize(
    settings: const InitializationSettings(
      // The drawable anig generated: res/drawable-*/ic_notification.png
      android: AndroidInitializationSettings('ic_notification'),
    ),
  );
  runApp(const MaterialApp(home: DemoPage()));
}

class DemoPage extends StatelessWidget {
  const DemoPage({super.key});

  Future<void> _notify({
    required int id,
    required String title,
    String? icon,
  }) async {
    // Android 13+ asks the user once; later calls return immediately.
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin.show(
      id: id,
      title: title,
      body: 'Look at the small icon in the status bar.',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'anig_demo',
          'anig demo',
          icon: icon, // null → the default above (ic_notification)
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('anig example')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            FilledButton(
              onPressed: () => _notify(id: 1, title: 'anig icon'),
              child: const Text('anig icon'),
            ),
            OutlinedButton(
              onPressed: () => _notify(
                id: 2,
                title: 'opaque logo',
                // The source logo flattened onto white: no transparency, so
                // Android draws a solid square. This is what anig warns about.
                icon: 'ic_opaque_logo',
              ),
              child: const Text('opaque logo'),
            ),
          ],
        ),
      ),
    );
  }
}
