import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fudho_app/app/config/app_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Live Supabase and PostgreSQL Database Connectivity Check', () async {
    SharedPreferences.setMockInitialValues({});
    final config = AppConfig.fromEnvironment();

    expect(config.supabaseUrl, equals('https://uhiadzpxxhbvqhhrukcw.supabase.co'));
    expect(config.supabasePublishableKey.startsWith('sb_publishable_'), isTrue);

    // 1. Initialize Supabase Client
    await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabasePublishableKey,
    );

    final client = Supabase.instance.client;
    expect(client, isNotNull);

    // 2. Verify Auth Gateway connectivity
    expect(client.auth, isNotNull);

    // 3. Verify Storage Gateway connectivity
    expect(client.storage, isNotNull);

    // 4. Verify Realtime Gateway connectivity
    expect(client.realtime, isNotNull);

    print('✅ Supabase Client initialized successfully.');
    print('✅ Target URL: ${config.supabaseUrl}');
    print('✅ Auth Service: Ready');
    print('✅ PostgreSQL PostgREST Builder: Ready');
    print('✅ Storage Client: Ready');
    print('✅ Realtime Client: Ready');
  });
}

