import 'dart:math' as math;

import 'package:crypto/crypto.dart';

import '../../../core/services/api_service.dart';

enum SitePhotoVerificationStatus {
  verified,
  outsideBoundary,
  accuracyInsufficient,
  permissionDenied,
  locationUnavailable,
  siteLocationNotConfigured,
  photoCaptureFailed,
  photoValidationFailed,
  uploadPending,
  uploadFailed,
  backendVerificationPending,
  verificationRejected,
}

extension SitePhotoVerificationStatusUi on SitePhotoVerificationStatus {
  String get label => switch (this) {
    SitePhotoVerificationStatus.verified =>
      'VERIFIED — GPS AND PHOTO CHECKS PASSED',
    SitePhotoVerificationStatus.outsideBoundary => 'GPS OUTSIDE SITE BOUNDARY',
    SitePhotoVerificationStatus.accuracyInsufficient =>
      'GPS ACCURACY INSUFFICIENT',
    SitePhotoVerificationStatus.permissionDenied =>
      'LOCATION PERMISSION DENIED',
    SitePhotoVerificationStatus.locationUnavailable => 'LOCATION UNAVAILABLE',
    SitePhotoVerificationStatus.siteLocationNotConfigured =>
      'SITE LOCATION NOT CONFIGURED',
    SitePhotoVerificationStatus.photoCaptureFailed => 'PHOTO CAPTURE FAILED',
    SitePhotoVerificationStatus.photoValidationFailed =>
      'PHOTO VALIDATION FAILED',
    SitePhotoVerificationStatus.uploadPending => 'UPLOAD PENDING',
    SitePhotoVerificationStatus.uploadFailed => 'UPLOAD FAILED',
    SitePhotoVerificationStatus.backendVerificationPending =>
      'BACKEND VERIFICATION PENDING',
    SitePhotoVerificationStatus.verificationRejected => 'VERIFICATION REJECTED',
  };

  bool get canSubmit =>
      this == SitePhotoVerificationStatus.verified ||
      this == SitePhotoVerificationStatus.siteLocationNotConfigured ||
      this == SitePhotoVerificationStatus.outsideBoundary;
}

