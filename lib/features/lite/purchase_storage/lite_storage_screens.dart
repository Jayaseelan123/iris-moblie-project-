import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/providers/app_state.dart';
import '../../../core/services/api_service.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../design_system/iris_lite_ui.dart';
import '../lite_modules.dart';
import '../lite_navigator.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import 'lite_purchase_storage_service.dart';

String _fmtDateTime(DateTime? dt) =>
    dt == null ? '—' : DateFormat('dd MMM yyyy').format(dt);

class LiteStorageScreen extends StatefulWidget {
  const LiteStorageScreen({
    super.key,
    required this.persona,
    @visibleForTesting this.service,
  });

  final LitePersona persona;
  final LitePurchaseStorageService? service;

  @override
  State<LiteStorageScreen> createState() => _LiteStorageScreenState();
}

class _LiteStorageScreenState extends State<LiteStorageScreen> {
  late final LitePurchaseStorageService _service =
      widget.service ?? LitePurchaseStorageService();
  final _searchCtrl = TextEditingController();

  bool _loading = true;
  bool _uploading = false;
  String? _error;
  String? _uploadError;
  int _posAwaitingDelivery = 0;

  static const int _lowStockThresholdBags = 25;
  LiteStorageSnapshot? _snapshot;

  int _tab = 0; // 0 = Digital File Storage, 1 = Material Storage / Inventory
  String _categoryFilter = 'all';
  String _projectFilter = 'all';
  String _sortBy = 'date_desc'; // date_desc, size_desc

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final state = context.read<AppState>();
      if (state.projects.isEmpty) {
        await state.fetchLiveData(silent: true, liteOnly: true);
      }
      final snap = await _service.loadStorageSnapshot(
        organizationId: state.user?.organizationId,
        projects: state.projects,
        sites: state.sites,
      );
      var awaitingDelivery = 0;
      try {
        final pos = await ApiService().fetchLivePurchaseOrders();
        if (pos != null) {
          awaitingDelivery = pos
              .where((p) => p.status.trim().toLowerCase() == 'approved')
              .length;
        }
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _snapshot = snap;
        _posAwaitingDelivery = awaitingDelivery;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  Future<void> _uploadFile() async {
    final projects = context.read<AppState>().projects;
    final snap = _snapshot;
    if (projects.isEmpty || snap == null || _uploading) return;

    var selectedProjectId = projects.first.id;
    var selectedCategory = 'Drawings';
    final titleCtrl = TextEditingController();

    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('Upload Digital File'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: selectedProjectId,
                decoration: const InputDecoration(labelText: 'Zone *'),
                items: projects
                    .map(
                      (p) => DropdownMenuItem(
                        value: p.id,
                        child: Text(p.name, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModal(() => selectedProjectId = v);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: selectedCategory,
                decoration: const InputDecoration(labelText: 'Category *'),
                items:
                    const [
                          'Drawings',
                          'Purchase Documents',
                          'Invoices',
                          'Contracts',
                          'Reports',
                          'Other Documents',
                        ]
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                onChanged: (v) {
                  if (v != null) setModal(() => selectedCategory = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Document Title (optional)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Choose File'),
            ),
          ],
        ),
      ),
    );
    final customTitle = titleCtrl.text.trim();
    titleCtrl.dispose();
    if (proceed != true) return;

    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
    );
    if (picked.isEmpty) return;
    final file = picked.first;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      setState(() => _uploadError = 'Selected file is empty.');
      return;
    }
    if (bytes.length > snap.availableBytes) {
      setState(() {
        _uploadError =
            'Insufficient organization storage capacity (${LitePurchaseStorageService.formatBytes(snap.availableBytes)} available).';
      });
      return;
    }
    final validation = ApiService.validateDrawingFileBytes(file.name, bytes);
    if (!validation.valid) {
      setState(() => _uploadError = validation.error);
      return;
    }

    setState(() {
      _uploading = true;
      _uploadError = null;
    });
    try {
      final ok = await _service.uploadStorageDocument(
        projectId: selectedProjectId,
        title: customTitle.isNotEmpty ? customTitle : file.name,
        category: selectedCategory,
        fileName: file.name,
        bytes: bytes,
      );
      if (!mounted) return;
      if (!ok) {
        setState(() {
          _uploading = false;
          _uploadError =
              ApiService().lastMutationError ?? 'File upload failed.';
        });
        return;
      }
      setState(() => _uploading = false);
      await _load();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _uploadError = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final snap = _snapshot;
    final projects = context.watch<AppState>().projects;

    final stocks = snap?.materialStocks ?? const <LiteMaterialStockRecord>[];
    final lowStockItems =
        stocks.where((s) => s.closingBags <= _lowStockThresholdBags).toList();
    final isOrgAdmin = widget.persona == LitePersona.organizationAdmin;

    return LiteScaffold(
      persona: widget.persona,
      title: 'Site Store & Delivery Receipts',
      activeModule: LiteModule.storageManagement,
      onRefresh: _load,
      floatingActionButton: (_tab == 0 && !isOrgAdmin)
          ? FloatingActionButton.extended(
              onPressed: _uploading ? null : _uploadFile,
              icon: const Icon(Icons.upload_file_rounded),
              label: Text(_uploading ? 'Uploading…' : 'Upload File'),
            )
          : null,
      body: _loading
          ? const LiteStateView.loading()
          : _error != null
          ? LiteStateView.error(_error!, onRetry: _load)
          : snap == null
          ? const LiteStateView.empty('Storage data unavailable.')
          : ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                IrisPageHeader(
                  eyebrow: 'IRIS Lite · Read-Only Store Oversight',
                  title: 'Site Store & Delivery Receipts',
                  description:
                      'Monitor site stock balances, reorder alerts, and Goods Receipt Notes (GRNs) captured by Store Managers on mobile.',
                  actions: [
                    IrisSecondaryButton(
                      label: 'Open Procurement ↗',
                      icon: Icons.shopping_bag_outlined,
                      onPressed: () => LiteNavigator.open(
                        context,
                        persona: widget.persona,
                        module: LiteModule.purchaseManagement,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.infoBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.info.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Text(
                    'Mobile-first store capture: Store Managers record live-camera GRN deliveries, daily stock inward/outward counts, and site indents in the IRIS Mobile App. This desktop screen provides read-only oversight.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                IrisStatRow(
                  children: [
                    IrisStatCard(
                      label: 'Low-Stock Alerts',
                      value: '${lowStockItems.length}',
                      icon: Icons.warning_amber_rounded,
                      background: AppColors.dangerBg,
                      foreground: AppColors.danger,
                    ),
                    IrisStatCard(
                      label: 'Delivery Receipts (GRNs)',
                      value: '0',
                      icon: Icons.receipt_long_outlined,
                      background: AppColors.primaryLight,
                      foreground: AppColors.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                IrisStatRow(
                  children: [
                    IrisStatCard(
                      label: 'POs Awaiting Delivery',
                      value: '$_posAwaitingDelivery',
                      icon: Icons.local_shipping_outlined,
                      background: AppColors.kpiActualBg,
                      foreground: AppColors.kpiActual,
                    ),
                    IrisStatCard(
                      label: 'Sites Monitored',
                      value: '${stocks.length}',
                      icon: Icons.domain_rounded,
                      background: AppColors.infoBg,
                      foreground: AppColors.info,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    TextButton(
                      onPressed: () => LiteNavigator.open(
                        context,
                        persona: widget.persona,
                        module: LiteModule.purchaseManagement,
                        initialTab: 'alerts',
                      ),
                      child: const Text('View Low-Stock Alerts ↗'),
                    ),
                    TextButton(
                      onPressed: () => LiteNavigator.open(
                        context,
                        persona: widget.persona,
                        module: LiteModule.purchaseManagement,
                        initialTab: 'pos',
                      ),
                      child: const Text('View Awaiting POs ↗'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                IrisFilterChips(
                  options: const [
                    'A. Digital File Storage',
                    'B. Material Inventory',
                  ],
                  selected: _tab == 0
                      ? 'A. Digital File Storage'
                      : 'B. Material Inventory',
                  onSelected: (label) => setState(() {
                    _tab = label.startsWith('A.') ? 0 : 1;
                  }),
                ),
                const SizedBox(height: 12),
                if (_tab == 0) ...[
                  _DigitalStorageBody(
                    snapshot: snap,
                    projects: projects,
                    persona: widget.persona,
                    searchCtrl: _searchCtrl,
                    categoryFilter: _categoryFilter,
                    projectFilter: _projectFilter,
                    sortBy: _sortBy,
                    uploadError: _uploadError,
                    onFilterChanged:
                        ({String? category, String? project, String? sort}) {
                          setState(() {
                            if (category != null) _categoryFilter = category;
                            if (project != null) _projectFilter = project;
                            if (sort != null) _sortBy = sort;
                          });
                        },
                    onSearchChanged: () => setState(() {}),
                  ),
                ] else ...[
                  _MaterialInventoryBody(stocks: snap.materialStocks),
                ],
              ],
            ),
    );
  }
}

class _DigitalStorageBody extends StatelessWidget {
  const _DigitalStorageBody({
    required this.snapshot,
    required this.projects,
    required this.persona,
    required this.searchCtrl,
    required this.categoryFilter,
    required this.projectFilter,
    required this.sortBy,
    required this.uploadError,
    required this.onFilterChanged,
    required this.onSearchChanged,
  });

  final LiteStorageSnapshot snapshot;
  final List projects;
  final LitePersona persona;
  final TextEditingController searchCtrl;
  final String categoryFilter;
  final String projectFilter;
  final String sortBy;
  final String? uploadError;
  final void Function({String? category, String? project, String? sort})
  onFilterChanged;
  final VoidCallback onSearchChanged;

  @override
  Widget build(BuildContext context) {
    final query = searchCtrl.text.trim().toLowerCase();
    final files = snapshot.files.where((f) {
      if (categoryFilter != 'all' && f.category != categoryFilter) return false;
      if (projectFilter != 'all' && f.projectId != projectFilter) return false;
      if (query.isNotEmpty) {
        return f.title.toLowerCase().contains(query) ||
            f.fileName.toLowerCase().contains(query);
      }
      return true;
    }).toList();

    if (sortBy == 'size_desc') {
      files.sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));
    } else {
      files.sort((a, b) {
        final da = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final db = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return db.compareTo(da);
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IrisModuleCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Digital File Storage (${snapshot.usagePct.toStringAsFixed(1)}% used)',
                style: AppTokens.h2,
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: (snapshot.usagePct / 100).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: AppColors.primaryLight,
                color: AppColors.primary,
              ),
              const SizedBox(height: 10),
              Text(
                'Used: ${LitePurchaseStorageService.formatBytes(snapshot.usedBytes)} · Available: ${LitePurchaseStorageService.formatBytes(snapshot.availableBytes)} · Limit: ${LitePurchaseStorageService.formatBytes(snapshot.capacityBytes)} · Total Files: ${snapshot.files.length}',
                style: AppTokens.caption,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            IrisSecondaryButton(
              label: 'Weekly Storage Report',
              icon: Icons.date_range_outlined,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      LiteStorageWeeklyReportScreen(persona: persona),
                ),
              ),
            ),
            IrisSecondaryButton(
              label: 'Monthly Storage Report',
              icon: Icons.calendar_month_outlined,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      LiteStorageMonthlyReportScreen(persona: persona),
                ),
              ),
            ),
          ],
        ),
        if (uploadError != null) ...[
          const SizedBox(height: 10),
          Text(
            uploadError!,
            style: const TextStyle(
              color: AppColors.danger,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 12),
        IrisSearchBar(
          controller: searchCtrl,
          hintText: 'Search digital files…',
          onChanged: (_) => onSearchChanged(),
          onClear: () {
            searchCtrl.clear();
            onSearchChanged();
          },
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: categoryFilter,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem(
                    value: 'all',
                    child: Text('All Categories'),
                  ),
                  for (final c in snapshot.byCategoryCount.keys)
                    DropdownMenuItem(
                      value: c,
                      child: Text(
                        '$c (${snapshot.byCategoryCount[c]})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) onFilterChanged(category: v);
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: sortBy,
                decoration: const InputDecoration(
                  labelText: 'Sort',
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'date_desc',
                    child: Text('Newest first'),
                  ),
                  DropdownMenuItem(
                    value: 'size_desc',
                    child: Text('Largest first'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) onFilterChanged(sort: v);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (files.isEmpty)
          const LiteStateView.empty('No digital files found for this filter.')
        else
          for (final f in files)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(
                  Icons.insert_drive_file_outlined,
                  color: AppColors.primary,
                ),
                title: Text(
                  f.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${f.category} · ${f.projectName} · ${_fmtDateTime(f.createdAt)}',
                ),
                trailing: Text(
                  LitePurchaseStorageService.formatBytes(f.sizeBytes),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: f.url.trim().isEmpty
                    ? null
                    : () async {
                        final uri = Uri.tryParse(f.url.trim());
                        if (uri != null) {
                          await launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          );
                        }
                      },
              ),
            ),
      ],
    );
  }
}

class _MaterialInventoryBody extends StatelessWidget {
  const _MaterialInventoryBody({required this.stocks});
  final List<LiteMaterialStockRecord> stocks;

  @override
  Widget build(BuildContext context) {
    final lowStockAlerts = stocks
        .where((s) => s.closingBags <= 25)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Site Stock Balances (Read-Only)',
          style: AppTokens.h2,
        ),
        const SizedBox(height: 2),
        const Text(
          'Live stock quantities & reorder thresholds.',
          style: AppTokens.caption,
        ),
        const SizedBox(height: 10),
        if (stocks.isEmpty)
          const LiteStateView.empty(
            'No catalog materials configured for this site yet.',
          )
        else
          for (final s in stocks)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(
                  Icons.inventory_2_outlined,
                  color: AppColors.primary,
                ),
                title: Text(
                  '${s.siteName} (${s.projectName})',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Opening: ${s.openingBags} · Received: ${s.receivedBags} · Issued: ${s.issuedBags} bags · Threshold: 25 bags',
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${s.closingBags} bags',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: s.closingBags <= 25
                            ? AppColors.danger
                            : AppColors.primary,
                      ),
                    ),
                    Text(
                      s.closingBags <= 25 ? 'Low Stock' : 'In Stock',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: s.closingBags <= 25
                            ? AppColors.danger
                            : AppColors.kpiActual,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        const SizedBox(height: 16),
        const Text(
          'Reorder Alerts Across Sites',
          style: AppTokens.h2,
        ),
        const SizedBox(height: 2),
        const Text(
          'Items requiring replenishment from Procurement.',
          style: AppTokens.caption,
        ),
        const SizedBox(height: 10),
        if (lowStockAlerts.isEmpty)
          const LiteStateView.empty('No active low-stock alerts.')
        else
          for (final a in lowStockAlerts)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.danger,
                ),
                title: Text(
                  '${a.siteName} (${a.projectName})',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Available: ${a.closingBags} bags · Reorder threshold: 25 bags · Replenish: ${(50 - a.closingBags).clamp(1, 500)} bags',
                ),
                trailing: const IrisStatusBadge(
                  label: 'Reorder',
                  tone: IrisBadgeTone.danger,
                ),
              ),
            ),
        const SizedBox(height: 16),
        const Text(
          'Goods Receipt Notes (GRNs)',
          style: AppTokens.h2,
        ),
        const SizedBox(height: 2),
        const Text(
          'Verified deliveries logged at site stores.',
          style: AppTokens.caption,
        ),
        const SizedBox(height: 10),
        const LiteStateView.empty('No delivery receipts recorded yet.'),
      ],
    );
  }
}

class LiteStorageWeeklyReportScreen extends StatefulWidget {
  const LiteStorageWeeklyReportScreen({
    super.key,
    required this.persona,
    @visibleForTesting this.service,
  });

  final LitePersona persona;
  final LitePurchaseStorageService? service;

  @override
  State<LiteStorageWeeklyReportScreen> createState() =>
      _LiteStorageWeeklyReportScreenState();
}

class _LiteStorageWeeklyReportScreenState
    extends State<LiteStorageWeeklyReportScreen> {
  late final LitePurchaseStorageService _service =
      widget.service ?? LitePurchaseStorageService();
  DateTime _anchor = DateTime.now();
  bool _loading = true;
  String? _error;
  LiteStorageSnapshot? _snapshot;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final state = context.read<AppState>();
      if (state.projects.isEmpty) {
        await state.fetchLiveData(silent: true, liteOnly: true);
      }
      final snap = await _service.loadStorageSnapshot(
        organizationId: state.user?.organizationId,
        projects: state.projects,
        sites: state.sites,
      );
      if (!mounted) return;
      setState(() {
        _snapshot = snap;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final start = LitePurchaseStorageService.startOfWeek(_anchor);
    final end = LitePurchaseStorageService.endOfWeek(_anchor);
    final snap = _snapshot;
    final report = snap == null
        ? null
        : LitePurchaseStorageService.summarizeStorageForPeriod(
            snap.files,
            start: start,
            end: end,
          );

    return LiteScaffold(
      persona: widget.persona,
      title: 'Storage Weekly Report',
      activeModule: LiteModule.storageWeeklyReports,
      showBackButton: true,
      onRefresh: _load,
      body: _loading
          ? const LiteStateView.loading()
          : _error != null
          ? LiteStateView.error(_error!, onRetry: _load)
          : ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                _PeriodHeader(
                  label: '${_fmtDateTime(start)} – ${_fmtDateTime(end)}',
                  onPrev: () => setState(
                    () => _anchor = _anchor.subtract(const Duration(days: 7)),
                  ),
                  onNext: () => setState(
                    () => _anchor = _anchor.add(const Duration(days: 7)),
                  ),
                ),
                const SizedBox(height: 12),
                _StoragePeriodBody(
                  report: report!,
                  snapshot: snap!,
                  periodLabel: 'Weekly',
                ),
              ],
            ),
    );
  }
}

class LiteStorageMonthlyReportScreen extends StatefulWidget {
  const LiteStorageMonthlyReportScreen({
    super.key,
    required this.persona,
    @visibleForTesting this.service,
  });

