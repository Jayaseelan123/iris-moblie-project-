import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../../core/auth/rbac_permissions.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/models/models.dart';
import '../../../core/network/network_monitor.dart';
import '../../../core/offline/lite_offline_models.dart';
import '../../../core/offline/lite_offline_store.dart';
import '../../../core/providers/app_state.dart';
import '../../../core/services/api_service.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import '../widgets/lite_module_assistant.dart';
import 'site_photo_verification_engine.dart';

typedef CameraCaptureFn =
    Future<({String fileName, Uint8List bytes})?> Function();
typedef GpsFetchFn =
    Future<
      ({SiteGpsReading? reading, bool permissionDenied, bool serviceDisabled})
    >
    Function();
typedef PhotoUploadFn = Future<({String id, String url})?> Function({
  required String siteId,
  required String projectId,
  required String fileName,
  required Uint8List bytes,
  required String category,
  required String title,
  required String caption,
  required double latitude,
  required double longitude,
  required double gpsAccuracyMeters,
  double? distanceMeters,
  required String sha256Hex,
  required String verificationStatus,
  required bool isMockLocation,
  required DateTime capturedAt,
  required String clientEventId,
  void Function(double progress)? onProgress,
});

/// Guided Site Photo Verification:
/// Project/Site Selection -> Live Camera Capture -> GPS & Hash Review ->
/// Backend Upload -> Confirmed Verification Result.
class SitePhotoVerificationScreen extends StatefulWidget {
  const SitePhotoVerificationScreen({
    super.key,
    required this.persona,
    this.initialProjectId,
    this.initialSiteId,
    this.configuredGeofenceMeters,
    @visibleForTesting this.captureCameraFn,
    @visibleForTesting this.gpsFetchFn,
    @visibleForTesting this.uploadPhotoFn,
    @visibleForTesting this.isOnlineOverride,
  });

  final LitePersona persona;
  final String? initialProjectId;
  final String? initialSiteId;
  final double? configuredGeofenceMeters;
  final CameraCaptureFn? captureCameraFn;
  final GpsFetchFn? gpsFetchFn;
  final PhotoUploadFn? uploadPhotoFn;
  final bool? isOnlineOverride;

  @override
  State<SitePhotoVerificationScreen> createState() =>
      _SitePhotoVerificationScreenState();
}

