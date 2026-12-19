import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/lite_api.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/offline/lite_offline_store.dart';
import '../../../core/providers/app_state.dart';
import '../../../core/services/api_service.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../design_system/iris_lite_ui.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import 'trade_bill_signature_pad.dart';

String _fmtInr(double amount) =>
    '₹${NumberFormat('#,##,##0.##', 'en_IN').format(amount)}';

double _readBillAmount(Map<String, dynamic> bill) {
  final raw =
      bill['totalAmount'] ??
      bill['total_amount'] ??
      bill['amount'] ??
      bill['baseAmount'] ??
      bill['base_amount'] ??
      0;
  if (raw is num) return raw.toDouble();
  return double.tryParse('$raw') ?? 0;
}

String _readBillStatus(Map<String, dynamic> bill) =>
    '${bill['status'] ?? 'draft'}'.trim().toLowerCase();

String _readStr(
  Map<String, dynamic> m,
  List<String> keys, [
  String fallback = '',
]) {
  for (final k in keys) {
    final v = m[k];
    if (v != null && '$v'.trim().isNotEmpty && '$v' != 'null') {
      return '$v'.trim();
    }
  }
  return fallback;
}

class NewTradeBillWithEvidenceScreen extends StatefulWidget {
  const NewTradeBillWithEvidenceScreen({
    super.key,
    required this.persona,
    this.api,
    @visibleForTesting this.uploadAttachment,
  });

  final LitePersona persona;
  final LiteApi? api;
  final Future<({String id, String url})?> Function({
    required String projectId,
    required String siteId,
    required String fileName,
    required Uint8List bytes,
    required String category,
  })?
  uploadAttachment;

  @override
  State<NewTradeBillWithEvidenceScreen> createState() =>
      _NewTradeBillWithEvidenceScreenState();
}