  final LitePersona persona;
  final LitePurchaseStorageService? service;

  @override
  State<LiteStorageMonthlyReportScreen> createState() =>
      _LiteStorageMonthlyReportScreenState();
}

class _LiteStorageMonthlyReportScreenState
    extends State<LiteStorageMonthlyReportScreen> {
  late final LitePurchaseStorageService _service =
      widget.service ?? LitePurchaseStorageService();
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);
  bool _loading = true;
  String? _error;
  LiteStorageSnapshot? _snapshot;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final state = context.read<AppState>();
      if (state.projects.isEmpty) {
        await state.fetchLiveData(silent: true, liteOnly: true);
      }
      final snap = await _service.loadStorageSnapshot(
        organizationId: state.user?.organizationId,
        projects: state.projects,
        sites: state.sites,
      );
      if (!mounted) return;
      setState(() {
        _snapshot = snap;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final start = LitePurchaseStorageService.startOfMonth(
      _month.year,
      _month.month,
    );
    final end = LitePurchaseStorageService.endOfMonth(
      _month.year,
      _month.month,
    );
    final snap = _snapshot;
    final report = snap == null
        ? null
        : LitePurchaseStorageService.summarizeStorageForPeriod(
            snap.files,
            start: start,
            end: end,
          );

    return LiteScaffold(
      persona: widget.persona,
      title: 'Storage Monthly Report',
      activeModule: LiteModule.storageMonthlyReports,
      showBackButton: true,
      onRefresh: _load,
      body: _loading
          ? const LiteStateView.loading()
          : _error != null
          ? LiteStateView.error(_error!, onRetry: _load)
          : ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                _PeriodHeader(
                  label: DateFormat('MMMM yyyy').format(_month),
                  onPrev: () => setState(
                    () => _month = DateTime(_month.year, _month.month - 1, 1),
                  ),
                  onNext: () => setState(
                    () => _month = DateTime(_month.year, _month.month + 1, 1),
                  ),
                ),
                const SizedBox(height: 12),
                _StoragePeriodBody(
                  report: report!,
                  snapshot: snap!,
                  periodLabel: 'Monthly',
                ),
              ],
            ),
    );
  }
}

