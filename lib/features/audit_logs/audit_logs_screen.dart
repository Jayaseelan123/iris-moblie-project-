import 'dart:convert';
import 'package:flutter/material.dart';
import '../../core/localization/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/models.dart';
import '../../core/overview/overview_metrics.dart' as metrics;
import '../../core/providers/app_state.dart';
import '../../shared/components/overview_widgets.dart';
import '../../shared/components/main_app_drawer.dart';
/// Module 11 — Audit Logs Module
/// Immutable Organization Security & Compliance Audit Ledger
class AuditLogsScreen extends StatefulWidget {
  const AuditLogsScreen({super.key});

  @override
  State<AuditLogsScreen> createState() => _AuditLogsScreenState();
}

class _AuditLogsScreenState extends State<AuditLogsScreen> {
  String _searchQuery = '';
  String _selectedRecordType = 'All records';
  String _selectedDateFilter = 'All Time';
  bool _sortNewestFirst = true;
  int _currentPage = 1;
  final int _itemsPerPage = 8;

  final List<String> _dateFilterOptions = [
    'All Time',
    'Today',
    'Last 7 Days',
    'Last 30 Days',
  ];

  final List<String> _baseRecordTypes = [
    'All records',
    'Zone',
    'Invoice',
    'Database',
    'Invitation',
    'Daily report',
    'Attendance',
    'Zone member',
    'Material',
    'Budget snapshot',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<AppState>(context, listen: false).fetchLiveData(silent: true);
      }
    });
  }

  void _resetAllFilters() {
    setState(() {
      _searchQuery = '';
      _selectedRecordType = 'All records';
      _selectedDateFilter = 'All Time';
      _sortNewestFirst = true;
      _currentPage = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);

    final auditLogs = state.auditLogs;

    // Dynamically build available record types from live logs
    final dynamicTypes = <String>{'All records'};
    for (final l in auditLogs) {
      if (l.recordType.trim().isNotEmpty) {
        final t = l.recordType.trim();
        final formatted = t.length > 1 ? t[0].toUpperCase() + t.substring(1) : t.toUpperCase();
        dynamicTypes.add(formatted);
      }
    }
    for (final b in _baseRecordTypes) {
      dynamicTypes.add(b);
    }
    final availableRecordTypes = dynamicTypes.toList();

    // Filter calculations
    var filtered = auditLogs.where((log) {
      // 1. Record Type
      if (_selectedRecordType != 'All records' &&
          log.recordType.toLowerCase() != _selectedRecordType.toLowerCase()) {
        return false;
      }

      // 2. Date Range (calendar days, viewer's time zone)
      if (!metrics.matchesDateFilter(log.createdAt, _selectedDateFilter, DateTime.now())) {
        return false;
      }

      // 3. Search Query
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase().trim();
        final matches = log.action.toLowerCase().contains(q) ||
            log.userName.toLowerCase().contains(q) ||
            log.userEmail.toLowerCase().contains(q) ||
            log.recordId.toLowerCase().contains(q) ||
            log.recordType.toLowerCase().contains(q) ||
            log.ipAddress.toLowerCase().contains(q) ||
            log.details.toLowerCase().contains(q);
        if (!matches) return false;
      }

      return true;
    }).toList();

    // Apply Sorting
    if (!_sortNewestFirst) {
      filtered = filtered.reversed.toList();
    }

    // Metric KPI Computations
    final totalEvents = state.auditLogTotal;
    final windowed = totalEvents > auditLogs.length;
    final securityEvents = auditLogs.where((l) {
      final rt = l.recordType.toLowerCase();
      final act = l.action.toLowerCase();
      return rt.contains('invit') ||
          rt.contains('member') ||
          act.contains('login') ||
          act.contains('auth') ||
          act.contains('role');
    }).length;
    final operationalEvents = auditLogs.where((l) {
      final rt = l.recordType.toLowerCase();
      return rt.contains('daily') ||
          rt.contains('attendance') ||
          rt.contains('site') ||
          rt.contains('Zone');
    }).length;
    final financeMaterialEvents = auditLogs.where((l) {
      final rt = l.recordType.toLowerCase();
      return rt.contains('material') ||
          rt.contains('budget') ||
          rt.contains('invoice') ||
          rt.contains('wage');
    }).length;

    // Pagination calculations
    final totalPages = (filtered.length / _itemsPerPage).ceil().clamp(1, 999);
    if (_currentPage > totalPages) {
      _currentPage = totalPages;
    }
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = (startIndex + _itemsPerPage).clamp(0, filtered.length);
    final pagedLogs = filtered.isEmpty ? <AuditLogItem>[] : filtered.sublist(startIndex, endIndex);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: const MainAppDrawer(activeModuleIndex: 11),
      appBar: AppBar(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppColors.primary),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Text(
          IrisHeaderStrings.t(state.languageCode, 'audit_logs'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            tooltip: 'Refresh Ledger',
            onPressed: () => state.fetchLiveData(force: true),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => state.fetchLiveData(force: true),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 900;
            final isTablet = constraints.maxWidth >= 600 && constraints.maxWidth < 900;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 24 : 16,
                vertical: 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const OverviewStatusBanner(sources: {DataSource.auditLogs}),
                  // 1. Enterprise Header Banner
                  _buildHeaderBanner(context, auditLogs: auditLogs, filteredLogs: filtered),

                  const SizedBox(height: 16),

                  // 2. Responsive 4-KPI Metric Cards
                  _buildKpiMetricsRow(
                    isDesktop: isDesktop,
                    isTablet: isTablet,
                    totalEvents: state.display(DataSource.auditLogs, totalEvents),
                    scopeNote: windowed ? 'Newest ${auditLogs.length} entries' : 'All loaded entries',
                    securityEvents: securityEvents,
                    operationalEvents: operationalEvents,
                    financeMaterialEvents: financeMaterialEvents,
                  ),

                  const SizedBox(height: 16),

                  // 3. Search and Horizontal Category Filters
                  _buildSearchAndFilters(
                    context,
                    recordTypes: availableRecordTypes,
                    filteredCount: filtered.length,
                    totalCount: auditLogs.length,
                  ),

                  const SizedBox(height: 16),

                  // 4. Ledger Content (Table on Desktop, Cards on Mobile/Tablet)
                  if (pagedLogs.isEmpty)
                    _buildEmptyState()
                  else if (isDesktop)
                    _buildDesktopDataTable(context, pagedLogs)
                  else
                    Column(
                      children: pagedLogs.map((log) => _buildMobileAuditCard(context, log)).toList(),
                    ),

                  const SizedBox(height: 16),

                  // 5. Enterprise Pagination Bar
                  if (filtered.isNotEmpty)
                    _buildPaginationBar(
                      totalCount: filtered.length,
                      startIndex: startIndex + 1,
                      endIndex: endIndex,
                      totalPages: totalPages,
                    ),

                  const SizedBox(height: 32),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HEADER BANNER
  // ---------------------------------------------------------------------------
  Widget _buildHeaderBanner(
    BuildContext context, {
    required List<AuditLogItem> auditLogs,
    required List<AuditLogItem> filteredLogs,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF075B43).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.shield_outlined, size: 14, color: Color(0xFF075B43)),
                    SizedBox(width: 5),
                    Text(
                      'GOVERNANCE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF075B43),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_outline, size: 12, color: Color(0xFF64748B)),
                    SizedBox(width: 4),
                    Text(
                      'Immutable Record',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Security & Operational Audit Ledger',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'History of platform events, permission changes, financial transactions and site activity for your organization.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // KPI METRICS
  // ---------------------------------------------------------------------------
  Widget _buildKpiMetricsRow({
    required bool isDesktop,
    required bool isTablet,
    required String totalEvents,
    required String scopeNote,
    required int securityEvents,
    required int operationalEvents,
    required int financeMaterialEvents,
  }) {
    final cards = [
      _buildKpiCard(
        title: 'Total Logged Events',
        value: totalEvents,
        subtitle: 'Durable ledger records',
        icon: Icons.history_edu_rounded,
        color: const Color(0xFF075B43),
        bgTint: const Color(0xFFE6F0ED),
      ),
      _buildKpiCard(
        title: 'Security & Access',
        value: '$securityEvents',
        subtitle: scopeNote,
        icon: Icons.admin_panel_settings_outlined,
        color: const Color(0xFF0284C7),
        bgTint: const Color(0xFFE0F2FE),
      ),
      _buildKpiCard(
        title: 'Field Operations',
        value: '$operationalEvents',
        subtitle: scopeNote,
        icon: Icons.construction_rounded,
        color: const Color(0xFFD97706),
        bgTint: const Color(0xFFFEF3C7),
      ),
      _buildKpiCard(
        title: 'Material & Budgets',
        value: '$financeMaterialEvents',
        subtitle: scopeNote,
        icon: Icons.account_balance_wallet_outlined,
        color: const Color(0xFF7C3AED),
        bgTint: const Color(0xFFF3E8FF),
      ),
    ];

    if (isDesktop) {
      return Row(
        children: cards.map((c) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: c))).toList(),
      );
    } else if (isTablet) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 8),
              Expanded(child: cards[1]),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: cards[2]),
              const SizedBox(width: 8),
              Expanded(child: cards[3]),
            ],
          ),
        ],
      );
    } else {
      // Mobile: 2x2 compact grid
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 8),
              Expanded(child: cards[1]),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: cards[2]),
              const SizedBox(width: 8),
              Expanded(child: cards[3]),
            ],
          ),
        ],
      );
    }
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color bgTint,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: bgTint,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: color),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SEARCH & CATEGORY FILTERS
  // ---------------------------------------------------------------------------
  Widget _buildSearchAndFilters(
    BuildContext context, {
    required List<String> recordTypes,
    required int filteredCount,
    required int totalCount,
  }) {
    final hasActiveFilter = _searchQuery.isNotEmpty ||
        _selectedRecordType != 'All records' ||
        _selectedDateFilter != 'All Time' ||
        !_sortNewestFirst;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Search Input
          TextField(
            onChanged: (val) {
              setState(() {
                _searchQuery = val;
                _currentPage = 1;
              });
            },
            decoration: InputDecoration(
              hintText: 'Search by event, actor name, email, IP or record ID...',
              hintStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
              prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.textSecondary),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 16),
                      onPressed: () => setState(() => _searchQuery = ''),
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 2. Control Bar: Date Range + Sort Toggle + Counter / Reset
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              // Date Filter Dropdown
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.calendar_today_rounded, size: 13, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedDateFilter,
                        isDense: true,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        icon: const Icon(Icons.arrow_drop_down_rounded, size: 18),
                        items: _dateFilterOptions.map((opt) {
                          return DropdownMenuItem(value: opt, child: Text(opt));
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _selectedDateFilter = val;
                              _currentPage = 1;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // Sort Toggle
              InkWell(
                onTap: () => setState(() => _sortNewestFirst = !_sortNewestFirst),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.swap_vert_rounded, size: 16, color: _sortNewestFirst ? const Color(0xFF075B43) : const Color(0xFFD97706)),
                      const SizedBox(width: 4),
                      Text(
                        _sortNewestFirst ? 'Newest First' : 'Oldest First',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                ),
              ),

              // Results Counter & Reset
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Showing $filteredCount of $totalCount',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                  ),
                  if (hasActiveFilter) ...[
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: _resetAllFilters,
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFFCA5A5)),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.filter_alt_off_rounded, size: 12, color: Color(0xFFDC2626)),
                            SizedBox(width: 4),
                            Text('Reset', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFDC2626))),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 3. Dynamic Horizontal Category Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: recordTypes.map((type) {
                final isSelected = _selectedRecordType.toLowerCase() == type.toLowerCase();
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(type),
                    selected: isSelected,
                    selectedColor: const Color(0xFF075B43),
                    backgroundColor: const Color(0xFFF1F5F9),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(
                        color: isSelected ? const Color(0xFF075B43) : AppColors.border,
                      ),
                    ),
                    onSelected: (selected) {
                      if (selected) {
                        setState(() {
                          _selectedRecordType = type;
                          _currentPage = 1;
                        });
                      }
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // MOBILE AUDIT ENTRY CARD (Guaranteed No Overflows!)
  // ---------------------------------------------------------------------------
  Widget _buildMobileAuditCard(BuildContext context, AuditLogItem log) {
    final badgeStyle = _getBadgeStyle(log.recordType);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Action Title + Details Pill
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  log.action,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => _showAuditDetailsModal(context, log),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF075B43).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFF075B43).withValues(alpha: 0.2)),
                  ),
                  child: const Text(
                    'Details',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF075B43),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Row 2: Actor (By)
          Row(
            children: [
              CircleAvatar(
                radius: 10,
                backgroundColor: const Color(0xFF075B43).withValues(alpha: 0.1),
                child: Text(
                  log.userName.isNotEmpty ? log.userName[0].toUpperCase() : 'U',
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF075B43)),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  log.userName.isNotEmpty ? log.userName : 'System',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Text(' • ', style: TextStyle(color: AppColors.textMuted)),
              Expanded(
                child: Text(
                  log.userEmail,
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Row 3: Record Type Tag + Monospace Record ID (PROTECTED WITH EXPANDED + ELLIPSIS!)
          Row(
            children: [
              Container(
                constraints: const BoxConstraints(maxWidth: 95),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: badgeStyle.bg,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  log.recordType,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: badgeStyle.fg,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              // Overflow-safe monospace ID
              Expanded(
                child: Text(
                  log.recordId,
                  style: const TextStyle(
                    fontSize: 11,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.copy_rounded, size: 14, color: AppColors.textMuted),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                tooltip: 'Copy ID',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: log.recordId));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Record ID copied to clipboard'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
            ],
          ),

          const SizedBox(height: 6),
          const Divider(height: 12, color: AppColors.border),

          // Row 4: Timestamp (When) & Host IP
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.access_time_rounded, size: 12, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Text(
                    log.timestamp,
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ],
              ),
              if (log.ipAddress.isNotEmpty)
                Text(
                  'IP: ${log.ipAddress}',
                  style: const TextStyle(fontSize: 10, fontFamily: 'monospace', color: AppColors.textMuted),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // DESKTOP DATA TABLE
  // ---------------------------------------------------------------------------
  Widget _buildDesktopDataTable(BuildContext context, List<AuditLogItem> logs) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(const Color(0xFFF8FAFC)),
            headingTextStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Color(0xFF475569),
              letterSpacing: 0.5,
            ),
            dataRowMaxHeight: 56,
            columns: const [
              DataColumn(label: Text('TIMESTAMP (WHEN)')),
              DataColumn(label: Text('EVENT ACTION')),
              DataColumn(label: Text('RESPONSIBLE ACTOR (BY)')),
              DataColumn(label: Text('RECORD TYPE')),
              DataColumn(label: Text('RECORD IDENTIFIER')),
              DataColumn(label: Text('ACTIONS')),
            ],
            rows: logs.map((log) {
              final badgeStyle = _getBadgeStyle(log.recordType);

              return DataRow(
                cells: [
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.access_time_rounded, size: 13, color: AppColors.textMuted),
                        const SizedBox(width: 5),
                        Text(log.timestamp, style: const TextStyle(fontSize: 12, color: AppColors.textPrimary)),
                      ],
                    ),
                  ),
                  DataCell(
                    Text(
                      log.action,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                  ),
                  DataCell(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          log.userName,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                        ),
                        Text(
                          log.userEmail,
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: badgeStyle.bg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        log.recordType,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: badgeStyle.fg),
                      ),
                    ),
                  ),
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 180),
                          child: Text(
                            log.recordId,
                            style: const TextStyle(
                              fontSize: 11,
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF475569),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy_rounded, size: 14, color: AppColors.textMuted),
                          tooltip: 'Copy ID',
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: log.recordId));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Copied to clipboard'), duration: Duration(seconds: 1)),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  DataCell(
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF075B43),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                      onPressed: () => _showAuditDetailsModal(context, log),
                      child: const Text('Inspect', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // PAGINATION BAR
  // ---------------------------------------------------------------------------
  Widget _buildPaginationBar({
    required int totalCount,
    required int startIndex,
    required int endIndex,
    required int totalPages,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 10,
        children: [
          Text(
            'Showing $startIndex-$endIndex of $totalCount',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_left_rounded, size: 20),
                onPressed: _currentPage > 1 ? () => setState(() => _currentPage--) : null,
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$_currentPage / $totalPages',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_right_rounded, size: 20),
                onPressed: _currentPage < totalPages ? () => setState(() => _currentPage++) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // EMPTY STATE
  // ---------------------------------------------------------------------------
  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.search_off_rounded, size: 36, color: Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 12),
          const Text(
            'No matching audit events',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          const Text(
            'Try clearing your search query or selecting a different category filter.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              side: const BorderSide(color: Color(0xFFCBD5E1)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 16, color: Color(0xFF075B43)),
            label: const Text('Reset All Filters', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF075B43))),
            onPressed: _resetAllFilters,
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // DETAILS BOTTOM SHEET / MODAL
  // ---------------------------------------------------------------------------
  void _showAuditDetailsModal(BuildContext context, AuditLogItem log) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.all(22),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF075B43).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.verified_user_outlined, size: 13, color: Color(0xFF075B43)),
                          SizedBox(width: 4),
                          Text(
                            'IMMUTABLE COMPLIANCE RECORD',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF075B43)),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  log.action,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 16),

                _buildDetailField('Timestamp (When)', log.timestamp),
                _buildDetailField('Responsible Actor (By)', log.userEmail.isEmpty ? log.userName : '${log.userName} (${log.userEmail})'),
                _buildDetailField('Canonical Role', log.role.isEmpty ? 'Not recorded' : log.role),
                _buildDetailField('Record Type', log.recordType),
                _buildDetailField('Record Identifier', log.recordId, isMonospace: true),
                _buildDetailField('Origin Source / Host IP', log.ipAddress.isEmpty ? 'Not recorded' : log.ipAddress, isMonospace: true),
                _buildDetailField('Ledger Notes / Details', log.details),

                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.lock_rounded, size: 16, color: Color(0xFF075B43)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Read from the audit_logs table of the shared database.',
                          style: TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        icon: const Icon(Icons.code_rounded, size: 16, color: Color(0xFF075B43)),
                        label: const Text('Copy JSON', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF075B43))),
                        onPressed: () {
                          final jsonStr = const JsonEncoder.withIndent('  ').convert({
                            'id': log.id,
                            'action': log.action,
                            'actor': log.userName,
                            'email': log.userEmail,
                            'role': log.role,
                            'module': log.module,
                            'recordType': log.recordType,
                            'recordId': log.recordId,
                            'timestamp': log.timestamp,
                            'ipAddress': log.ipAddress,
                            'details': log.details,
                          });
                          Clipboard.setData(ClipboardData(text: jsonStr));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Raw audit record JSON copied to clipboard'), duration: Duration(seconds: 2)),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF075B43),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        icon: const Icon(Icons.copy_rounded, size: 16, color: Colors.white),
                        label: const Text('Copy ID', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.white)),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: log.recordId));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Record ID copied to clipboard'), duration: Duration(seconds: 2)),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailField(String label, String value, {bool isMonospace = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.bold)),
          const SizedBox(height: 3),
          SelectableText(
            value.isEmpty ? '—' : value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              fontFamily: isMonospace ? 'monospace' : null,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  _BadgeStyle _getBadgeStyle(String recordType) {
    switch (recordType.toLowerCase()) {
      case 'Project':
        return _BadgeStyle(const Color(0xFFE0F2FE), const Color(0xFF0369A1));
      case 'invoice':
        return _BadgeStyle(const Color(0xFFECFDF5), const Color(0xFF047857));
      case 'database':
        return _BadgeStyle(const Color(0xFFF1F5F9), const Color(0xFF334155));
      case 'invitation':
        return _BadgeStyle(const Color(0xFFE0F2FE), const Color(0xFF0284C7));
      case 'daily report':
        return _BadgeStyle(const Color(0xFFDCFCE7), const Color(0xFF15803D));
      case 'attendance':
        return _BadgeStyle(const Color(0xFFFEF3C7), const Color(0xFFB45309));
      case 'material':
        return _BadgeStyle(const Color(0xFFF3E8FF), const Color(0xFF7E22CE));
      case 'budget snapshot':
        return _BadgeStyle(const Color(0xFFEDE9FE), const Color(0xFF6D28D9));
      case 'Project member':
        return _BadgeStyle(const Color(0xFFCCFBF1), const Color(0xFF0F766E));
      default:
        return _BadgeStyle(const Color(0xFFF1F5F9), const Color(0xFF475569));
    }
  }
}

class _BadgeStyle {
  final Color bg;
  final Color fg;
  _BadgeStyle(this.bg, this.fg);
}
