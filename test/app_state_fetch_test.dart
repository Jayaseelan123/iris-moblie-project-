import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/config/api_config.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('AppState fetchLiveData sync and status check', () async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: ApiConfig.supabaseUrl,
      publishableKey: ApiConfig.supabaseAnonKey,
    );

    final appState = AppState();
    expect(appState.isDatabaseConnected, isTrue);

    // Initial state check
    expect(appState.Zones.isNotEmpty, isTrue);
    expect(appState.sites.isNotEmpty, isTrue);
    expect(appState.auditLogs.isNotEmpty, isTrue);

    // Call fetchLiveData
    await appState.fetchLiveData(silent: false, force: true);

    print('Fetch Status Message: ${appState.fetchStatusMessage}');
    print('Total Zones in State: ${appState.Zones.length}');
    print('Total Sites in State: ${appState.sites.length}');
    print('Total Audit Logs in State: ${appState.auditLogs.length}');
    print('Total Invitations in State: ${appState.invitations.length}');

    expect(appState.isFetchingLive, isFalse);
    expect(appState.Zones.isNotEmpty, isTrue);
  });
}
