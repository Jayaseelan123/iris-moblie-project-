import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/rbac_permissions.dart';
import '../lite/lite_plan.dart';
import '../models/json_values.dart';
import '../models/models.dart';
import '../models/overview_records.dart';
import '../network/network_monitor.dart';
import '../offline/lite_offline_store.dart';
import '../overview/overview_metrics.dart' as metrics;
import '../services/api_service.dart';
import '../utilities/app_logger.dart';
import '../../features/lite/lite_persona.dart';
import 'data_source.dart';

export 'data_source.dart';

class AppState extends ChangeNotifier with WidgetsBindingObserver {
  final ApiService _apiService = ApiService();
  StreamSubscription<bool>? _networkSub;
  StreamSubscription<AuthState>? _authSub;
  bool _disposed = false;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  static const String _languagePrefKey = 'iris_app_language';
  String _languageCode = 'en';
  String get languageCode => _languageCode;
  bool get isTamil => _languageCode == 'ta';

  Future<void> loadSavedLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_languagePrefKey);
      if ((saved == 'en' || saved == 'ta') && saved != _languageCode) {
        _languageCode = saved!;
        if (!_disposed) notifyListeners();
      }
    } catch (_) {
      // Safe no-op in tests without SharedPreferences channel.
    }
  }

  Future<void> setLanguage(String code) async {
    final normalized = code == 'ta' ? 'ta' : 'en';
    if (_languageCode == normalized) return;
    _languageCode = normalized;
    if (!_disposed) notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_languagePrefKey, normalized);
    } catch (_) {}
  }

  UserProfile? _user;
  UserProfile? get user => _user;
  set user(UserProfile? val) {
    _user = val;
    notifyListeners();
  }

  /// Least privilege until the membership lookup says otherwise.
  UserRole _currentRole = UserRole.teamMember;
  UserRole get currentRole => _currentRole;

  bool get isOrgAdmin => _currentRole == UserRole.organizationAdmin;
  bool get isTeamMember => !isOrgAdmin;
  bool get isSafetyOfficer =>
      !isOrgAdmin &&
      hasPermission(AppPermission.safetyCorrectiveActionManage) &&
      !hasPermission(AppPermission.projectUpdate);

  RbacContext get rbac {
    final orgId = _user?.organizationId;
    final activeMembership = memberships
        .where((m) => m.organizationId == orgId)
        .firstOrNull;
    final fallbackRoleId = switch (_currentRole) {
      UserRole.organizationAdmin => 'organization_admin',
      UserRole.projectManager => 'project_manager',
      UserRole.siteManager => 'civil_site_engineer',
      UserRole.financeManager => 'finance_manager',
      UserRole.storeManager => 'procurement_manager',
      UserRole.teamMember => 'worker',
    };
    final projId = selectedProject?.id;
    return RbacContext(
      organizationId: orgId,
      organizationRoleId: activeMembership?.roleId.isNotEmpty == true
          ? activeMembership!.roleId
          : fallbackRoleId,
      projectId: projId,
      projectRoleId: projId == null
          ? null
          : activeMembership?.projectRoles[projId],
      currentUserId: _apiService.appUserId ?? _user?.id,
      explicitPermissions: activeMembership?.permissions.toSet() ?? const {},
    );
  }

  bool isModuleDisabled(String moduleKey) =>
      _apiService.isModuleDisabled(moduleKey);

  bool hasPermission(String permission) => rbac.can(permission);

  bool hasAnyPermission(Iterable<String> permissions) =>
      rbac.canAny(permissions);

  /// True only when `/auth/me` returned this permission for the membership.
  /// Avoids optimistic role-fallback HTTP calls that production still 403s.
  bool hasServerPermission(String permission) {
    final granted = rbac.explicitPermissions;
    if (granted.isEmpty) return false;
    return granted.contains('*') || granted.contains(permission);
  }

  bool hasAnyServerPermission(Iterable<String> permissions) =>
      permissions.any(hasServerPermission);

  String get organizationName {
    final name = _user?.organizationName ?? '';
    return name.isEmpty ? 'No organization' : name;
  }

  List<OrgMembership> get memberships => _apiService.memberships;

  /// Why the organization could not be determined, or null.
  String? get membershipError => _apiService.membershipError;
  bool get isSignedIn => _apiService.hasSupabaseSession;
  bool get hasOrganization => _apiService.isValidUuid(_user?.organizationId);

  Project? _selectedProject;
  Project? get selectedProject =>
      _selectedProject ?? (_projects.isNotEmpty ? _projects.first : null);

  List<Project> _projects = [];
  List<Project> get projects => _projects;

  final List<Project> _pendingProjectSync = [];

  /// Projects the database did not accept. Never counted in any overview.
  List<Project> get pendingProjectSync =>
      List.unmodifiable(_pendingProjectSync);

  final List<TaskItem> _tasks = [];
  List<TaskItem> get tasks => _tasks;

  List<SiteItem> _rawSites = [];
  List<SiteItem> _sites = [];
  List<SiteItem> get sites => _sites;

  List<MaterialItem> _materials = [];
  List<MaterialItem> get materials => _materials;

  List<Employee> _employees = [];
  List<Employee> get employees => _employees;
  List<Employee> get activeMembers => _employees
      .where((e) => metrics.normalizeStatus(e.status) == 'active')
      .toList();

  List<WorkerOption> _workers = [];
  List<WorkerOption> get workers => _workers;
  bool _workersSeeded = false;

  final List<AiChatMessage> _aiMessages = [];
  List<AiChatMessage> get aiMessages => _aiMessages;
  bool _isAiLoading = false;
  bool get isAiLoading => _isAiLoading;
  String? _lastAiErrorPrompt;
  String? get lastAiErrorPrompt => _lastAiErrorPrompt;

  void clearAiMessages() {
    _aiMessages.clear();
    _lastAiErrorPrompt = null;
    notifyListeners();
  }

  List<ClientInvoice> _clientInvoices = [];
  List<ClientInvoice> get clientInvoices => _clientInvoices;

  List<ProcurementItem> _procurements = [];
  List<ProcurementItem> get procurements => _procurements;

  List<VendorItem> _vendors = [];
  List<VendorItem> get vendors => _vendors;

  List<WagePayable> _wagePayables = [];
  List<WagePayable> get wagePayables => _wagePayables;

  List<ClaimItem> _claims = [];
  List<ClaimItem> get claims => _claims;

  List<SubcontractorInvoice> _subcontractorInvoices = [];
  List<SubcontractorInvoice> get subcontractorInvoices =>
      _subcontractorInvoices;

  List<SupplierBill> _supplierBills = [];
  List<SupplierBill> get supplierBills => _supplierBills;

  List<PettyCashEntry> _pettyCash = [];
  List<PettyCashEntry> get pettyCash => _pettyCash;

  metrics.CashFloatSummary get cashFloatSummary =>
      metrics.CashFloatSummary.fromEntries(_pettyCash);

  List<PaymentRecord> _payments = [];
  List<PaymentRecord> get payments => _payments;

  metrics.PaymentLedgerSummary get paymentLedgerSummary =>
      metrics.PaymentLedgerSummary.fromPayments(_payments);

  List<SiteExpense> _siteExpenses = [];
  List<SiteExpense> get siteExpenses => _siteExpenses;

  List<AttendanceRecord> _attendance = [];
  List<AttendanceRecord> get attendance => _attendance;

  List<DailyReportRecord> _dailyReports = [];
  List<DailyReportRecord> get dailyReports => _dailyReports;

  List<ActivityRecord> _activities = [];
  List<ActivityRecord> get activities => _activities;

  List<ProgressUpdate> _progressUpdates = [];
  List<ProgressUpdate> get progressUpdates => _progressUpdates;

  List<IssueRecord> _issues = [];
  List<IssueRecord> get issues => _issues;
  List<IssueRecord> get openIssues =>
      _issues.where(metrics.isOpenIssue).toList();

  List<InspectionRecord> _inspections = [];
  List<InspectionRecord> get inspections => _inspections;

  List<RfiRecord> _rfis = [];
  List<RfiRecord> get rfis => _rfis;

  List<BudgetRecord> _budgets = [];
  List<BudgetRecord> get budgets => _budgets;

  List<ProjectArtifact> _estimates = [];
  List<ProjectArtifact> get estimates => _estimates;

  List<ProjectArtifact> _takeoffs = [];
  List<ProjectArtifact> get takeoffs => _takeoffs;

  List<ProjectArtifact> _documents = [];
  List<ProjectArtifact> get documents => _documents;

  List<ProjectArtifact> _sitePhotos = [];
  List<ProjectArtifact> get sitePhotos => _sitePhotos;

  List<BoqItemRecord> _boqItems = [];
  List<BoqItemRecord> get boqItems => _boqItems;

  /// No approvals table is exposed to this application, so this stays empty
  /// and the UI says the data is unavailable.
  List<ApprovalItem> _approvals = [];
  List<ApprovalItem> get approvals => _approvals;

  List<AuditLogItem> _auditLogs = [];
  List<AuditLogItem> get auditLogs => _auditLogs;
  int? _auditLogTotal;
  int get auditLogTotal => _auditLogTotal ?? _auditLogs.length;

  List<TeamInvitation> _invitations = [];
  List<TeamInvitation> get invitations => _invitations;
  int get pendingInvitationsCount =>
      metrics.countByStatus(_invitations.map((i) => i.status), 'pending');

  // ==========================================
  // SHARED OVERVIEW METRICS
  // ==========================================
  metrics.ReceivablesSummary get receivables =>
      metrics.ReceivablesSummary.from(_clientInvoices);

  metrics.CommitmentSummary get commitments => metrics.CommitmentSummary.from(
    expenses: _siteExpenses,
    purchaseOrders: _procurements,
    claims: _claims,
    subcontractorInvoices: _subcontractorInvoices,
    wagePayables: _wagePayables,
  );

  metrics.AttendanceSummary get attendanceSummary =>
      metrics.AttendanceSummary.from(_attendance);

  double get totalInvoiced => receivables.invoiced;
  double get totalOutstandingBalance => receivables.outstanding;
  double get totalCollected => receivables.collected;
  int get overdueInvoicesCount => receivables.overdueCount;

  int get pendingApprovalsCount =>
      metrics.countByStatus(_approvals.map((a) => a.status), 'pending');
  int get pendingClaimsCount => metrics.pendingClaimCount(_claims);
  int get activeProjectsCount => metrics.activeProjectCount(_projects);
  int get totalProjectsCount => _projects.length;
  int get trackedSitesCount => _sites.length;
  int get teamMembersCount => _employees.length;
  int get inProgressActivitiesCount =>
      metrics.inProgressActivityCount(_activities);
  String get auditLogsCount => display(DataSource.auditLogs, auditLogTotal);

  // ==========================================
  // LOAD STATE
  // ==========================================
  final Set<DataSource> _loaded = {};
  final Set<DataSource> _failed = {};
  final Set<DataSource> _denied = {};

  /// Whether [source] has been read successfully at least once this session.
  bool has(DataSource source) => _loaded.contains(source);

  /// Sources whose most recent read failed (list was cleared — not stale).
  Set<DataSource> get failedSources => Set.unmodifiable(_failed);

  /// Sources skipped because the current role lacks permission (not empty data).
  Set<DataSource> get deniedSources => Set.unmodifiable(_denied);

  bool isDenied(DataSource source) => _denied.contains(source);

  /// A value for the UI: an em dash until its source has actually loaded.
  /// Denied (no permission) also shows em dash — never a fake zero.
  String display(DataSource source, Object value) =>
      (has(source) && !isDenied(source)) ? '$value' : '—';

  DateTime? _lastSyncedAt;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  bool _isFetchingLive = false;
  bool get isFetchingLive => _isFetchingLive;

  String? _fetchStatusMessage;
  String? get fetchStatusMessage => _fetchStatusMessage;

  bool _isDatabaseConnected = false;
  bool get isDatabaseConnected => _isDatabaseConnected;

  String _databaseHealthStatus = 'unknown';
  String get databaseHealthStatus => _databaseHealthStatus;

  AppState() {
    loadSavedLanguage();
    final current = _apiService.currentUser;
    if (current != null) {
      _user = current;
      _currentRole = current.role;
    }
    _discardLegacyLocalProjects();

    if (_apiService.hasSupabaseSession) {
      fetchLiveData(silent: true);
      startRealtimeSync();
    }
    if (_apiService.isSupabaseInitialized) {
      _authSub = _apiService.supabase.auth.onAuthStateChange.listen(
        (event) async {
          if (event.event == AuthChangeEvent.signedOut) {
            // Unexpected local sign-out (e.g. Supabase recoverSession race)
            // used to wipe the session mid-sync and cascade HTTP 401s.
            final restored = await _apiService.tryRestoreSession();
            if (restored) {
              AppLogger.info(
                'AppState',
                'Restored session after unexpected local sign-out',
              );
              return;
            }
            stopRealtimeSync();
            _apiService.forgetIdentity();
            _clearSessionData();
          }
        },
        onError: (Object e) {
          AppLogger.warn('AppState', 'Auth state stream error: $e');
        },
      );
    }

    try {
      WidgetsBinding.instance.addObserver(this);
      _networkSub = NetworkMonitor().onOnlineChanged.listen((isOnline) {
        if (isOnline) {
          retrySyncPendingProjects();
          fetchLiveData(silent: true, force: true);
          startRealtimeSync();
        }
      });
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      fetchLiveData(silent: true);
      startRealtimeSync();
    }
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  /// Earlier builds cached Projects on the device; remove those copies.
  Future<void> _discardLegacyLocalProjects() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('iris_local_projects');
      await prefs.remove('iris_pending_project_sync');
    } catch (_) {}
  }

  RealtimeChannel? _realtimeChannel;
  Timer? _realtimeDebounce;
  bool _isRealtimeSubscribed = false;
  bool get isRealtimeSubscribed => _isRealtimeSubscribed;

  static const _realtimeTables = [
    'Projects',
    'sites',
    'users',
    'organization_members',
    'invitations',
    'client_invoices',
    'purchase_orders',
    'vendors',
    'wage_payables',
    'subcontractor_claims',
    'subcontractor_invoices',
    'site_expenses',
    'attendance',
    'daily_reports',
    'activities',
    'progress_updates',
    'issues',
    'rfis',
    'budgets',
    'audit_logs',
  ];

  /// Subscribe to Supabase PostgreSQL change events across shared tables.
  /// Events only arrive for tables the database publishes.
  void startRealtimeSync() {
    if (!_apiService.hasSupabaseSession || _realtimeChannel != null) return;
    try {
      final channel = _apiService.supabase.channel('iris_postgres_sync');
      for (final table in _realtimeTables) {
        channel.onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          callback: (_) {
            _realtimeDebounce?.cancel();
            _realtimeDebounce = Timer(
              const Duration(
                seconds: 15,
              ) /* each reload costs many API requests */,
              () {
                fetchLiveData(silent: true, force: true);
              },
            );
          },
        );
      }
      channel.subscribe((status, _) {
        _isRealtimeSubscribed = status == RealtimeSubscribeStatus.subscribed;
        notifyListeners();
      });
      _realtimeChannel = channel;
    } catch (_) {
      _isRealtimeSubscribed = false;
    }
  }

  Future<void> stopRealtimeSync() async {
    _realtimeDebounce?.cancel();
    _realtimeDebounce = null;
    final ch = _realtimeChannel;
    _realtimeChannel = null;
    _isRealtimeSubscribed = false;
    if (ch != null) {
      try {
        await _apiService.supabase.removeChannel(ch);
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _disposed = true;
    try {
      WidgetsBinding.instance.removeObserver(this);
    } catch (_) {}
    _networkSub?.cancel();
    _networkSub = null;
    _authSub?.cancel();
    _authSub = null;
    stopRealtimeSync();
    super.dispose();
  }

  bool get isAuthenticated =>
      _apiService.authToken != null && _apiService.currentUser != null;

  /// Changes which views are shown. It grants no database access: every read
  /// and write is still authorised by the database.
  void switchRole(UserRole role) {
    _currentRole = role;
    final u = _user;
    if (u != null) {
      _user = UserProfile(
        id: u.id,
        email: u.email,
        fullName: u.fullName,
        role: role,
        organizationName: u.organizationName,
        organizationId: u.organizationId,
        avatarUrl: u.avatarUrl,
      );
    }
    notifyListeners();
  }

  /// Switches tenant and reloads everything for it.
  Future<bool> setActiveOrganization(String organizationId) async {
    try {
      await LiteOfflineStore.instance.clearSensitive();
    } catch (_) {}
    if (!await _apiService.setActiveOrganization(organizationId)) return false;
    try {
      await LiteOfflineStore.instance.clearSensitive();
    } catch (_) {}
    _generation++;
    _clearData();
    _adoptCurrentUser();
    notifyListeners();
    await fetchLiveData(force: true);
    return true;
  }

  void _adoptCurrentUser() {
    final current = _apiService.currentUser;
    if (current != null) {
      _user = current;
      _currentRole = current.role;
    }
  }

  void selectProject(Project project) {
    _selectedProject = project;
    notifyListeners();
  }

  // ==========================================
  // SYNCHRONIZATION
  // ==========================================
  static const Duration _navigationRefreshInterval = Duration(minutes: 5);
  Future<void>? _inFlight;
  bool _refetchRequested = false;
  int _generation = 0;

  /// Synchronize app state with the shared Supabase PostgreSQL database.
  ///
  /// Concurrent calls share one request. A [force] call made while a request is
  /// running queues exactly one more pass. A non-forced call right after a
  /// successful sync is skipped, so screen navigation does not refetch.
  Future<void> fetchLiveData({
    bool silent = false,
    bool force = false,
    bool skipMembershipRefresh = false,
    bool liteOnly = false,
  }) {
    final running = _inFlight;
    if (running != null) {
      if (force) _refetchRequested = true;
      return running;
    }
    final last = _lastSyncedAt;
    if (!force &&
        last != null &&
        DateTime.now().difference(last) < _navigationRefreshInterval) {
      return Future.value();
    }
    final future = _runFetch(
      silent,
      skipMembershipRefresh: skipMembershipRefresh,
      liteOnly: liteOnly,
    );
    _inFlight = future;
    return future.whenComplete(() => _inFlight = null);
  }

  Future<void> _runFetch(
    bool silent, {
    bool skipMembershipRefresh = false,
    bool liteOnly = false,
  }) async {
    _isFetchingLive = true;
    if (!silent) notifyListeners();
    var skipNextMembership = skipMembershipRefresh;
    try {
      do {
        _refetchRequested = false;
        // Throttled multi-site sync (1.1s gaps) routinely exceeds 45s.
        await _fetchOnce(
          skipMembershipRefresh: skipNextMembership,
          liteOnly: liteOnly,
        ).timeout(
          const Duration(seconds: 180),
          onTimeout: () {
            AppLogger.warn(
              'AppState',
              'Sync timed out after 180s; releasing loading state.',
            );
            _fetchStatusMessage = 'Sync timed out — pull down to retry.';
          },
        );
        skipNextMembership = false;
      } while (_refetchRequested && !_disposed);
    } finally {
      _isFetchingLive = false;
      notifyListeners();
    }
  }

  /// Ensures a live Supabase session before the next sync stage.
  Future<bool> _ensureSessionForFetch() async {
    if (_apiService.hasSupabaseSession) return true;
    return _apiService.tryRestoreSession();
  }

  Future<void> _fetchOnce({
    bool skipMembershipRefresh = false,
    bool liteOnly = false,
  }) async {
    final generation = _generation;
    // Signed out, nothing is requested from the server.
    if (!await _ensureSessionForFetch()) {
      _isDatabaseConnected = false;
      _databaseHealthStatus = 'not checked';
      _fetchStatusMessage = 'Sign in to load organization data';
      return;
    }
    final healthFuture = _apiService.checkDatabaseHealth();
    final previousOrg = _user?.organizationId;
    if (!skipMembershipRefresh || _apiService.activeOrganizationId == null) {
      // Organization first: nothing organization-specific loads without it.
      await _apiService.refreshMemberships();
    }
    final health = await healthFuture;
    if (generation != _generation) return;
    _isDatabaseConnected = health['connected'] == true;
    _databaseHealthStatus = (health['database'] ?? 'unknown').toString();
    _adoptCurrentUser();
    final orgId = _apiService.activeOrganizationId;
    if (orgId == null || (previousOrg != null && previousOrg != orgId)) {
      _clearData();
    }
    if (orgId == null) {
      _fetchStatusMessage =
          _apiService.membershipError ??
          'No organization membership found for this account';
      return;
    }

    var succeeded = 0;
    Future<void> load<T>(
      DataSource source,
      Future<T?> Function() read,
      void Function(T) apply, {
      required T empty,
    }) async {
      T? result;
      try {
        result = await read();
      } catch (e) {
        AppLogger.warn('AppState', '${source.label} load failed: $e');
      }
      if (generation != _generation) return;
      if (result == null) {
        // Clear stale rows — never keep another sync/org's data after failure.
        apply(empty);
        _failed.add(source);
        _loaded.remove(source);
        _denied.remove(source);
      } else {
        apply(result);
        succeeded++;
        _loaded.add(source);
        _failed.remove(source);
        _denied.remove(source);
      }
    }

    /// Skip modules this role cannot read — avoids expected 403 spam.
    /// Denied sources stay unloaded so the UI shows "—" not a fake zero.
    Future<void> loadIfAllowed<T>(
      DataSource source,
      bool allowed,
      Future<T?> Function() read,
      void Function(T) apply,
      T empty,
    ) async {
      if (!allowed) {
        if (generation != _generation) return;
        apply(empty);
        _denied.add(source);
        _loaded.remove(source);
        _failed.remove(source);
        return;
      }
      await load(source, read, apply, empty: empty);
    }

    final canFinance =
        hasPermission(AppPermission.financeBudgetView) ||
        hasAnyPermission(const [
          AppPermission.financeInvoiceCreate,
          AppPermission.financeInvoiceReview,
          AppPermission.financePaymentInitiate,
        ]);
    final canProcurement =
        !liteOnly &&
        hasAnyPermission(const [
          AppPermission.procurementRequestCreate,
          AppPermission.procurementRequestReview,
          AppPermission.procurementPoCreate,
          AppPermission.procurementPoApprove,
          AppPermission.procurementVendorManage,
        ]) &&
        !_apiService.isModuleDisabled('Purchase orders') &&
        !_apiService.isModuleDisabled('procurement');
    final canLabour = hasAnyPermission(const [
      AppPermission.labourView,
      AppPermission.labourAttendanceMark,
      AppPermission.labourAttendanceReview,
      AppPermission.labourWorkerManage,
    ]);
    // Backend site.progress.view is stricter than execution.view alone.
    final canFieldProgress = hasAnyPermission(const [
      AppPermission.executionDailyReportCreate,
      AppPermission.executionProgressUpdate,
      AppPermission.executionMeasurementCreate,
    ]);
    // Inspections/photos: only when the server membership grants the exact
    // site permission codes. Role-fallback must not fire these (production
    // still 403s safety_officer for qaqc.ncr.view / site.photo.view).
    final canInspections = hasAnyServerPermission(const [
      AppPermission.qaqcNcrView,
      AppPermission.qaqcInspectionReview,
      AppPermission.safetyAuditView,
      AppPermission.safetyView,
    ]);
    final canSafety = hasAnyPermission(const [
      AppPermission.safetyAuditView,
      AppPermission.safetyAuditCreate,
      AppPermission.safetyStopWork,
    ]);
    final canSitePhotos = hasAnyServerPermission(const [
      AppPermission.sitePhotoView,
      AppPermission.sitePhotoUpload,
    ]);
    final canDesign = hasPermission(AppPermission.designView);
    final canBoq = hasPermission(AppPermission.boqView);
    final canAudit = hasPermission(AppPermission.auditLogView);
    final canInvite = hasAnyPermission(const [
      AppPermission.membershipInvite,
      AppPermission.membershipView,
    ]);
    final canClaims = hasAnyPermission(const [
      AppPermission.boqApprove,
      AppPermission.financeInvoiceReview,
      AppPermission.financeInvoiceCreate,
    ]);
    final canExecutionView = hasPermission(AppPermission.executionView);

    final api = _apiService;
    // Stage 1a: Core org navigation (few requests) so UI can render quickly.
    await Future.wait([
      load<List<Project>>(DataSource.projects, api.fetchLiveProjects, (v) {
        _projects = v;
        if (_selectedProject == null ||
            !v.any((p) => p.id == _selectedProject!.id)) {
          _selectedProject = v.isNotEmpty ? v.first : null;
        }
      }, empty: const []),
      load<List<Map<String, dynamic>>>(
        DataSource.sites,
        api.fetchLiveSites,
        (v) => _rawSites = v.map(SiteItem.fromJson).toList(),
        empty: const [],
      ),
      load<List<Employee>>(
        DataSource.members,
        api.fetchLiveMembers,
        (v) => _employees = v,
        empty: const [],
      ),
    ]);
    if (generation != _generation) return;
    _deriveSites();
    notifyListeners();

    // Stage 1b: Site fan-outs one resource at a time (avoids HTTP 429).
    await loadIfAllowed<List<ActivityRecord>>(
      DataSource.activities,
      canFieldProgress,
      api.fetchLiveActivities,
      (v) => _activities = v,
      const [],
    );
    if (generation != _generation) return;
    await loadIfAllowed<List<ProgressUpdate>>(
      DataSource.progress,
      canFieldProgress,
      api.fetchLiveProgressUpdates,
      (v) => _progressUpdates = v,
      const [],
    );
    if (generation != _generation) return;
    await loadIfAllowed<List<IssueRecord>>(
      DataSource.issues,
      canExecutionView || canFieldProgress || canSafety,
      api.fetchLiveIssues,
      (v) => _issues = v,
      const [],
    );
    if (generation != _generation) return;
    await loadIfAllowed<List<InspectionRecord>>(
      DataSource.inspections,
      canInspections,
      api.fetchLiveInspections,
      (v) => _inspections = v,
      const [],
    );
    if (generation != _generation) return;
    notifyListeners();

    // Session can vanish between stages (local sign-out / recover race).
    // Restore from backup before Stage 2, otherwise every call 401s.
    if (!await _ensureSessionForFetch()) {
      _fetchStatusMessage = 'Session expired. Please sign in again.';
      return;
    }
    if (generation != _generation) return;

    // Stage 2a: Organization-scoped modules (one request each) in parallel.
    await Future.wait([
      loadIfAllowed<List<ClientInvoice>>(
        DataSource.invoices,
        canFinance,
        api.fetchLiveClientInvoices,
        (v) => _clientInvoices = v,
        const [],
      ),
      loadIfAllowed<List<ProcurementItem>>(
        DataSource.purchaseOrders,
        canProcurement,
        api.fetchLivePurchaseOrders,
        (v) => _procurements = v,
        const [],
      ),
      loadIfAllowed<List<VendorItem>>(
        DataSource.vendors,
        canProcurement,
        api.fetchLiveVendors,
        (v) => _vendors = v,
        const [],
      ),
      loadIfAllowed<List<WagePayable>>(
        DataSource.wages,
        canFinance || canLabour,
        api.fetchLiveWagePayables,
        (v) => _wagePayables = v,
        const [],
      ),
      loadIfAllowed<List<ClaimItem>>(
        DataSource.claims,
        canClaims,
        api.fetchLiveClaims,
        (v) => _claims = v,
        const [],
      ),
      loadIfAllowed<List<SubcontractorInvoice>>(
        DataSource.subcontractorInvoices,
        canClaims || canFinance,
        api.fetchLiveSubcontractorInvoices,
        (v) => _subcontractorInvoices = v,
        const [],
      ),
      loadIfAllowed<List<SupplierBill>>(
        DataSource.supplierBills,
        canFinance,
        api.fetchLiveSupplierBills,
        (v) => _supplierBills = v,
        const [],
      ),
      loadIfAllowed<List<PettyCashEntry>>(
        DataSource.pettyCash,
        canFinance,
        api.fetchLivePettyCash,
        (v) => _pettyCash = v,
        const [],
      ),
      loadIfAllowed<List<PaymentRecord>>(
        DataSource.payments,
        canFinance,
        api.fetchLivePayments,
        (v) => _payments = v,
        const [],
      ),
      loadIfAllowed<List<BudgetRecord>>(
        DataSource.budgets,
        canFinance,
        api.fetchLiveBudgets,
        (v) => _budgets = v,
        const [],
      ),
      loadIfAllowed<List<AuditLogItem>>(
        DataSource.auditLogs,
        canAudit,
        api.fetchLiveAuditLogs,
        (v) => _auditLogs = v,
        const [],
      ),
      loadIfAllowed<List<TeamInvitation>>(
        DataSource.invitations,
        canInvite,
        api.fetchLiveInvitations,
        (v) => _invitations = v,
        const [],
      ),
    ]);
    if (generation != _generation) return;
    if (!await _ensureSessionForFetch()) {
      _fetchStatusMessage = 'Session expired. Please sign in again.';
      return;
    }
    if (generation != _generation) return;

    // Stage 2b: Site Console sources — sequential fan-outs (daily reports,
    // expenses, attendance, RFIs, materials, photos). Parallel here was the
    // main cause of RATE_LIMIT_EXCEEDED on multi-site orgs.
    await loadIfAllowed<List<DailyReportRecord>>(
      DataSource.dailyReports,
      canFieldProgress || canExecutionView,
      api.fetchLiveDailyReports,
      (v) => _dailyReports = v,
      const [],
    );
    if (generation != _generation) return;
    await loadIfAllowed<List<SiteExpense>>(
      DataSource.siteExpenses,
      canFinance,
      api.fetchLiveSiteExpenses,
      (v) => _siteExpenses = v,
      const [],
    );
    if (generation != _generation) return;
    await loadIfAllowed<List<AttendanceRecord>>(
      DataSource.attendance,
      canLabour,
      api.fetchLiveAttendance,
      (v) => _attendance = v,
      const [],
    );
    if (generation != _generation) return;
    await loadIfAllowed<List<RfiRecord>>(
      DataSource.rfis,
      canExecutionView || canFieldProgress || canDesign,
      api.fetchLiveRfis,
      (v) => _rfis = v,
      const [],
    );
    if (generation != _generation) return;
    await loadIfAllowed<List<MaterialItem>>(
      DataSource.materials,
      canProcurement || canLabour,
      api.fetchLiveMaterials,
      (v) => _materials = v,
      const [],
    );
    if (generation != _generation) return;
    await loadIfAllowed<List<ProjectArtifact>>(
      DataSource.sitePhotos,
      canSitePhotos,
      api.fetchLiveSitePhotos,
      (v) => _sitePhotos = v,
      const [],
    );
    if (generation != _generation) return;
    _deriveSites();
    notifyListeners();

    // Stage 2c: Heavier per-Project fan-outs (estimates/takeoffs/documents/boq).
    await loadIfAllowed<List<ProjectArtifact>>(
      DataSource.estimates,
      !liteOnly && (canDesign || canBoq),
      api.fetchLiveEstimates,
      (v) => _estimates = v,
      const [],
    );
    if (generation != _generation) return;
    await loadIfAllowed<List<ProjectArtifact>>(
      DataSource.takeoffs,
      !liteOnly && (canDesign || canBoq),
      api.fetchLiveTakeoffs,
      (v) => _takeoffs = v,
      const [],
    );
    if (generation != _generation) return;
    await loadIfAllowed<List<ProjectArtifact>>(
      DataSource.documents,
      canDesign || hasPermission(AppPermission.projectView),
      api.fetchLiveDocuments,
      (v) => _documents = v,
      const [],
    );
    if (generation != _generation) return;
    await loadIfAllowed<List<BoqItemRecord>>(
      DataSource.boq,
      !liteOnly && canBoq,
      () => api.fetchLiveBoqItems(_projects.map((p) => p.id).toList()),
      (v) => _boqItems = v,
      const [],
    );
    if (canAudit) {
      final auditTotal = await api.fetchAuditLogCount();
      if (generation != _generation) return;
      _auditLogTotal = auditTotal;
    } else {
      _auditLogTotal = 0;
    }
    if (generation != _generation) return;
    _deriveSites();

    // A permanently unreadable table must not make every navigation refetch.
    if (succeeded > 0) _lastSyncedAt = DateTime.now();
    if (_failed.isEmpty) {
      _fetchStatusMessage = 'Synchronized with the IRIS backend';
    } else {
      final reasons = _failed
          .map((s) => api.readErrors[s.label])
          .whereType<String>()
          .toSet()
          .take(3)
          .join(' ');
      _fetchStatusMessage =
          'Could not load: ${_failed.map((s) => s.label).join(', ')}.'
          '${reasons.isEmpty ? '' : ' $reasons'}';
    }
  }

  /// Fills each site's workforce and report freshness from related tables.
  void _deriveSites() {
    _sites = _rawSites.map((site) {
      final summary = metrics.AttendanceSummary.from(
        _attendance.where((a) => a.siteId == site.id),
      );
      final lastReport = metrics.latestReportDate(
        _dailyReports.where((r) => r.siteId == site.id),
      );
      return site.copyWith(
        activeWorkers: summary.presentOnLatestDate,
        lastReportDate: lastReport,
        lastUpdated: has(DataSource.dailyReports)
            ? formatDate(lastReport, 'No reports')
            : 'Not available',
      );
    }).toList();
  }

  void _clearData() {
    _projects = [];
    _selectedProject = null;
    _rawSites = [];
    _sites = [];
    _employees = [];
    _workers = [];
    _workersSeeded = false;
    _clientInvoices = [];
    _procurements = [];
    _vendors = [];
    _wagePayables = [];
    _claims = [];
    _subcontractorInvoices = [];
    _supplierBills = [];
    _pettyCash = [];
    _payments = [];
    _siteExpenses = [];
    _attendance = [];
    _dailyReports = [];
    _activities = [];
    _progressUpdates = [];
    _issues = [];
    _inspections = [];
    _rfis = [];
    _budgets = [];
    _estimates = [];
    _takeoffs = [];
    _documents = [];
    _sitePhotos = [];
    _boqItems = [];
    _materials = [];
    _approvals = [];
    _auditLogs = [];
    _auditLogTotal = null;
    _invitations = [];
    _tasks.clear();
    _aiMessages.clear();
    _pendingProjectSync.clear();
    _loaded.clear();
    _failed.clear();
    _denied.clear();
    _lastSyncedAt = null;
  }

  /// Places records in memory as if they had been read, so widget tests can
  /// check what each overview renders without touching a database.
  @visibleForTesting
  void seedForTest({
    List<Project> projects = const [],
    List<SiteItem> sites = const [],
    List<Employee> members = const [],
    List<ClientInvoice> invoices = const [],
    List<ProcurementItem> purchaseOrders = const [],
    List<VendorItem> vendors = const [],
    List<WagePayable> wages = const [],
    List<ClaimItem> claims = const [],
    List<SubcontractorInvoice> subcontractorInvoices = const [],
    List<SiteExpense> siteExpenses = const [],
    List<AttendanceRecord> attendance = const [],
    List<DailyReportRecord> dailyReports = const [],
    List<ActivityRecord> activities = const [],
    List<IssueRecord> issues = const [],
    List<InspectionRecord> inspections = const [],
    List<BudgetRecord> budgets = const [],
    List<MaterialItem> materials = const [],
    List<ProjectArtifact> documents = const [],
    List<AuditLogItem> auditLogs = const [],
    int? auditLogTotal,
    List<WorkerOption>? workers,
  }) {
    _projects = List.of(projects);
    _rawSites = List.of(sites);
    _employees = List.of(members);
    if (workers != null) {
      _workers = List.of(workers);
      _workersSeeded = true;
    }
    _clientInvoices = List.of(invoices);
    _procurements = List.of(purchaseOrders);
    _vendors = List.of(vendors);
    _wagePayables = List.of(wages);
    _claims = List.of(claims);
    _subcontractorInvoices = List.of(subcontractorInvoices);
    _siteExpenses = List.of(siteExpenses);
    _attendance = List.of(attendance);
    _dailyReports = List.of(dailyReports);
    _activities = List.of(activities);
    _issues = List.of(issues);
    _inspections = List.of(inspections);
    _budgets = List.of(budgets);
    _materials = List.of(materials);
    _documents = List.of(documents);
    _auditLogs = List.of(auditLogs);
    _auditLogTotal = auditLogTotal;
    _loaded.addAll(DataSource.values);
    _deriveSites();
    notifyListeners();
  }

  /// Drops every trace of the session so nothing leaks into the next one.
  void _clearSessionData() {
    _generation++;
    _clearData();
    _user = null;
    _currentRole = UserRole.teamMember;
    _isDatabaseConnected = false;
    _databaseHealthStatus = 'unknown';
    _fetchStatusMessage = null;
    notifyListeners();
  }

  Future<Map<String, dynamic>> login(
    String email,
    String password, {
    bool rememberMe = true,
  }) async {
    _isLoading = true;
    notifyListeners();
    final result = await _apiService.login(
      email,
      password,
      rememberMe: rememberMe,
    );
    _isLoading = false;
    if (result['success'] == true) {
      _clearSessionData();
      _adoptCurrentUser();
      unawaited(
        logAuditAction(
          action: isOrgAdmin ? 'Admin Login' : 'Team Member Login',
          module: 'Auth',
          details: 'Authenticated session started.',
        ),
      );
      unawaited(fetchLiveData(force: true, skipMembershipRefresh: true));
      startRealtimeSync();
    }
    notifyListeners();
    return result;
  }

  Future<void>? _logoutInFlight;

  Future<void> logout() {
    final running = _logoutInFlight;
    if (running != null) return running;
    final future = _performLogout();
    _logoutInFlight = future;
    return future.whenComplete(() => _logoutInFlight = null);
  }

  Future<void> _performLogout() async {
    try {
      // Audit while session is still valid, then sign out (never as anon).
      await logAuditAction(
        action: 'Logout',
        module: 'Auth',
        details: 'Session closed.',
      );
    } catch (_) {}
    try {
      await stopRealtimeSync();
    } catch (_) {}
    try {
      await _apiService.logout();
    } finally {
      try {
        await LiteOfflineStore.instance.clearSensitive();
      } catch (_) {}
      _clearSessionData();
    }
  }

  /// Records an audit entry in the database. The list on screen only ever
  /// shows entries read back from the database.
  Future<bool> logAuditAction({
    required String action,
    required String module,
    required String details,
    String? recordType,
    String? recordId,
    String? projectId,
    String? siteId,
  }) async {
    final entryId = _apiService.generateUuidV4();
    final entry = AuditLogItem(
      id: entryId,
      action: action,
      userName: _user?.fullName ?? '',
      userEmail: _user?.email ?? '',
      role: _user?.role.displayName ?? '',
      module: module,
      recordType: recordType ?? module,
      recordId: _apiService.isValidUuid(recordId) ? recordId! : entryId,
      timestamp: formatDateTime(DateTime.now()),
      ipAddress: '',
      details: details,
    );
    try {
      return await _apiService.createLiveAuditLog(
        entry,
        projectId: projectId,
        siteId: siteId,
      );
    } catch (e) {
      AppLogger.warn('AppState', 'Audit logging non-fatal error: $e');
      return false;
    }
  }

  // ==========================================
  // CONFIRMED MUTATIONS
  // The UI changes only after the database accepts a write, then reloads.
  // ==========================================
  String? get lastMutationError => _apiService.lastMutationError;

  Future<bool> _commit(
    Future<bool> write, {
    required String action,
    required String module,
    required String details,
    String? recordType,
    String? recordId,
    String? projectId,
    String? siteId,
  }) async {
    if (!await write) return false;
    unawaited(
      logAuditAction(
        action: action,
        module: module,
        details: details,
        recordType: recordType,
        recordId: recordId,
        projectId: projectId,
        siteId: siteId,
      ),
    );
    await fetchLiveData(silent: true, force: true, skipMembershipRefresh: true);
    return true;
  }

  Future<bool> addProject(Project project) async {
    final ok = await _commit(
      _apiService.createLiveProject(project),
      action: 'Project Initialized',
      module: 'Projects',
      details: 'Created Project ${project.name} (${project.id})',
      recordType: 'Project',
      recordId: project.id,
      projectId: project.id,
    );
    return ok;
  }

  Future<int> retrySyncPendingProjects() async {
    if (_pendingProjectSync.isEmpty || !_apiService.hasSupabaseSession) {
      return 0;
    }
    var synced = 0;
    for (final project in List<Project>.of(_pendingProjectSync)) {
      if (await _apiService.createLiveProject(project)) {
        synced++;
        _pendingProjectSync.removeWhere((p) => p.id == project.id);
      }
    }
    notifyListeners();
    if (synced > 0) await fetchLiveData(silent: true, force: true);
    return synced;
  }

  Future<bool> deleteProject(String id) => _commit(
    _apiService.deleteLiveProject(id),
    action: 'Project Deleted',
    module: 'Projects',
    details: 'Deleted Project $id',
  );

  Future<bool> editProject(Project project) => _commit(
    _apiService.updateLiveProject(project),
    action: 'Project Updated',
    module: 'Projects',
    details: 'Updated Project details for ${project.name}',
  );

  Future<bool> addSite(SiteItem site) => _commit(
    _apiService.createLiveSite(site),
    action: 'Site Provisioned',
    module: 'Sites',
    details: 'Created site ${site.name} in ${site.location}',
    recordType: 'site',
    recordId: site.id,
    projectId: site.projectId,
    siteId: site.id,
  );

  Future<bool> deleteSite(String id) => _commit(
    _apiService.deleteLiveSite(id),
    action: 'Site Deleted',
    module: 'Sites',
    details: 'Deleted site $id',
  );

  Future<bool> addMaterial(MaterialItem item) => _commit(
    _apiService.createLiveMaterial(item),
    action: 'Material Provisioned',
    module: 'Procurement',
    details: 'Added material item ${item.name} (${item.unit})',
    recordType: 'material',
    recordId: item.id,
  );

  Future<bool> updateMaterial(MaterialItem item) => _commit(
    _apiService.updateLiveMaterial(item),
    action: 'Material Updated',
    module: 'Procurement',
    details: 'Updated material item ${item.name}',
    recordType: 'material',
    recordId: item.id,
  );

  Future<bool> deleteMaterial(String id) => _commit(
    _apiService.deleteLiveMaterial(id),
    action: 'Material Deleted',
    module: 'Procurement',
    details: 'Deleted material item $id',
    recordType: 'material',
    recordId: id,
  );

  Future<bool> addClientInvoice(ClientInvoice invoice) => _commit(
    _apiService.createLiveClientInvoice(invoice),
    action: 'Client Invoice Created',
    module: 'Finance',
    details:
        'Created ${invoice.invoiceNumber} for ${invoice.clientName} of ${formatInr(invoice.amount)}',
  );

  Future<bool> addSupplierBill(SupplierBill bill) => _commit(
    _apiService.createLiveSupplierBill(bill),
    action: 'Supplier Bill Recorded',
    module: 'Finance',
    details:
        'Recorded ${bill.billNumber.isEmpty ? 'supplier bill' : bill.billNumber} of ${formatInr(bill.totalAmount)}',
  );

  Future<bool> addPettyCashEntry(PettyCashEntry entry) => _commit(
    _apiService.createLivePettyCashEntry(entry),
    action: 'Float Entry Recorded',
    module: 'Finance',
    details:
        'Recorded ${entry.normalizedType} "${entry.title}" of ${formatInr(entry.amount)}',
  );

  Future<bool> addPaymentRecord(PaymentRecord payment) => _commit(
    _apiService.createLivePayment(payment),
    action: 'Payment Recorded',
    module: 'Finance',
    details:
        'Recorded ${payment.normalizedTarget} payment of ${formatInr(payment.amount)}',
  );

  Future<bool> updateClientInvoiceStatus(String id, String newStatus) async {
    final matches = _clientInvoices.where((i) => i.id == id);
    if (matches.isEmpty) return false;
    final invoice = matches.first;
    return _commit(
      _apiService.updateLiveClientInvoiceStatus(
        id,
        newStatus,
        paidAmount: newStatus.toLowerCase() == 'paid' ? invoice.amount : null,
      ),
      action: 'Invoice Status Updated',
      module: 'Finance',
      details: 'Invoice ${invoice.invoiceNumber} marked as $newStatus',
    );
  }

  Future<bool> addProcurementItem(ProcurementItem item) => _commit(
    _apiService.createLivePurchaseOrder(item),
    action: 'PO Created',
    module: 'Procurement',
    details: 'Created ${item.poNumber} for ${formatInr(item.amount)}',
  );

  Future<bool> updateProcurementStatus(String id, String newStatus) => _commit(
    _apiService.updateLivePurchaseOrderStatus(id, newStatus),
    action: 'PO Status Changed',
    module: 'Procurement',
    details: 'Purchase order $id status updated to $newStatus',
  );

  Future<bool> addVendorItem(VendorItem vendor) => _commit(
    _apiService.createLiveVendor(vendor),
    action: 'Vendor Registered',
    module: 'Procurement',
    details: 'Registered ${vendor.name} (${vendor.category})',
  );

  Future<bool> deleteVendorItem(String id) => _commit(
    _apiService.deleteLiveVendor(id),
    action: 'Vendor Removed',
    module: 'Procurement',
    details: 'Removed vendor $id',
  );

  /// Workers to choose from when raising a wage payable or viewing the Trade Roster; null on failure.
  Future<List<WorkerOption>?> fetchWorkers() async {
    if (_workersSeeded) return List.of(_workers);
    final list = await _apiService.fetchWorkers();
    if (list != null) {
      _workers = list;
      notifyListeners();
    }
    return list;
  }

  Future<bool> addWagePayable(WagePayable wp) => _commit(
    _apiService.createLiveWagePayable(wp),
    action: 'Wage Payable Generated',
    module: 'Workforce',
    details: '${wp.payableNumber} of ${formatInr(wp.amount)}',
  );

  Future<bool> addClaim(ClaimItem claim) => _commit(
    _apiService.createLiveClaim(claim),
    action: 'Claim Submitted',
    module: 'Claims',
    details: '${claim.claimNumber} (${formatInr(claim.amount)})',
  );

  // ==========================================
  // ASSISTANT — queries live /api/v1/ai/query with loaded-record fallback
  // ==========================================
  Future<void> sendAiMessage(String prompt) async {
    final clean = prompt.trim();
    if (clean.isEmpty || _isAiLoading) return;
    _isAiLoading = true;
    _lastAiErrorPrompt = null;
    _aiMessages.add(
      AiChatMessage(
        id: 'usr_${DateTime.now().microsecondsSinceEpoch}',
        isUser: true,
        text: clean,
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();

    try {
      // Five Lite role shells never expose AI (plan lite_500 / 0 credits).
      // Non-Lite roles still call the backend; 403 AI_DISABLED_ON_PLAN is mapped.
      final litePersona = LitePersonaResolver.resolve(this);
      if (litePersona != null && !litePersona.showAi) {
        _aiMessages.add(
          AiChatMessage(
            id: 'ai_${DateTime.now().microsecondsSinceEpoch}',
            isUser: false,
            text:
                'AI features are disabled on the IRIS Lite plan (${LitePlan.planId}: ${LitePlan.monthlyLabel}/mo, ${LitePlan.annualLabel}/yr, ${LitePlan.aiCredits} AI credits).',
            timestamp: DateTime.now(),
            source: 'AI_DISABLED_ON_PLAN',
          ),
        );
        return;
      }
      final projectId =
          selectedProject?.id ??
          (_projects.isNotEmpty ? _projects.first.id : null);
      final siteId = projectId != null
          ? _sites.where((s) => s.projectId == projectId).firstOrNull?.id
          : (_sites.isNotEmpty ? _sites.first.id : null);
      final res = await _apiService.queryIrisAi(
        message: clean,
        projectId: projectId,
        siteId: siteId,
      );

      if (res.error == null && res.answer.isNotEmpty) {
        _aiMessages.add(
          AiChatMessage(
            id: 'ai_${DateTime.now().microsecondsSinceEpoch}',
            isUser: false,
            text: res.answer,
            timestamp: DateTime.now(),
            source: res.source,
          ),
        );
      } else if (res.error != null) {
        _lastAiErrorPrompt = clean;
        // Never present auth/provider failures as a successful local answer.
        _aiMessages.add(
          AiChatMessage(
            id: 'ai_${DateTime.now().microsecondsSinceEpoch}',
            isUser: false,
            text: res.error!,
            timestamp: DateTime.now(),
            source: 'IRIS AI (Error)',
          ),
        );
      } else {
        _aiMessages.add(
          AiChatMessage(
            id: 'ai_${DateTime.now().microsecondsSinceEpoch}',
            isUser: false,
            text: _summaryFor(clean.toLowerCase()),
            timestamp: DateTime.now(),
            source: 'Computed from your organization records',
          ),
        );
      }
    } finally {
      _isAiLoading = false;
      notifyListeners();
    }
  }

  String _summaryFor(String question) {
    if (!has(DataSource.projects)) {
      return 'Organization data has not loaded, so I cannot answer that yet.';
    }
    bool about(List<String> words) => words.any(question.contains);

    if (about(['material', 'stock', 'cement', 'procurement', 'order'])) {
      return 'Purchase orders: ${display(DataSource.purchaseOrders, _procurements.length)}.\n'
          'Materials in catalogue: ${display(DataSource.materials, _materials.length)}.\n'
          'Stock levels are not recorded in the database, so I cannot say which materials are low.';
    }
    if (about(['labour', 'labor', 'workforce', 'attendance', 'team'])) {
      final a = attendanceSummary;
      final attendanceLine = a.latestDate == null
          ? 'No attendance has been recorded.'
          : 'Present on ${formatDate(a.latestDate)}: ${a.presentOnLatestDate} of ${a.recordsOnLatestDate} recorded.';
      return 'Team members: ${display(DataSource.members, _employees.length)}.\n$attendanceLine';
    }
    if (about(['issue', 'risk', 'safety', 'delay', 'behind', 'schedule'])) {
      return 'Open issues: ${display(DataSource.issues, openIssues.length)}.\n'
          'Active sites without a daily report in 2+ days: '
          '${display(DataSource.dailyReports, metrics.missingReportCount(_sites, DateTime.now()))}.\n'
          'Schedule baselines are not available here, so I cannot judge whether work is behind plan.';
    }
    return 'projects: ${_projects.length} ($activeProjectsCount active).\n'
        'Sites: ${display(DataSource.sites, _sites.length)}.\n'
        'Activities in progress: ${display(DataSource.activities, inProgressActivitiesCount)}.\n'
        'Open issues: ${display(DataSource.issues, openIssues.length)}.';
  }

  // ==========================================
  // SESSION-ONLY HELPERS (not written to the database)
  // ==========================================
  void addTask(TaskItem task) {
    _tasks.insert(0, task);
    notifyListeners();
  }

  void toggleTaskComplete(String taskId) {
    final idx = _tasks.indexWhere((t) => t.id == taskId);
    if (idx >= 0) {
      final t = _tasks[idx];
      final done = !t.isCompleted;
      _tasks[idx] = TaskItem(
        id: t.id,
        title: t.title,
        projectName: t.projectName,
        dueDate: t.dueDate,
        status: done ? 'Completed' : 'In Progress',
        priority: t.priority,
        assignedTo: t.assignedTo,
        isCompleted: done,
      );
      notifyListeners();
    }
  }

  void updateWagePayableStatus(String id, String newStatus) {
    final idx = _wagePayables.indexWhere((w) => w.id == id);
    if (idx < 0) return;
    final old = _wagePayables[idx];
    _wagePayables[idx] = WagePayable(
      id: old.id,
      payableNumber: old.payableNumber,
      workerOrTradeGroup: old.workerOrTradeGroup,
      siteName: old.siteName,
      projectName: old.projectName,
      amount: old.amount,
      totalDays: old.totalDays,
      payPeriod: old.payPeriod,
      status: newStatus,
      createdAt: old.createdAt,
    );
    notifyListeners();
  }

  void approveApproval(String id) => _decideApproval(id, 'Approved');

  void rejectApproval(String id) => _decideApproval(id, 'Rejected');

  void _decideApproval(String id, String status) {
    final idx = _approvals.indexWhere((a) => a.id == id);
    if (idx < 0) return;
    _approvals[idx].status = status;
    notifyListeners();
  }

  void updateEmployeeRole(String employeeId, String newRole) {
    final idx = _employees.indexWhere((e) => e.id == employeeId);
    if (idx >= 0) {
      _employees[idx] = _employees[idx].copyWith(role: newRole);
      notifyListeners();
    }
  }

  void toggleEmployeeAttendance(String empId) {
    final idx = _employees.indexWhere((e) => e.id == empId);
    if (idx >= 0) {
      _employees[idx].isPresentToday = !_employees[idx].isPresentToday;
      notifyListeners();
    }
  }

  // Module 10: Team
  Future<bool> toggleTeamMemberActive(String empId) async {
    final idx = _employees.indexWhere((e) => e.id == empId);
    if (idx < 0) return false;
    final old = _employees[idx];
    final newStatus = old.status.toLowerCase() == 'active'
        ? 'deactivated'
        : 'active';
    return _commit(
      _apiService.updateLiveMemberStatus(empId, newStatus),
      action: 'Team Access Updated',
      module: 'Team',
      details: '${old.name} account $newStatus',
    );
  }

  Future<Map<String, dynamic>> addInvitation(
    String email,
    String role, {
    String? projectId,
    String? projectName,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final res = await _apiService.createLiveInvitation(
      email: normalizedEmail,
      targetRole: role,
      projectId: projectId,
    );
    if (res['success'] == true) {
      await logAuditAction(
        action: 'Invitation created',
        module: 'Invitation',
        details: 'Recorded invite for $normalizedEmail with role $role',
      );
      final fresh = await _apiService.fetchLiveInvitations(force: true);
      if (fresh != null) {
        _invitations = fresh;
        _failed.remove(DataSource.invitations);
        notifyListeners();
      }
    } else {
      final msg = (res['message'] ?? '').toString().toLowerCase();
      if (msg.contains('already') ||
          msg.contains('conflict') ||
          msg.contains('exist')) {
        final fresh = await _apiService.fetchLiveInvitations(force: true);
        if (fresh != null) {
          _invitations = fresh;
          notifyListeners();
        }
      }
    }
    return res;
  }

  Future<Map<String, dynamic>> resendInvitation(String id) async {
    if (!_invitations.any((i) => i.id == id)) {
      return {'success': false, 'message': 'Invitation not found.'};
    }
    final res = await _apiService.resendLiveInvitation(id);
    if (res['success'] == true) {
      final fresh = await _apiService.fetchLiveInvitations(force: true);
      if (fresh != null) {
        _invitations = fresh;
        notifyListeners();
      }
    }
    return res;
  }

  Future<bool> revokeInvitation(String id) async {
    final matches = _invitations.where((i) => i.id == id);
    if (matches.isEmpty) return false;
    final old = matches.first;
    final ok = await _apiService.revokeLiveInvitation(id);
    if (ok) {
      await logAuditAction(
        action: 'Invitation cancelled',
        module: 'Invitation',
        details: 'Revoked invitation for ${old.email}',
      );
      final fresh = await _apiService.fetchLiveInvitations(force: true);
      if (fresh != null) {
        _invitations = fresh;
        notifyListeners();
      }
    }
    return ok;
  }
}
