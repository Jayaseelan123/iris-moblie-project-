import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_state.dart';
import '../../shared/components/drawing_viewer_sheet.dart';
import '../../shared/components/overview_widgets.dart';

class MaterialsScreen extends StatefulWidget {
  const MaterialsScreen({super.key});

  @override
  State<MaterialsScreen> createState() => _MaterialsScreenState();
}

class _MaterialsScreenState extends State<MaterialsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AppState>().fetchLiveData(silent: true, force: true);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Materials & Inventory', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primaryAccent,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: 'Inventory'),
            Tab(text: 'Requests'),
            Tab(text: 'Usage Log'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildInventoryTab(context, state),
          _buildRequestsTab(),
          _buildUsageTab(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => _showAddMaterialDialog(context, state),
      ),
    );
  }

  Widget _buildInventoryTab(BuildContext context, AppState state) {
    final materials = state.materials.where((m) {
      return m.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          m.category.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: TextField(
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              hintText: 'Search cement, steel, aggregates...',
              prefixIcon: const Icon(Icons.search, size: 20),
              filled: true,
              fillColor: AppColors.surfaceElevated,
              contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => state.fetchLiveData(force: true),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: materials.length,
              itemBuilder: (ctx, index) {
              final item = materials[index];
              Color statusColor = AppColors.success;
              Color statusBg = AppColors.successBg;
              if (item.status == 'Low Stock') {
                statusColor = AppColors.warning;
                statusBg = AppColors.warningBg;
              } else if (item.status == 'Out of Stock') {
                statusColor = AppColors.danger;
                statusBg = AppColors.dangerBg;
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.inventory_2_outlined, color: statusColor, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 2),
                          Text('${item.category} • Updated ${item.lastUpdated}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(item.quantity.isEmpty ? item.unit : '${item.quantity} ${item.unit}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 4),
                        if (item.status.isNotEmpty) Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(6)),
                          child: Text(item.status, style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                        if (state.documents.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          InkWell(
                            onTap: () {
                              final docs = state.documents;
                              if (docs.length == 1) {
                                showDrawingViewerSheet(context, document: docs.first);
                              } else {
                                showModalBottomSheet<void>(
                                  context: context,
                                  backgroundColor: Colors.white,
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
                                  ),
                                  builder: (ctx) => SafeArea(
                                    child: ListView(
                                      shrinkWrap: true,
                                      padding: const EdgeInsets.all(16),
                                      children: [
                                        Text(
                                          'Linked Drawings (${item.name})',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                        ),
                                        const SizedBox(height: 8),
                                        for (final d in docs)
                                          ListTile(
                                            leading: const Icon(Icons.description_outlined, color: Color(0xFF0E382F)),
                                            title: Text(d.title),
                                            subtitle: Text([
                                              if (d.documentNumber.isNotEmpty) d.documentNumber,
                                              if (d.revision.isNotEmpty) d.revision,
                                            ].join(' • ')),
                                            onTap: () {
                                              Navigator.pop(ctx);
                                              showDrawingViewerSheet(context, document: d);
                                            },
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              }
                            },
                            child: const Text(
                              'View Drawing',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1D5CE5),
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
      ],
    );
  }

  Widget _buildRequestsTab() {
    return const Center(
      child: Text('No material requests found.', style: TextStyle(color: AppColors.textSecondary)),
    );
  }

  Widget _buildUsageTab() {
    return const Center(
      child: Text('No material usage records found.', style: TextStyle(color: AppColors.textSecondary)),
    );
  }

  void _showAddMaterialDialog(BuildContext context, AppState state) {
    final nameCtrl = TextEditingController();
    final unitCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Add Inventory Material', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(labelText: 'Material Name', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: unitCtrl,
                decoration: InputDecoration(labelText: 'Unit', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    if (nameCtrl.text.isNotEmpty) {
                      final write = state.addMaterial(
                        MaterialItem(
                          id: 'mat_${DateTime.now().millisecondsSinceEpoch}',
                          name: nameCtrl.text,
                          quantity: '',
                          unit: unitCtrl.text,
                          status: '',
                          category: '',
                          lastUpdated: '',
                        ),
                      );
                      Navigator.pop(ctx);
                      reportSave(context, write, 'Material saved');
                    }
                  },
                  child: const Text('Add Material', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

