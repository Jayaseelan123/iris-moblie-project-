import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/models/models.dart';

InputDecoration _decoration(String? label, [String? helper]) => InputDecoration(
      labelText: label,
      helperText: helper,
      helperMaxLines: 2,
      filled: true,
      fillColor: AppColors.surfaceElevated,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
    );

/// Chooses a registered vendor; the backend needs its id, not a typed name.
class VendorDropdown extends StatelessWidget {
  const VendorDropdown({
    super.key,
    required this.vendors,
    required this.label,
    required this.onChanged,
    this.preferred,
  });

  final List<VendorItem> vendors;
  final String label;
  final ValueChanged<String> onChanged;

  /// Vendor category listed first.
  final String? preferred;

  @override
  Widget build(BuildContext context) {
    final ordered = [
      ...vendors.where((v) => v.category == preferred),
      ...vendors.where((v) => v.category != preferred),
    ];
    return DropdownButtonFormField<String>(
      isExpanded: true,
      decoration: _decoration(
          label, vendors.isEmpty ? 'No vendors yet. Register one first.' : null),
      items: [
        for (final v in ordered)
          DropdownMenuItem(
              value: v.id, child: Text(v.name, overflow: TextOverflow.ellipsis)),
      ],
      onChanged: (v) => onChanged(v ?? ''),
    );
  }
}

/// Chooses a labour worker from the list the backend returns.
class WorkerDropdown extends StatelessWidget {
  const WorkerDropdown({super.key, required this.workers, required this.onChanged});

  final Future<List<WorkerOption>?> workers;
  final ValueChanged<WorkerOption> onChanged;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<WorkerOption>?>(
      future: workers,
      builder: (context, snapshot) {
        final list = snapshot.data ?? const <WorkerOption>[];
        final note = snapshot.connectionState != ConnectionState.done
            ? 'Loading workers…'
            : snapshot.data == null
                ? 'Workers could not be loaded.'
                : list.isEmpty
                    ? 'No workers are registered. Add them in the web console.'
                    : null;
        return DropdownButtonFormField<String>(
          isExpanded: true,
          decoration: _decoration(null, note),
          hint: const Text('Select a worker'),
          items: [
            for (final w in list)
              DropdownMenuItem(
                value: w.id,
                child: Text(
                  w.trade.isEmpty ? w.name : '${w.name} (${w.trade})',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (id) {
            for (final w in list) {
              if (w.id == id) onChanged(w);
            }
          },
        );
      },
    );
  }
}