class _SitePhotoVerificationScreenState
    extends State<SitePhotoVerificationScreen> {
  static const List<({String value, String label})> _categories = [
    (value: 'work_progress', label: 'Work Progress'),
    (value: 'safety', label: 'Safety & HSE'),
    (value: 'defect', label: 'Defect / NCR'),
    (value: 'delivery', label: 'Material Delivery'),
    (value: 'general', label: 'General Site'),
  ];

  String? _projectId;
  String? _siteId;
  String _category = 'work_progress';
  final _titleCtrl = TextEditingController(text: 'Verified Site Photo');

  bool _loadingScope = false;
  bool _capturing = false;
  bool _submitting = false;
  double _uploadProgress = 0;
  String? _error;

  // Captured evidence
  Uint8List? _photoBytes;
  String? _photoFileName;
  DateTime? _photoCapturedAt;
  SiteGpsReading? _gpsReading;
  bool _gpsPermissionDenied = false;
  bool _gpsServiceDisabled = false;
  SitePhotoVerificationResult? _verification;

  // Confirmed backend result
  ({String id, String url, bool queuedOffline})? _submittedResult;
  SitePhotoVerificationStatus? _finalBackendStatus;

  bool _canView(AppState state) {
    final rbac = state.rbac;
    if (rbac.explicitPermissions.isNotEmpty) {
      return rbac.canAny(const [
        AppPermission.executionView,
        AppPermission.executionDailyReportCreate,
        AppPermission.qaqcInspectionCreate,
        AppPermission.safetyAuditView,
      ]);
    }
    return widget.persona != LitePersona.accountsManager;
  }

  bool _canCapture(AppState state) {
    if (widget.persona == LitePersona.designTeam ||
        widget.persona == LitePersona.accountsManager) {
      return false;
    }
    final rbac = state.rbac;
    if (rbac.explicitPermissions.isNotEmpty) {
      return rbac.canAny(const [
        AppPermission.executionDailyReportCreate,
        AppPermission.qaqcInspectionCreate,
        AppPermission.safetyAuditCreate,
      ]);
    }
    return true;
  }

  @override
  void initState() {
    super.initState();
    _projectId = widget.initialProjectId;
    _siteId = widget.initialSiteId;
    WidgetsBinding.instance.addPostFrameCallback((_) => _initScope());
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _initScope() async {
    final state = context.read<AppState>();
    if (state.projects.isEmpty) {
      setState(() => _loadingScope = true);
      try {
        await state.fetchLiveData(silent: true, liteOnly: true);
      } catch (_) {}
      if (!mounted) return;
      setState(() => _loadingScope = false);
    }
    _ensureSelection(state);
  }

  void _ensureSelection(AppState state) {
    if (state.projects.isEmpty) return;
    final pid =
        _projectId != null && state.projects.any((p) => p.id == _projectId)
        ? _projectId!
        : (state.selectedProject?.id ?? state.projects.first.id);
    final sites = state.sites.where((s) => s.projectId == pid).toList();
    final sid = _siteId != null && sites.any((s) => s.id == _siteId)
        ? _siteId
        : (sites.isNotEmpty ? sites.first.id : null);
    if (pid != _projectId || sid != _siteId) {
      setState(() {
        _projectId = pid;
        _siteId = sid;
      });
    }
  }

  SiteItem? _currentSite(AppState state) {
    if (_siteId == null) return null;
    for (final s in state.sites) {
      if (s.id == _siteId) return s;
    }
    return null;
  }

  Future<
    ({SiteGpsReading? reading, bool permissionDenied, bool serviceDisabled})
  >
  _fetchGps() async {
    if (widget.gpsFetchFn != null) {
      return widget.gpsFetchFn!();
    }
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      return (reading: null, permissionDenied: false, serviceDisabled: true);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return (reading: null, permissionDenied: true, serviceDisabled: false);
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    return (
      reading: SiteGpsReading(
        latitude: pos.latitude,
        longitude: pos.longitude,
        accuracyMeters: pos.accuracy,
        timestamp: pos.timestamp.toUtc(),
        isMocked: pos.isMocked,
      ),
      permissionDenied: false,
      serviceDisabled: false,
    );
  }

  Future<void> _startLiveCapture() async {
    final state = context.read<AppState>();
    final site = _currentSite(state);
    if (site == null) {
      setState(() => _error = 'Select a Zone and Site before capturing.');
      return;
    }
    if (_capturing || _submitting) return;
    setState(() {
      _capturing = true;
      _error = null;
      _submittedResult = null;
      _finalBackendStatus = null;
    });
    try {
      String? fileName;
      Uint8List? bytes;
      if (widget.captureCameraFn != null) {
        final res = await widget.captureCameraFn!();
        if (res != null) {
          fileName = res.fileName;
          bytes = res.bytes;
        }
      } else {
        final shot = await ImagePicker().pickImage(
          source: ImageSource.camera,
          imageQuality: 85,
          preferredCameraDevice: CameraDevice.rear,
        );
        if (shot != null) {
          bytes = await shot.readAsBytes();
          fileName = shot.name.isNotEmpty
              ? shot.name
              : 'iris_site_${DateTime.now().millisecondsSinceEpoch}.jpg';
        }
      }

      if (!mounted) return;
      if (bytes == null || fileName == null) {
        setState(() => _capturing = false);
        return;
      }
      final capturedAt = DateTime.now().toUtc();
      final gpsOut = await _fetchGps();
      if (!mounted) return;

      final verification = SitePhotoVerificationEngine.evaluate(
        fileName: fileName,
        bytes: bytes,
        photoCapturedAt: capturedAt,
        siteGpsCoordinates: site.gpsCoordinates,
        gps: gpsOut.reading,
        locationPermissionDenied: gpsOut.permissionDenied,
        locationServiceDisabled: gpsOut.serviceDisabled,
        configuredGeofenceMeters: widget.configuredGeofenceMeters,
      );

      setState(() {
        _photoBytes = bytes;
        _photoFileName = fileName;
        _photoCapturedAt = capturedAt;
        _gpsReading = gpsOut.reading;
        _gpsPermissionDenied = gpsOut.permissionDenied;
        _gpsServiceDisabled = gpsOut.serviceDisabled;
        _verification = verification;
        _capturing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _capturing = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  Future<void> _refreshGpsOnly() async {
    final state = context.read<AppState>();
    final site = _currentSite(state);
    if (site == null ||
        _photoBytes == null ||
        _photoFileName == null ||
        _photoCapturedAt == null) {
      return;
    }
    setState(() {
      _capturing = true;
      _error = null;
    });
    try {
      final gpsOut = await _fetchGps();
      if (!mounted) return;
      final verification = SitePhotoVerificationEngine.evaluate(
        fileName: _photoFileName!,
        bytes: _photoBytes!,
        photoCapturedAt: _photoCapturedAt!,
        siteGpsCoordinates: site.gpsCoordinates,
        gps: gpsOut.reading,
        locationPermissionDenied: gpsOut.permissionDenied,
        locationServiceDisabled: gpsOut.serviceDisabled,
        configuredGeofenceMeters: widget.configuredGeofenceMeters,
      );
      setState(() {
        _gpsReading = gpsOut.reading;
        _gpsPermissionDenied = gpsOut.permissionDenied;
        _gpsServiceDisabled = gpsOut.serviceDisabled;
        _verification = verification;
        _capturing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _capturing = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  Future<void> _submitVerification() async {
    if (_submitting) return;
    final state = context.read<AppState>();
    final site = _currentSite(state);
    final bytes = _photoBytes;
    final fileName = _photoFileName;
    final capturedAt = _photoCapturedAt;
    final gps = _gpsReading;
    final ver = _verification;
    if (site == null ||
        bytes == null ||
        fileName == null ||
        capturedAt == null ||
        gps == null ||
        ver == null ||
        !ver.status.canSubmit) {
      return;
    }

    setState(() {
      _submitting = true;
      _uploadProgress = 0;
      _error = null;
    });

    final eventId = LiteOfflineStore.instance.newClientEventId();
    final sha256Hex =
        ver.sha256Hex ?? SitePhotoVerificationEngine.computeSha256Hex(bytes);
    final caption =
        'lat=${gps.latitude.toStringAsFixed(6)};lng=${gps.longitude.toStringAsFixed(6)};acc=${gps.accuracyMeters.toStringAsFixed(1)}m;sha256=${sha256Hex.substring(0, 12)};status=${ver.status.label};at=${capturedAt.toIso8601String()}';

    try {
      final online =
          widget.isOnlineOverride ?? await NetworkMonitor().checkOnline();
      if (!online) {
        if (kIsWeb) {
          throw const NetworkFailure(
            'Photo upload requires network connectivity on Web.',
          );
        }
        final dir = await getApplicationDocumentsDirectory();
        final file = File('${dir.path}/lite_outbox_$eventId.jpg');
        await file.writeAsBytes(bytes, flush: true);
        await LiteOfflineStore.instance.enqueue(
          LiteOutboxEntry(
            id: eventId,
            kind: LiteOutboxKind.photo,
            clientEventId: eventId,
            endpoint: '/sites/${Uri.encodeComponent(site.id)}/photos',
            method: 'POST',
            body: {
              'siteId': site.id,
              'projectId': site.projectId,
              'filePath': file.path,
              'fileName': fileName,
              'category': _category,
              'title': _titleCtrl.text.trim().isEmpty
                  ? 'Verified Site Photo'
                  : _titleCtrl.text.trim(),
              'caption': caption,
              'latitude': gps.latitude,
              'longitude': gps.longitude,
              'gpsAccuracyMeters': gps.accuracyMeters,
              'distanceMeters': ver.distanceMeters,
              'sha256': sha256Hex,
              'verificationStatus': ver.status.label,
              'isMockLocation': gps.isMocked,
              'capturedAt': capturedAt.toIso8601String(),
            },
            createdAt: DateTime.now().toUtc(),
            localUpdatedAt: DateTime.now().toUtc(),
          ),
        );
        if (!mounted) return;
        setState(() {
          _submitting = false;
          _submittedResult = (id: eventId, url: '', queuedOffline: true);
          _finalBackendStatus = SitePhotoVerificationStatus.uploadPending;
        });
        return;
      }

      final uploaded = widget.uploadPhotoFn != null
          ? await widget.uploadPhotoFn!(
              siteId: site.id,
              projectId: site.projectId,
              fileName: fileName,
              bytes: bytes,
              category: _category,
              title: _titleCtrl.text.trim().isEmpty
                  ? 'Verified Site Photo'
                  : _titleCtrl.text.trim(),
              caption: caption,
              latitude: gps.latitude,
              longitude: gps.longitude,
              gpsAccuracyMeters: gps.accuracyMeters,
              distanceMeters: ver.distanceMeters,
              sha256Hex: sha256Hex,
              verificationStatus: ver.status.label,
              isMockLocation: gps.isMocked,
              capturedAt: capturedAt,
              clientEventId: eventId,
              onProgress: (p) {
                if (mounted) setState(() => _uploadProgress = p);
              },
            )
          : await ApiService().uploadSiteMaterialAttachment(
              site.id,
              fileName: fileName,
              bytes: bytes,
              projectId: site.projectId.isNotEmpty ? site.projectId : null,
              category: _category,
              title: _titleCtrl.text.trim().isEmpty
                  ? 'Verified Site Photo'
                  : _titleCtrl.text.trim(),
              caption: caption,
              latitude: gps.latitude,
              longitude: gps.longitude,
              gpsAccuracyMeters: gps.accuracyMeters,
              distanceMeters: ver.distanceMeters,
              sha256Hex: sha256Hex,
              verificationStatus: ver.status.label,
              isMockLocation: gps.isMocked,
              capturedAt: capturedAt,
              clientEventId: eventId,
              onProgress: (p) {
                if (mounted) setState(() => _uploadProgress = p);
              },
            );

      if (!mounted) return;
      if (uploaded == null) {
        setState(() {
          _submitting = false;
          _finalBackendStatus = SitePhotoVerificationStatus.uploadFailed;
          _error =
              ApiService().lastMutationError ??
              'Photo upload rejected or failed on server.';
        });
        return;
      }

      setState(() {
        _submitting = false;
        _submittedResult = (
          id: uploaded.id,
          url: uploaded.url,
          queuedOffline: false,
        );
        _finalBackendStatus = ver.status;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _finalBackendStatus = SitePhotoVerificationStatus.uploadFailed;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  int get _currentStep {
    if (_submittedResult != null) return 3;
    if (_photoBytes != null) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!_canView(state)) {
      return LiteScaffold(
        persona: widget.persona,
        title: 'Site Photo Verification',
        showBackButton: true,
        body: const LiteStateView.error(
          'Site Photo Verification is not available for your role.',
        ),
      );
    }

    final projects = state.projects;
    final sites = state.sites.where((s) => s.projectId == _projectId).toList();
    final site = _currentSite(state);
    final canCapture = _canCapture(state);

    return LiteScaffold(
      persona: widget.persona,
      title: 'Site Photo Verification',
      showBackButton: true,
      body: _loadingScope
          ? const LiteStateView.loading()
          : ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                LiteGuidedStepBar(
                  currentStep: _currentStep,
                  totalSteps: 3,
                  stepTitle: _currentStep == 1
                      ? 'Select Site & Capture Live Photo'
                      : _currentStep == 2
                      ? 'Review Photo, GPS & Integrity'
                      : 'Verification Result',
                  nextHint: _currentStep == 1
                      ? 'Live rear-camera capture with fresh GPS coordinates.'
                      : _currentStep == 2
                      ? 'Confirm GPS accuracy, site distance, and SHA-256 before upload.'
                      : 'Backend upload confirmation recorded.',
                ),
                const SizedBox(height: 12),
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.danger),
                    ),
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (projects.isEmpty)
                  const LiteStateView.empty(
                    'No authorized zones or sites available.',
                  )
                else ...[
                  DropdownButtonFormField<String>(
                    key: ValueKey('photo_zone_${_projectId ?? 'none'}'),
                    initialValue: projects.any((p) => p.id == _projectId)
                        ? _projectId
                        : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Zone *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      for (final p in projects)
                        DropdownMenuItem(
                          value: p.id,
                          child: Text(p.name, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: _photoBytes != null
                        ? null
                        : (v) {
                            if (v == null) return;
                            final nextSites = state.sites
                                .where((s) => s.projectId == v)
                                .toList();
                            setState(() {
                              _projectId = v;
                              _siteId = nextSites.isNotEmpty
                                  ? nextSites.first.id
                                  : null;
                            });
                          },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    key: ValueKey('photo_site_${_siteId ?? 'none'}'),
                    initialValue: sites.any((s) => s.id == _siteId)
                        ? _siteId
                        : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Site *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      for (final s in sites)
                        DropdownMenuItem(
                          value: s.id,
                          child: Text(s.name, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: _photoBytes != null
                        ? null
                        : (v) => setState(() => _siteId = v),
                  ),
                ],
                if (site != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          site.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (site.location.isNotEmpty)
                          Text(site.location, style: AppTokens.caption),
                        const SizedBox(height: 4),
                        Text(
                          SitePhotoVerificationEngine.parseSiteCoordinates(
                                    site.gpsCoordinates,
                                  ) ==
                                  null
                              ? 'Site Coordinates: SITE LOCATION NOT CONFIGURED'
                              : 'Site Coordinates: ${site.gpsCoordinates}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                if (!canCapture)
                  const LiteStateView.empty(
                    'Read-only access: your role cannot capture or submit live site photos.',
                  )
                else if (_submittedResult != null) ...[
                  _buildResultCard(site!),
                ] else if (_photoBytes == null) ...[
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: const InputDecoration(
                      labelText: 'Photo Category',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      for (final c in _categories)
                        DropdownMenuItem(value: c.value, child: Text(c.label)),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _category = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Photo Title',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: (_capturing || site == null)
                          ? null
                          : _startLiveCapture,
                      icon: _capturing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.camera_alt_outlined),
                      label: Text(
                        _capturing
                            ? 'Capturing & Reading GPS…'
                            : 'Start Live Camera Capture',
                      ),
                    ),
                  ),
                ] else ...[
                  _buildReviewCard(site!),
                ],
              ],
            ),
    );
  }

  Widget _buildReviewCard(SiteItem site) {
    final ver = _verification!;
    final gps = _gpsReading;
    final st = ver.status;
    final statusColor = st == SitePhotoVerificationStatus.verified
        ? AppColors.success
        : st.canSubmit
        ? AppColors.warning
        : AppColors.danger;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(
              _photoBytes!,
              height: 210,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox(
                height: 120,
                child: Center(child: Text('Captured photo preview')),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: statusColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  st.label,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(ver.message, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _MetaLine(
            'File',
            '${_photoFileName ?? 'photo.jpg'} (${(_photoBytes!.length / 1024).toStringAsFixed(1)} KB)',
          ),
          if (ver.sha256Hex != null)
            _MetaLine('SHA-256', '${ver.sha256Hex!.substring(0, 16)}…'),
          if (_photoCapturedAt != null)
            _MetaLine(
              'Capture Time',
              DateFormat('dd MMM yyyy, HH:mm:ss')
                  .format(_photoCapturedAt!.toLocal()),
            ),
          if (gps != null) ...[
            _MetaLine(
              'GPS Coordinates',
              '${gps.latitude.toStringAsFixed(6)}, ${gps.longitude.toStringAsFixed(6)}',
            ),
            _MetaLine(
              'Measured Accuracy',
              '±${gps.accuracyMeters.toStringAsFixed(1)} m',
            ),
            if (gps.isMocked)
              const Text(
                'Warning: Device reported mock location provider.',
                style: TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
          ] else if (_gpsPermissionDenied)
            const _MetaLine('GPS Status', 'LOCATION PERMISSION DENIED')
          else if (_gpsServiceDisabled)
            const _MetaLine('GPS Status', 'LOCATION SERVICES DISABLED'),
          if (ver.distanceMeters != null)
            _MetaLine(
              'Distance from Site',
              '${ver.distanceMeters!.toStringAsFixed(0)} m',
            ),
          if (_submitting) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: _uploadProgress > 0 ? _uploadProgress : null,
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _submitting ? null : _startLiveCapture,
                icon: const Icon(Icons.camera_alt_outlined, size: 16),
                label: const Text('Retake'),
              ),
              OutlinedButton.icon(
                onPressed: (_submitting || _capturing) ? null : _refreshGpsOnly,
                icon: const Icon(Icons.my_location_outlined, size: 16),
                label: const Text('Refresh GPS'),
              ),
              FilledButton.icon(
                onPressed: (_submitting || !st.canSubmit || gps == null)
                    ? null
                    : _submitVerification,
                icon: const Icon(Icons.cloud_upload_outlined, size: 16),
                label: Text(
                  _submitting ? 'Submitting…' : 'Submit Verification',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard(SiteItem site) {
    final res = _submittedResult!;
    final st = _finalBackendStatus ?? SitePhotoVerificationStatus.uploadPending;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            res.queuedOffline
                ? 'Queued Offline for Sync'
                : 'Site Photo Submitted',
            style: AppTokens.h2,
          ),
          const SizedBox(height: 6),
          _MetaLine('Verification Status', st.label),
          _MetaLine('Site', site.name),
          if (res.id.isNotEmpty) _MetaLine('Photo Reference', res.id),
          if (_photoCapturedAt != null)
            _MetaLine(
              'Captured At',
              DateFormat('dd MMM yyyy, HH:mm:ss')
                  .format(_photoCapturedAt!.toLocal()),
            ),
          if (_verification?.distanceMeters != null)
            _MetaLine(
              'Site Distance',
              '${_verification!.distanceMeters!.toStringAsFixed(0)} m',
            ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => setState(() {
              _photoBytes = null;
              _photoFileName = null;
              _photoCapturedAt = null;
              _gpsReading = null;
              _verification = null;
              _submittedResult = null;
              _finalBackendStatus = null;
            }),
            icon: const Icon(Icons.add_a_photo_outlined, size: 16),
            label: const Text('Capture Another Photo'),
          ),
        ],
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
