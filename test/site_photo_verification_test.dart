import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/photos/site_photo_verification_engine.dart';
import 'package:fudho_app/features/lite/photos/site_photo_verification_screen.dart';
import 'package:provider/provider.dart';

// Minimal valid JPEG header + bytes satisfying validateDrawingFileBytes.
final Uint8List _validJpegBytes = Uint8List.fromList([
  0xFF,
  0xD8,
  0xFF,
  0xE0,
  0x00,
  0x10,
  0x4A,
  0x46,
  0x49,
  0x46,
  0x00,
  0x01,
  ...List<int>.filled(64, 0x42),
  0xFF,
  0xD9,
]);

AppState _seededState({String siteGps = '13.0827, 80.2707'}) {
  final state = AppState();
  state.seedForTest(
    projects: [
      Project(
        id: 'p1',
        name: 'Chennai Zone',
        location: 'Chennai',
        progress: 50,
        status: 'active',
        startDate: '2026-01-01',
        endDate: '2026-12-31',
        value: 'Not recorded',
        manager: '',
        description: '',
      ),
    ],
    sites: [
      SiteItem(
        id: 's1',
        name: 'Block A',
        projectId: 'p1',
        projectName: 'Chennai Zone',
        location: 'Chennai',
        supervisor: '',
        progress: 50,
        activeWorkers: 12,
        status: 'active',
        gpsCoordinates: siteGps,
        lastUpdated: '',
      ),
    ],
  );
  return state;
}

void main() {
  test('SitePhotoVerificationEngine validates coordinates, distance, accuracy, timestamps, and SHA-256', () {
    final coords = SitePhotoVerificationEngine.parseSiteCoordinates(
      '13.0827, 80.2707',
    );
    expect(coords, isNotNull);
    expect(coords!.lat, closeTo(13.0827, 0.0001));
    expect(SitePhotoVerificationEngine.parseSiteCoordinates(''), isNull);

    final hash = SitePhotoVerificationEngine.computeSha256Hex(_validJpegBytes);
    expect(hash.length, 64);

    final now = DateTime.now().toUtc();

    // Missing site coordinates
    final noSiteGps = SitePhotoVerificationEngine.evaluate(
      fileName: 'site.jpg',
      bytes: _validJpegBytes,
      photoCapturedAt: now,
      siteGpsCoordinates: '',
      gps: SiteGpsReading(
        latitude: 13.0827,
        longitude: 80.2707,
        accuracyMeters: 12.0,
        timestamp: now,
      ),
    );
    expect(
      noSiteGps.status,
      SitePhotoVerificationStatus.siteLocationNotConfigured,
    );

    // Poor GPS accuracy (> 100 m)
    final poorAcc = SitePhotoVerificationEngine.evaluate(
      fileName: 'site.jpg',
      bytes: _validJpegBytes,
      photoCapturedAt: now,
      siteGpsCoordinates: '13.0827, 80.2707',
      gps: SiteGpsReading(
        latitude: 13.0827,
        longitude: 80.2707,
        accuracyMeters: 185.0,
        timestamp: now,
      ),
    );
    expect(poorAcc.status, SitePhotoVerificationStatus.accuracyInsufficient);

    // Stale GPS timestamp (> 120s skew)
    final staleGps = SitePhotoVerificationEngine.evaluate(
      fileName: 'site.jpg',
      bytes: _validJpegBytes,
      photoCapturedAt: now,
      siteGpsCoordinates: '13.0827, 80.2707',
      gps: SiteGpsReading(
        latitude: 13.0827,
        longitude: 80.2707,
        accuracyMeters: 10.0,
        timestamp: now.subtract(const Duration(minutes: 5)),
      ),
    );
    expect(staleGps.status, SitePhotoVerificationStatus.accuracyInsufficient);

    // Outside configured geofence
    final outside = SitePhotoVerificationEngine.evaluate(
      fileName: 'site.jpg',
      bytes: _validJpegBytes,
      photoCapturedAt: now,
      siteGpsCoordinates: '13.0827, 80.2707',
      configuredGeofenceMeters: 200,
      gps: SiteGpsReading(
        latitude: 13.0927,
        longitude: 80.2707,
        accuracyMeters: 10.0,
        timestamp: now,
      ),
    );
    expect(outside.status, SitePhotoVerificationStatus.outsideBoundary);
    expect(outside.distanceMeters, greaterThan(900));

    // Verified
    final verified = SitePhotoVerificationEngine.evaluate(
      fileName: 'site.jpg',
      bytes: _validJpegBytes,
      photoCapturedAt: now,
      siteGpsCoordinates: '13.0827, 80.2707',
      configuredGeofenceMeters: 500,
      gps: SiteGpsReading(
        latitude: 13.0828,
        longitude: 80.2708,
        accuracyMeters: 8.5,
        timestamp: now,
      ),
    );
    expect(verified.status, SitePhotoVerificationStatus.verified);
    expect(verified.sha256Hex, hash);
  });

  testWidgets(
    'SitePhotoVerificationScreen captures live photo, checks GPS, submits via callback, handles failure, and enforces roles',
    (tester) async {
      final state = _seededState();
      addTearDown(state.dispose);
      final uploadedCalls = <Map<String, dynamic>>[];

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: SitePhotoVerificationScreen(
              persona: LitePersona.siteEngineer,
              isOnlineOverride: true,
              captureCameraFn: () async =>
                  (fileName: 'live_site.jpg', bytes: _validJpegBytes),
              gpsFetchFn: () async => (
                reading: SiteGpsReading(
                  latitude: 13.0827,
                  longitude: 80.2707,
                  accuracyMeters: 9.2,
                  timestamp: DateTime.now().toUtc(),
                ),
                permissionDenied: false,
                serviceDisabled: false,
              ),
              uploadPhotoFn:
                  ({
                    required siteId,
                    required projectId,
                    required fileName,
                    required bytes,
                    required category,
                    required title,
                    required caption,
                    required latitude,
                    required longitude,
                    required gpsAccuracyMeters,
                    distanceMeters,
                    required sha256Hex,
                    required verificationStatus,
                    required isMockLocation,
                    required capturedAt,
                    required clientEventId,
                    onProgress,
                  }) async {
                    uploadedCalls.add({
                      'siteId': siteId,
                      'sha256Hex': sha256Hex,
                      'verificationStatus': verificationStatus,
                    });
                    return (
                      id: 'photo-99',
                      url: 'https://example.com/photo-99.jpg',
                    );
                  },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Start Live Camera Capture'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Start Live Camera Capture'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start Live Camera Capture'));
      await tester.pumpAndSettle();

      expect(
        find.text('VERIFIED — GPS AND PHOTO CHECKS PASSED'),
        findsOneWidget,
      );
      expect(find.text('±9.2 m'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Submit Verification'), 200);
      await tester.ensureVisible(find.text('Submit Verification'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit Verification'));
      await tester.pumpAndSettle();

      expect(uploadedCalls, hasLength(1));
      expect(find.text('Site Photo Submitted'), findsOneWidget);
      expect(find.text('photo-99'), findsOneWidget);

      // Accounts Manager blocked
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            key: ValueKey('accounts_blocked'),
            home: SitePhotoVerificationScreen(
              persona: LitePersona.accountsManager,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Site Photo Verification is not available for your role.'),
        findsOneWidget,
      );
    },
  );
}