class _StoragePeriodBody extends StatelessWidget {
  const _StoragePeriodBody({
    required this.report,
    required this.snapshot,
    required this.periodLabel,
  });

  final PeriodStorageReport report;
  final LiteStorageSnapshot snapshot;
  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.warningBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
          ),
          child: const Text(
            'Historical Snapshot Notice: Starting/Opening usage, deleted files, storage removed, and historical net balance require backend storage_events / daily snapshot logs, which are not yet exposed by the API. Showing verified file uploads for the selected period and live storage limit.',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _StatBox('Files Uploaded', '${report.filesUploadedCount}'),
            _StatBox(
              '$periodLabel Added',
              LitePurchaseStorageService.formatBytes(report.storageAddedBytes),
            ),
            _StatBox(
              'Starting / Opening',
              report.historicalSnapshotsAvailable
                  ? '—'
                  : 'Unavailable (no snapshots)',
            ),
            _StatBox(
              'Removed / Deleted',
              report.historicalSnapshotsAvailable
                  ? '—'
                  : 'Unavailable (no events)',
            ),
            _StatBox(
              'Live Used / Limit',
              '${LitePurchaseStorageService.formatBytes(snapshot.usedBytes)} / ${LitePurchaseStorageService.formatBytes(snapshot.capacityBytes)} (${snapshot.usagePct.toStringAsFixed(1)}%)',
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (report.filesUploadedCount == 0)
          const LiteStateView.empty(
            'No files were uploaded during this reporting period.',
          )
        else ...[
          _GroupSizeCard(
            'Uploaded by Category',
            report.byCategoryCount,
            report.byCategoryBytes,
          ),
          const SizedBox(height: 12),
          _GroupSizeCard(
            'Uploaded by Zone',
            report.byProjectCount,
            report.byProjectBytes,
          ),
        ],
      ],
    );
  }
}

class _GroupSizeCard extends StatelessWidget {
  const _GroupSizeCard(this.title, this.counts, this.bytes);
  final String title;
  final Map<String, int> counts;
  final Map<String, int> bytes;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTokens.h2),
          const SizedBox(height: 8),
          for (final k in counts.keys)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text('$k (${counts[k]} files)')),
                  Text(
                    LitePurchaseStorageService.formatBytes(bytes[k] ?? 0),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PeriodHeader extends StatelessWidget {
  const _PeriodHeader({
    required this.label,
    required this.onPrev,
    required this.onNext,
  });

  final String label;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onPrev,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          IconButton(
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTokens.caption),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
