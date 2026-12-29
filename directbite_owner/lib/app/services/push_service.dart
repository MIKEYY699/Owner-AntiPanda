import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Saves this phone's "address" (token) so alerts can be sent to it.
class PushService {
  static Future<void> start() async {
    if (kIsWeb) return;
    try {
      await Firebase.initializeApp();
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      final client = Supabase.instance.client;

      (String, String)? saved; // user and token the server already has
      Future<void> save() async {
        final userId = client.auth.currentUser?.id;
        if (userId == null) return;
        final before = saved;
        try {
          final token = await messaging.getToken();
          if (token == null || saved == (userId, token)) return;
          saved = (userId, token);
          await client.rpc('save_device_token', params: {'p_token': token});
          debugPrint('Phone registered for alerts');
        } catch (e) {
          saved = before; // try again at the next chance
          debugPrint('Could not save token: $e');
        }
      }

      client.auth.onAuthStateChange.listen((_) => save(), onError: (_) {});
      messaging.onTokenRefresh.listen((_) => save());
      await save();
    } catch (e) {
      debugPrint('Push setup failed: $e');
    }
  }
}