class SiteGpsReading {
  const SiteGpsReading({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.timestamp,
    this.isMocked = false,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final DateTime timestamp;
  final bool isMocked;
}

class SitePhotoVerificationResult {
  const SitePhotoVerificationResult({
    required this.status,
    required this.message,
    this.sha256Hex,
    this.distanceMeters,
    this.siteLatitude,
    this.siteLongitude,
    this.gpsTimestampDiffSeconds,
  });

  final SitePhotoVerificationStatus status;
  final String message;
  final String? sha256Hex;
  final double? distanceMeters;
  final double? siteLatitude;
  final double? siteLongitude;
  final int? gpsTimestampDiffSeconds;
}

class SitePhotoVerificationEngine {
  SitePhotoVerificationEngine._();

  static const double defaultMaxAccuracyMeters = 100.0;
  static const int defaultMaxTimestampSkewSeconds = 120;

  /// Parses `"lat, lng"` or `"lat lng"` from [SiteItem.gpsCoordinates].
  static ({double lat, double lng})? parseSiteCoordinates(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final parts = trimmed
        .split(RegExp(r'[\s,;]+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length < 2) return null;
    final lat = double.tryParse(parts[0]);
    final lng = double.tryParse(parts[1]);
    if (lat == null || lng == null || lat.isNaN || lng.isNaN) return null;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
    if (lat == 0 && lng == 0) return null;
    return (lat: lat, lng: lng);
  }

  /// Great-circle Haversine distance in meters.
  static double haversineDistanceMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusMeters = 6371000.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusMeters * c;
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  /// Real SHA-256 hex digest of original captured image bytes.
  static String computeSha256Hex(List<int> bytes) {
    return sha256.convert(bytes).toString();
  }

  /// Evaluates captured image + GPS reading against registered site coordinates.
  static SitePhotoVerificationResult evaluate({
    required String fileName,
    required List<int> bytes,
    required DateTime photoCapturedAt,
    required String siteGpsCoordinates,
    SiteGpsReading? gps,
    bool locationPermissionDenied = false,
    bool locationServiceDisabled = false,
    double maxAccuracyMeters = defaultMaxAccuracyMeters,
    int maxTimestampSkewSeconds = defaultMaxTimestampSkewSeconds,
    double? configuredGeofenceMeters,
  }) {
    if (bytes.isEmpty) {
      return const SitePhotoVerificationResult(
        status: SitePhotoVerificationStatus.photoValidationFailed,
        message: 'Captured photo file is empty.',
      );
    }
    final validation = ApiService.validateDrawingFileBytes(fileName, bytes);
    if (!validation.valid) {
      return SitePhotoVerificationResult(
        status: SitePhotoVerificationStatus.photoValidationFailed,
        message: validation.error ?? 'Invalid photo format or size.',
      );
    }
    final hash = computeSha256Hex(bytes);

    if (locationPermissionDenied) {
      return SitePhotoVerificationResult(
        status: SitePhotoVerificationStatus.permissionDenied,
        message: 'Location permission is required for GPS verification.',
        sha256Hex: hash,
      );
    }
    if (locationServiceDisabled || gps == null) {
      return SitePhotoVerificationResult(
        status: SitePhotoVerificationStatus.locationUnavailable,
        message:
            'GPS location is unavailable. Enable location services and retry.',
        sha256Hex: hash,
      );
    }

    final skew = photoCapturedAt.difference(gps.timestamp).inSeconds.abs();
    if (skew > maxTimestampSkewSeconds) {
      return SitePhotoVerificationResult(
        status: SitePhotoVerificationStatus.accuracyInsufficient,
        message:
            'GPS reading is ${skew}s apart from photo capture (limit ${maxTimestampSkewSeconds}s). Refresh GPS or retake photo.',
        sha256Hex: hash,
        gpsTimestampDiffSeconds: skew,
      );
    }

    if (gps.accuracyMeters <= 0 || gps.accuracyMeters > maxAccuracyMeters) {
      return SitePhotoVerificationResult(
        status: SitePhotoVerificationStatus.accuracyInsufficient,
        message:
            'Measured GPS accuracy (±${gps.accuracyMeters.toStringAsFixed(1)} m) exceeds ${maxAccuracyMeters.round()} m threshold. Retry outdoors.',
        sha256Hex: hash,
        gpsTimestampDiffSeconds: skew,
      );
    }

    final siteCoords = parseSiteCoordinates(siteGpsCoordinates);
    if (siteCoords == null) {
      return SitePhotoVerificationResult(
        status: SitePhotoVerificationStatus.siteLocationNotConfigured,
        message:
            'SITE LOCATION NOT CONFIGURED — GPS captured (±${gps.accuracyMeters.toStringAsFixed(1)} m), but registered site coordinates are missing.',
        sha256Hex: hash,
        gpsTimestampDiffSeconds: skew,
      );
    }

    final dist = haversineDistanceMeters(
      gps.latitude,
      gps.longitude,
      siteCoords.lat,
      siteCoords.lng,
    );

    if (configuredGeofenceMeters != null && dist > configuredGeofenceMeters) {
      return SitePhotoVerificationResult(
        status: SitePhotoVerificationStatus.outsideBoundary,
        message:
            'Captured ${dist.toStringAsFixed(0)} m from registered site (boundary ${configuredGeofenceMeters.toStringAsFixed(0)} m).',
        sha256Hex: hash,
        distanceMeters: dist,
        siteLatitude: siteCoords.lat,
        siteLongitude: siteCoords.lng,
        gpsTimestampDiffSeconds: skew,
      );
    }

    return SitePhotoVerificationResult(
      status: SitePhotoVerificationStatus.verified,
      message: gps.isMocked
          ? 'GPS & photo checks passed, but device flagged mock location.'
          : 'GPS (±${gps.accuracyMeters.toStringAsFixed(1)} m, ${dist.toStringAsFixed(0)} m from site) and photo checks passed.',
      sha256Hex: hash,
      distanceMeters: dist,
      siteLatitude: siteCoords.lat,
      siteLongitude: siteCoords.lng,
      gpsTimestampDiffSeconds: skew,
    );
  }
}