class _NewTradeBillWithEvidenceScreenState
    extends State<NewTradeBillWithEvidenceScreen> {
  late final LiteApi _api = widget.api ?? LiteApi();
  final _sigKey = GlobalKey<SignatureCapturePadState>();

  String? _projectId;
  String? _siteId;
  String _category = 'shuttering';
  String _unit = 'nos';

  final _dateCtrl = TextEditingController(
    text: DateTime.now().toIso8601String().split('T').first,
  );
  final _billNumberCtrl = TextEditingController();
  final _partyCtrl = TextEditingController();
  final _materialNameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _rateCtrl = TextEditingController();
  final _taxCtrl = TextEditingController(text: '0');
  final _remarksCtrl = TextEditingController();

  Uint8List? _billPhotoBytes;
  String? _billPhotoName;
  Uint8List? _signatureBytes;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final state = context.read<AppState>();
      if (state.projects.isEmpty) {
        try {
          await state.fetchLiveData(silent: true, liteOnly: true);
        } catch (_) {}
      }
      if (!mounted) return;
      if (state.projects.isNotEmpty) {
        setState(() {
          _projectId = state.selectedProject?.id ?? state.projects.first.id;
          final projSites = state.sites
              .where((s) => s.projectId == _projectId)
              .toList();
          if (projSites.isNotEmpty) _siteId = projSites.first.id;
        });
      }
    });
  }

  @override
  void dispose() {
    _dateCtrl.dispose();
    _billNumberCtrl.dispose();
    _partyCtrl.dispose();
    _materialNameCtrl.dispose();
    _descCtrl.dispose();
    _qtyCtrl.dispose();
    _rateCtrl.dispose();
    _taxCtrl.dispose();
    _remarksCtrl.dispose();
    super.dispose();
  }

  double? get _qty => double.tryParse(_qtyCtrl.text.trim());
  double? get _rate => double.tryParse(_rateCtrl.text.trim());
  double get _tax => double.tryParse(_taxCtrl.text.trim()) ?? 0;

  double? get _subtotal {
    final q = _qty;
    final r = _rate;
    if (q == null || r == null || q <= 0 || r <= 0 || q.isNaN || r.isNaN) {
      return null;
    }
    return q * r;
  }

  double? get _total {
    final sub = _subtotal;
    if (sub == null || _tax < 0 || _tax.isNaN || _tax.isInfinite) return null;
    return sub + _tax;
  }

  Future<void> _captureFromCamera() async {
    try {
      final shot = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (shot == null) return;
      final bytes = await shot.readAsBytes();
      if (bytes.isEmpty) {
        setState(() => _error = 'Captured bill image is empty.');
        return;
      }
      final val = ApiService.validateDrawingFileBytes(shot.name, bytes);
      if (!val.valid) {
        setState(() => _error = val.error);
        return;
      }
      setState(() {
        _billPhotoBytes = bytes;
        _billPhotoName = shot.name;
        _error = null;
      });
    } catch (e) {
      setState(() => _error = 'Camera capture failed: $e');
    }
  }

  Future<void> _pickBillDocument() async {
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
      );
      if (picked.isEmpty) return;
      final file = picked.first;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        setState(() => _error = 'Selected bill attachment is empty.');
        return;
      }
      final val = ApiService.validateDrawingFileBytes(file.name, bytes);
      if (!val.valid) {
        setState(() => _error = val.error);
        return;
      }
      setState(() {
        _billPhotoBytes = bytes;
        _billPhotoName = file.name;
        _error = null;
      });
    } catch (e) {
      setState(() => _error = 'File pick failed: $e');
    }
  }

  Future<({String id, String url})?> _uploadBytes({
    required String projectId,
    required String siteId,
    required String fileName,
    required Uint8List bytes,
    required String category,
  }) async {
    if (widget.uploadAttachment != null) {
      return widget.uploadAttachment!(
        projectId: projectId,
        siteId: siteId,
        fileName: fileName,
        bytes: bytes,
        category: category,
      );
    }
    if (siteId.isNotEmpty) {
      final res = await ApiService().uploadSiteMaterialAttachment(
        siteId,
        fileName: fileName,
        bytes: bytes,
        projectId: projectId,
        category: category,
        title: fileName,
      );
      if (res != null) return res;
    }
    final artifact = await ApiService().uploadProjectDocument(
      projectId,
      title: fileName,
      documentNumber: 'TB-${DateTime.now().millisecondsSinceEpoch}',
      category: category,
      revision: 'R0',
      fileName: fileName,
      bytes: bytes,
      siteId: siteId.isNotEmpty ? siteId : null,
    );
    if (artifact == null) return null;
    return (id: artifact.id, url: artifact.fileUrl);
  }

  Future<void> _save({required bool submitForApproval}) async {
    if (_submitting) return;
    final state = context.read<AppState>();
    final projectId = _projectId ?? '';
    final siteId = _siteId ?? '';
    final dateStr = _dateCtrl.text.trim();
    final party = _partyCtrl.text.trim();
    final matName = _materialNameCtrl.text.trim();
    final desc = _descCtrl.text.trim();
    final qty = _qty;
    final rate = _rate;
    final sub = _subtotal;
    final tot = _total;

    if (projectId.isEmpty) {
      setState(() => _error = 'Select a zone.');
      return;
    }
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dateStr) ||
        DateTime.tryParse(dateStr) == null) {
      setState(() => _error = 'Bill Date must be a valid YYYY-MM-DD date.');
      return;
    }
    if (party.isEmpty) {
      setState(() => _error = 'Vendor / Party Name is required.');
      return;
    }
    if (matName.isEmpty) {
      setState(() => _error = 'Material / Bill Title is required.');
      return;
    }
    if (desc.isEmpty) {
      setState(() => _error = 'Material Description is required.');
      return;
    }
    if (qty == null || qty <= 0) {
      setState(() => _error = 'Quantity must be greater than 0.');
      return;
    }
    if (rate == null || rate <= 0) {
      setState(() => _error = 'Bill Rate must be greater than 0.');
      return;
    }
    if (sub == null || tot == null) {
      setState(() => _error = 'Enter valid non-negative tax and bill amounts.');
      return;
    }
    if (submitForApproval && _billPhotoBytes == null) {
      setState(
        () => _error =
            'Bill photo or PDF attachment is required before submitting.',
      );
      return;
    }

    Uint8List? sigBytes = _signatureBytes;
    if (sigBytes == null && _sigKey.currentState?.hasSignature == true) {
      sigBytes = await _sigKey.currentState!.exportPng();
    }
    if (submitForApproval && (sigBytes == null || sigBytes.isEmpty)) {
      setState(
        () => _error = 'Submitter signature is required before submitting.',
      );
      return;
    }

    if (submitForApproval) {
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirm Trade Bill Submission'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Vendor: $party'),
              Text('Material: $matName ($qty $_unit × ${_fmtInr(rate)})'),
              Text('Total Amount: ${_fmtInr(tot)}'),
              Text('Bill Date: $dateStr'),
              Text('Attachment: ${_billPhotoName ?? "Attached"}'),
              const Text('Signature: Captured'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Back'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Confirm & Submit'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      String? attachmentId;
      String? attachmentUrl;
      if (_billPhotoBytes != null && _billPhotoName != null) {
        final up = await _uploadBytes(
          projectId: projectId,
          siteId: siteId,
          fileName: _billPhotoName!,
          bytes: _billPhotoBytes!,
          category: 'trade_bill',
        );
        if (up == null) {
          throw const UnknownFailure('Bill attachment upload failed.');
        }
        attachmentId = up.id;
        attachmentUrl = up.url;
      }

      String? signatureId;
      String? signatureUrl;
      if (sigBytes != null && sigBytes.isNotEmpty) {
        final sigUp = await _uploadBytes(
          projectId: projectId,
          siteId: siteId,
          fileName: 'signature_${DateTime.now().millisecondsSinceEpoch}.png',
          bytes: sigBytes,
          category: 'trade_bill_signature',
        );
        if (sigUp == null) {
          throw const UnknownFailure('Signature upload failed.');
        }
        signatureId = sigUp.id;
        signatureUrl = sigUp.url;
      }

      final eventId = LiteOfflineStore.instance.newClientEventId();
      final created = await _api.createTradeBill(projectId, {
        if (siteId.isNotEmpty) 'siteId': siteId,
        if (_billNumberCtrl.text.trim().isNotEmpty)
          'billNumber': _billNumberCtrl.text.trim(),
        'partyName': party,
        'title': matName,
        'description': desc,
        'tradeCategory': _category,
        'quantity': qty,
        'unit': _unit,
        'unitPrice': rate,
        'baseAmount': sub,
        'taxAmount': _tax,
        'amount': tot,
        'totalAmount': tot,
        'billDate': dateStr,
        if (_remarksCtrl.text.trim().isNotEmpty)
          'notes': _remarksCtrl.text.trim(),
        'attachmentId': ?attachmentId,
        'receiptUrl': ?attachmentUrl,
        'signatureId': ?signatureId,
        'signatureUrl': ?signatureUrl,
        'signedByUserId': state.user?.id ?? '',
        'signedByRole': widget.persona.title,
        'signedAt': DateTime.now().toUtc().toIso8601String(),
        'status': 'draft',
      }, clientEventId: eventId);

      final billId = _readStr(created, ['id', 'bill_id']);
      if (submitForApproval && billId.isNotEmpty) {
        await _api.submitTradeBill(
          projectId,
          billId,
          body: {'receiptUrl': ?attachmentUrl, 'signatureUrl': ?signatureUrl},
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            submitForApproval
                ? 'Trade bill submitted for approval.'
                : 'Trade bill draft saved.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final projects = state.projects;
    final sites = state.sites.where((s) => s.projectId == _projectId).toList();

    return LiteScaffold(
      persona: widget.persona,
      title: 'New Trade Bill',
      showBackButton: true,
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.md),
        children: [
          const IrisPageHeader(
            eyebrow: 'Trade Bills',
            title: 'New Trade Bill',
            description:
                'Capture bill details, photo evidence, and submitter signature for approval.',
          ),
          const SizedBox(height: 12),
          if (projects.isEmpty) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.dangerBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.danger),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'No authorized zones loaded. Tap Retry to load zones.',
                      style: TextStyle(color: AppColors.danger, fontSize: 12),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      final st = context.read<AppState>();
                      try {
                        await st.fetchLiveData(silent: true, liteOnly: true);
                      } catch (_) {}
                      if (mounted && st.projects.isNotEmpty) {
                        setState(() {
                          _projectId =
                              st.selectedProject?.id ?? st.projects.first.id;
                          final s = st.sites
                              .where((x) => x.projectId == _projectId)
                              .toList();
                          _siteId = s.isNotEmpty ? s.first.id : null;
                        });
                      }
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _projectId,
            decoration: const InputDecoration(labelText: 'Zone *'),
            items: [
              for (final p in projects)
                DropdownMenuItem(
                  value: p.id,
                  child: Text(p.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) {
              setState(() {
                _projectId = v;
                final nextSites = state.sites
                    .where((s) => s.projectId == v)
                    .toList();
                _siteId = nextSites.isNotEmpty ? nextSites.first.id : null;
              });
            },
          ),
          const SizedBox(height: 10),
          if (sites.isNotEmpty) ...[
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _siteId,
              decoration: const InputDecoration(labelText: 'Site *'),
              items: [
                for (final s in sites)
                  DropdownMenuItem(
                    value: s.id,
                    child: Text(s.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => _siteId = v),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _dateCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Bill Date (YYYY-MM-DD) *',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _billNumberCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Bill / Ref No.',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _partyCtrl,
            decoration: const InputDecoration(
              labelText: 'Vendor / Party Name *',
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _category,
            decoration: const InputDecoration(
              labelText: 'Material / Trade Category *',
            ),
            items:
                const [
                      ('shuttering', 'Shuttering / Formwork'),
                      ('procurement', 'Procurement / Materials'),
                      ('ceiling_plastering', 'Ceiling Plastering'),
                      ('wall_plastering', 'Wall Plastering'),
                      ('waterproofing', 'Waterproofing'),
                      ('tile_laying', 'Tile Laying'),
                    ]
                    .map(
                      (e) => DropdownMenuItem(value: e.$1, child: Text(e.$2)),
                    )
                    .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _category = v);
            },
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _materialNameCtrl,
            decoration: const InputDecoration(
              labelText: 'Material / Work Name *',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _descCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Material Description *',
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _qtyCtrl,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Quantity *'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _unit,
                  decoration: const InputDecoration(labelText: 'Unit *'),
                  items:
                      const [
                            'nos',
                            'bags',
                            'kg',
                            'MT',
                            'm³',
                            'cft',
                            'sq.ft',
                            'ls',
                          ]
                          .map(
                            (u) => DropdownMenuItem(value: u, child: Text(u)),
                          )
                          .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _unit = v);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _rateCtrl,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Bill Rate (₹) *',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _taxCtrl,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Tax / GST (₹, optional)',
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Line Amount: ${_subtotal == null ? "—" : _fmtInr(_subtotal!)}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  'Total Bill Amount: ${_total == null ? "Enter valid Qty & Rate" : _fmtInr(_total!)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text('Bill Photo / Document *', style: AppTokens.h2),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              IrisSecondaryButton(
                label: _billPhotoBytes == null
                    ? 'Capture Bill Photo'
                    : 'Retake Photo',
                icon: Icons.camera_alt_outlined,
                onPressed: _submitting ? null : _captureFromCamera,
              ),
              IrisSecondaryButton(
                label: _billPhotoBytes == null
                    ? 'Choose Image / PDF'
                    : 'Replace File',
                icon: Icons.attach_file_rounded,
                onPressed: _submitting ? null : _pickBillDocument,
              ),
            ],
          ),
          if (_billPhotoName != null) ...[
            const SizedBox(height: 8),
            Text(
              'Attached: $_billPhotoName (${(_billPhotoBytes!.length / 1024).toStringAsFixed(1)} KB)',
              style: const TextStyle(
                color: AppColors.success,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 14),
          const Text('Submitter Signature *', style: AppTokens.h2),
          const SizedBox(height: 4),
          const Text(
            'Captured signature is evidence of submission; identity is authenticated by your signed-in session.',
            style: AppTokens.caption,
          ),
          const SizedBox(height: 8),
          SignatureCapturePad(
            key: _sigKey,
            onChanged: (bytes) => _signatureBytes = bytes,
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _remarksCtrl,
            decoration: const InputDecoration(labelText: 'Remarks (optional)'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: IrisSecondaryButton(
                  label: 'Save Draft',
                  expanded: true,
                  onPressed: _submitting
                      ? null
                      : () => _save(submitForApproval: false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: IrisPrimaryButton(
                  label: _submitting ? 'Submitting…' : 'Submit Bill',
                  expanded: true,
                  onPressed: _submitting
                      ? null
                      : () => _save(submitForApproval: true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SiteApprovalQueueScreen extends StatefulWidget {
  const SiteApprovalQueueScreen({super.key, required this.persona, this.api});

  final LitePersona persona;
  final LiteApi? api;

  @override
  State<SiteApprovalQueueScreen> createState() =>
      _SiteApprovalQueueScreenState();
}

class _SiteApprovalQueueScreenState extends State<SiteApprovalQueueScreen> {
  late final LiteApi _api = widget.api ?? LiteApi();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _bills = const [];
  String _statusFilter = 'pending';

  bool get _canApprove =>
      widget.persona == LitePersona.organizationAdmin ||
      widget.persona == LitePersona.accountsManager;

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
      final rows = <Map<String, dynamic>>[];
      for (final p in state.projects) {
        final list = await _api.tradeBills(p.id);
        for (final item in list) {
          rows.add({...item, 'projectName': p.name, 'project_id': p.id});
        }
      }
      if (!mounted) return;
      setState(() {
        _bills = rows;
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
    final filtered = _bills.where((b) {
      final st = _readBillStatus(b);
      if (_statusFilter == 'pending') {
        return st == 'submitted' || st == 'pending' || st == 'pending_approval';
      }
      if (_statusFilter == 'all') return true;
      return st == _statusFilter;
    }).toList();

    return LiteScaffold(
      persona: widget.persona,
      title: 'Site Approval Queue',
      showBackButton: true,
      onRefresh: _load,
      body: _loading
          ? const LiteStateView.loading()
          : _error != null
          ? LiteStateView.error(_error!, onRetry: _load)
          : ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                const IrisPageHeader(
                  eyebrow: 'Trade Bills',
                  title: 'Site Approval Queue',
                  description:
                      'Review submitted trade bills and complete verification before approval.',
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final opt in const [
                      ('pending', 'Pending Approval'),
                      ('approved', 'Approved'),
                      ('rejected', 'Rejected'),
                      ('all', 'All'),
                    ])
                      ChoiceChip(
                        label: Text(opt.$2),
                        selected: _statusFilter == opt.$1,
                        onSelected: (_) =>
                            setState(() => _statusFilter = opt.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (filtered.isEmpty)
                  const LiteStateView.empty('No trade bills in this queue.')
                else
                  for (final b in filtered)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: IrisModuleCard(
                        onTap: () async {
                          final updated = await Navigator.of(context)
                              .push<bool>(
                                MaterialPageRoute(
                                  builder: (_) => SiteApprovalDetailScreen(
                                    persona: widget.persona,
                                    bill: b,
                                    canApprove: _canApprove,
                                    api: _api,
                                  ),
                                ),
                              );
                          if (updated == true) await _load();
                        },
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            _readStr(b, ['title', 'billNumber'], 'Trade Bill'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${_readStr(b, ['partyName', 'party_name'], 'Vendor')} · ${_readStr(b, ['projectName'], '')} · ${_readBillStatus(b).toUpperCase()}',
                          ),
                          trailing: Text(
                            _fmtInr(_readBillAmount(b)),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
    );
  }
}

class SiteApprovalDetailScreen extends StatefulWidget {
  const SiteApprovalDetailScreen({
    super.key,
    required this.persona,
    required this.bill,
    required this.canApprove,
    this.api,
  });

  final LitePersona persona;
  final Map<String, dynamic> bill;
  final bool canApprove;
  final LiteApi? api;

  @override
  State<SiteApprovalDetailScreen> createState() =>
      _SiteApprovalDetailScreenState();
}

class _SiteApprovalDetailScreenState extends State<SiteApprovalDetailScreen> {
  late final LiteApi _api = widget.api ?? LiteApi();
  bool _busy = false;
  String? _error;

  // Mandatory 8-item verification checklist — never auto-ticked!
  final List<({String key, String label, bool checked})> _checks = [
    (key: 'vendor', label: 'Vendor details checked', checked: false),
    (key: 'date', label: 'Bill date checked', checked: false),
    (key: 'material', label: 'Material details checked', checked: false),
    (key: 'qty', label: 'Quantity checked', checked: false),
    (key: 'rate', label: 'Bill rate checked', checked: false),
    (key: 'photo', label: 'Bill photo/document inspected', checked: false),
    (
      key: 'signature',
      label: 'Signature and submitter identity checked',
      checked: false,
    ),
    (
      key: 'supporting',
      label: 'Supporting information reviewed',
      checked: false,
    ),
  ];

  bool get _allChecked => _checks.every((c) => c.checked);

  Future<void> _approve() async {
    if (!_allChecked) {
      setState(
        () => _error =
            'Complete all 8 verification checklist items before approving.',
      );
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Site Approval'),
        content: Text(
          'Approve ${_readStr(widget.bill, ['title'], 'Trade Bill')} for ${_fmtInr(_readBillAmount(widget.bill))}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirm Approve'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _decide('approve');
  }

  Future<void> _reject() async {
    final result = await showDialog<({String reason, String remarks})>(
      context: context,
      builder: (_) => const _RejectBillDialog(),
    );
    if (result == null) return;
    await _decide(
      'reject',
      extra: {'rejectionReason': result.reason, 'remarks': result.remarks},
    );
  }

  Future<void> _decide(
    String decision, {
    Map<String, dynamic> extra = const {},
  }) async {
    final projectId = _readStr(widget.bill, ['project_id', 'projectId']);
    final billId = _readStr(widget.bill, ['id', 'bill_id']);
    if (projectId.isEmpty || billId.isEmpty) {
      setState(() => _error = 'Bill identifiers missing.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _api.decideTradeBill(
        projectId,
        billId,
        decision: decision,
        body: {
          'verificationChecklist': {for (final c in _checks) c.key: c.checked},
          ...extra,
        },
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.bill;
    final status = _readBillStatus(b);
    final isPending =
        status == 'submitted' ||
        status == 'pending' ||
        status == 'pending_approval';
    final currentUserId = context.read<AppState>().user?.id ?? '';
    final submittedById = _readStr(b, [
      'submittedByUserId',
      'submitted_by_user_id',
      'submittedBy',
      'submitted_by',
      'createdByUserId',
      'created_by_user_id',
      'createdBy',
      'created_by',
      'signedByUserId',
      'signed_by_user_id',
    ]);
    final isSelfSubmission =
        currentUserId.isNotEmpty &&
        submittedById.isNotEmpty &&
        currentUserId == submittedById;

    final receiptUrl = _readStr(b, [
      'receiptUrl',
      'receipt_url',
      'attachmentUrl',
    ]);
    final signatureUrl = _readStr(b, ['signatureUrl', 'signature_url']);

    return LiteScaffold(
      persona: widget.persona,
      title: 'Site Approval Details',
      showBackButton: true,
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.md),
        children: [
          IrisPageHeader(
            eyebrow: 'Trade Bills',
            title: 'Site Approval Details',
            description: _readStr(b, ['title'], 'Trade Bill'),
          ),
          const SizedBox(height: 12),
          IrisModuleCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_readStr(b, ['title'], 'Trade Bill'), style: AppTokens.h2),
                const SizedBox(height: 6),
                Text('Status: ${status.toUpperCase()}'),
                Text(
                  'Vendor: ${_readStr(b, ['partyName', 'party_name'], '—')}',
                ),
                Text(
                  'Bill Date: ${_readStr(b, ['billDate', 'bill_date'], '—')}',
                ),
                Text('Total Amount: ${_fmtInr(_readBillAmount(b))}'),
                Text(
                  'Description: ${_readStr(b, ['description', 'notes'], '—')}',
                ),
                if (receiptUrl.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  IrisSecondaryButton(
                    label: 'Inspect Bill Photo / Document',
                    icon: Icons.photo_outlined,
                    onPressed: () async {
                      final uri = Uri.tryParse(receiptUrl);
                      if (uri != null) {
                        await launchUrl(
                          uri,
                          mode: LaunchMode.externalApplication,
                        );
                      }
                    },
                  ),
                ],
                if (signatureUrl.isNotEmpty)
                  Text(
                    'Signature Reference: Attached (${_readStr(b, ['signedByRole'], 'Submitter')})',
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          IrisModuleCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Site Verification Checklist',
                  style: AppTokens.h2,
                ),
                for (var i = 0; i < _checks.length; i++)
                  Material(
                    type: MaterialType.transparency,
                    child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      value: _checks[i].checked,
                      title: Text(_checks[i].label),
                      onChanged: (v) {
                        setState(() {
                          _checks[i] = (
                            key: _checks[i].key,
                            label: _checks[i].label,
                            checked: v ?? false,
                          );
                        });
                      },
                    ),
                  ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (widget.canApprove && isPending && !isSelfSubmission) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: IrisSecondaryButton(
                    label: 'Reject',
                    expanded: true,
                    onPressed: _busy ? null : _reject,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: IrisPrimaryButton(
                    label: 'Approve',
                    expanded: true,
                    onPressed: (_busy || !_allChecked) ? null : _approve,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RejectBillDialog extends StatefulWidget {
  const _RejectBillDialog();

  @override
  State<_RejectBillDialog> createState() => _RejectBillDialogState();
}

class _RejectBillDialogState extends State<_RejectBillDialog> {
  final _reasonCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();
  String? _err;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    _remarksCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reject Trade Bill'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _reasonCtrl,
            decoration: const InputDecoration(labelText: 'Rejection Reason *'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _remarksCtrl,
            decoration: const InputDecoration(
              labelText: 'Additional Remarks (optional)',
            ),
          ),
          if (_err != null) ...[
            const SizedBox(height: 8),
            Text(_err!, style: const TextStyle(color: AppColors.danger)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final reason = _reasonCtrl.text.trim();
            if (reason.isEmpty) {
              setState(() => _err = 'Rejection reason is required.');
              return;
            }
            Navigator.of(context)
                .pop((reason: reason, remarks: _remarksCtrl.text.trim()));
          },
          child: const Text('Submit Rejection'),
        ),
      ],
    );
  }
}
