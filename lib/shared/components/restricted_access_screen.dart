import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/app_state.dart';

/// Reusable Restricted Access Guard Screen
/// Displays a clear security banner when a Team Member attempts to open
/// an Organisation Admin-restricted module (Finance, Team Management, Audit Logs).
class RestrictedAccessScreen extends StatelessWidget {
  final String moduleName;
  final String? customMessage;

  const RestrictedAccessScreen({
    super.key,
    required this.moduleName,
    this.customMessage,
  });

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final user = state.user;
    final roleName = state.currentRole.displayName;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          '$moduleName (Restricted)',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 1. Lock Shield Badge
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFFCA5A5), width: 2),
                ),
                child: const Icon(
                  Icons.lock_person_rounded,
                  color: Color(0xFFDC2626),
                  size: 42,
                ),
              ),
              const SizedBox(height: 20),

              // 2. Heading
              const Text(
                'Admin Restricted Module',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),

              // 3. Explanation
              Text(
                customMessage ??
                    'Access to $moduleName is strictly restricted to Organisation Administrators. Team members are only permitted to access field and Zone execution modules.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),

              // 4. Current Credentials Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.badge_outlined, color: Color(0xFF1D5CE5), size: 18),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Your Active Session',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    _buildMetaRow('Name', user?.fullName ?? 'Team Member'),
                    _buildMetaRow('Email', user?.email ?? 'Not signed in'),
                    _buildMetaRow('Assigned Role', roleName),
                    _buildMetaRow('Access Mode', 'Team Member (Restricted to 7 Field Modules)'),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 5. Permitted Modules List
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.check_circle_outline_rounded, color: Color(0xFF059669), size: 18),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Permitted Modules for Team Members:',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF065F46),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),
                    Text(
                      '• 1. Dashboard (Field & Team View)\n'
                      '• 2. Operations (Site logs & tasks)\n'
                      '• 3. Zones (Drawings, Takeoff, BOQ)\n'
                      '• 4. Sites (Tracked field sites)\n'
                      '• 5. Workforce (Daily attendance)\n'
                      '• 6. Procurement (Material requests)\n'
                      '• 7. Claims (Expense claims)',
                      style: TextStyle(fontSize: 11, color: Color(0xFF047857), height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 6. Return Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    }
                  },
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: const Text('Return to Permitted Modules'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF075B43),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetaRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

