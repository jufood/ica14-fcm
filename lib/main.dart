import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'firebase_options.dart';
import 'services/fcm_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
  RemoteMessage message,
) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint(
    'Background message: ${message.messageId}',
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FirebaseMessaging.onBackgroundMessage(
    firebaseMessagingBackgroundHandler,
  );

  runApp(const CloudCourierApp());
}

class CloudCourierApp extends StatelessWidget {
  const CloudCourierApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cloud Courier',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        useMaterial3: true,
      ),
      home: const CloudCourierPage(),
    );
  }
}

class CloudCourierPage extends StatefulWidget {
  const CloudCourierPage({super.key});

  @override
  State<CloudCourierPage> createState() =>
      _CloudCourierPageState();
}

class _CloudCourierPageState
    extends State<CloudCourierPage> {
  final FCMService _fcmService = FCMService();

  String _title = 'Campus Updates';
  String _body = 'Waiting for new announcements';
  String _image = 'assets/default.png';

  String _handler = 'None';
  String _messageId = 'None';
  String _diagnostic = 'Waiting for messages';
  String _status = 'Initializing FCM...';
  String _token = '';

  int _receiptCount = 0;

  @override
  void initState() {
    super.initState();

    _fcmService.initialize(
      onMessage: _handleMessage,
      onStatus: (status) {
        if (!mounted) return;

        setState(() {
          _status = status;
        });
      },
      onToken: (token) {
        if (!mounted) return;

        setState(() {
          _token = token;
        });
      },
    );
  }

  void _handleMessage(
    RemoteMessage message,
    String handler,
  ) {
    if (!mounted) return;

    final action = message.data['action'];
    final asset = message.data['asset'];

    setState(() {
      _handler = handler;
      _messageId = message.messageId ?? 'Unavailable';
      _receiptCount++;

      if (action != 'update_ui') {
        _diagnostic =
            'Ignored: missing or unsupported action';
        return;
      }

      if (asset != 'default' && asset != 'promo') {
        _diagnostic =
            'Ignored: missing or unsupported asset';
        return;
      }

      if (asset == 'promo') {
        _image = 'assets/promo.png';

        _title = message.notification?.title ??
            'New Campus Event';

        _body = message.notification?.body ??
            'A new announcement has arrived';
      } else {
        _image = 'assets/default.png';

        _title = message.notification?.title ??
            'Campus Updates';

        _body = message.notification?.body ??
            'Waiting for new announcements';
      }

      _diagnostic = 'Valid payload applied: $asset';
    });
  }

  Future<void> _copyToken() async {
    if (_token.isEmpty) return;

    await Clipboard.setData(
      ClipboardData(text: _token),
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('FCM token copied'),
      ),
    );
  }

  @override
  void dispose() {
    _fcmService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cloud Courier'),
        backgroundColor: Colors.blue.shade100,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.stretch,
            children: [
              Image.asset(
                _image,
                fit: BoxFit.contain,
              ),

              const SizedBox(height: 16),

              Text(
                _title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                _body,
                style: const TextStyle(fontSize: 16),
              ),

              const SizedBox(height: 20),
              const Divider(),

              const Text(
                'FCM Diagnostics',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              Text('Status: $_status'),

              const SizedBox(height: 8),

              Text('Last handler: $_handler'),

              const SizedBox(height: 8),

              Text('Receipt count: $_receiptCount'),

              const SizedBox(height: 8),

              SelectableText(
                'Message ID: $_messageId',
              ),

              const SizedBox(height: 8),

              Text('Current asset: $_image'),

              const SizedBox(height: 8),

              Text('Diagnostic: $_diagnostic'),

              const SizedBox(height: 20),
              const Divider(),

              Text(
                _token.isEmpty
                    ? 'FCM Token: Not available'
                    : 'FCM Token: Ready',
              ),

              const SizedBox(height: 8),

              ElevatedButton.icon(
                onPressed:
                    _token.isEmpty ? null : _copyToken,
                icon: const Icon(Icons.copy),
                label: const Text('Copy FCM Token'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}