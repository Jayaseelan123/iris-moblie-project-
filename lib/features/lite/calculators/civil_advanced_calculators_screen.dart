import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../design_system/iris_lite_ui.dart';
import '../lite_modules.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import 'civil_calculator_engine_ext.dart';

enum CivilAdvancedToolKind {
  slopeGradient,
  brickwork,
  plasterPaint,
  bbsSteel,
  staircase,
  earthwork,
  surveying,
  roadHighway,
  costEstimator,
}

class CivilAdvancedCalculatorScreen extends StatefulWidget {
  const CivilAdvancedCalculatorScreen({
    super.key,
    required this.persona,
    required this.kind,
  });

  final LitePersona persona;
  final CivilAdvancedToolKind kind;

  @override
  State<CivilAdvancedCalculatorScreen> createState() =>
      _CivilAdvancedCalculatorScreenState();
}

class _CivilAdvancedCalculatorScreenState
    extends State<CivilAdvancedCalculatorScreen> {
  final _c1 = TextEditingController();
  final _c2 = TextEditingController();
  final _c3 = TextEditingController();
  final _c4 = TextEditingController();
  final _c5 = TextEditingController();
  final _c6 = TextEditingController();
  final _c7 = TextEditingController();
  String _opt1 = '';
  String _opt2 = '';
  bool _flag = false;

  CivilCalcStepResult? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    _applyDefaults();
  }

  void _applyDefaults() {
    _error = null;
    _result = null;
    switch (widget.kind) {
      case CivilAdvancedToolKind.slopeGradient:
        _c1.text = '1.5';
        _c2.text = '30';
        break;
      case CivilAdvancedToolKind.brickwork:
        _c1.text = '5';
        _c2.text = '3';
        _c3.text = '0.23';
        _c4.text = '190';
        _c5.text = '90';
        _c6.text = '90';
        _c7.text = '1.8';
        _opt1 = '1:6';
        break;
      case CivilAdvancedToolKind.plasterPaint:
        _c1.text = '45';
        _c2.text = '4.5';
        _c3.text = '12';
        _c4.text = '2';
        _c5.text = '11';
        _opt1 = '1:4';
        break;
      case CivilAdvancedToolKind.bbsSteel:
        _c1.text = 'B1';
        _c2.text = 'Beam';
        _c3.text = '4000';
        _c4.text = '300';
        _c5.text = '25';
        _c6.text = '4';
        _opt1 = 'l_bar';
        _opt2 = '12';
        break;
      case CivilAdvancedToolKind.staircase:
        _c1.text = '3.0';
        _c2.text = '150';
        _c3.text = '250';
        _c4.text = '1.2';
        _c5.text = '150';
        break;
      case CivilAdvancedToolKind.earthwork:
        _c1.text = '12';
        _c2.text = '4';
        _c3.text = '1.8';
        _c4.text = '20';
        _c5.text = '10';
        break;
      case CivilAdvancedToolKind.surveying:
        _c1.text = '100.000';
        _c2.text = '1.450';
        _c3.text = '2.120';
        _flag = false;
        break;
      case CivilAdvancedToolKind.roadHighway:
        _c1.text = '250';
        _c2.text = '7.0';
        _c3.text = '150';
        _c4.text = '2.5';
        _c5.text = '1.28';
        break;
      case CivilAdvancedToolKind.costEstimator:
        _c1.text = '1200';
        _c2.text = '2100';
        _c3.text = '65';
        _c4.text = '35';
        _c5.text = '3';
        _c6.text = '10';
        _c7.text = '18';
        break;
    }
  }

  @override
  void dispose() {
    for (final c in [_c1, _c2, _c3, _c4, _c5, _c6, _c7]) {
      c.dispose();
    }
    super.dispose();
  }

  double _num(TextEditingController c, String label) {
    final v = double.tryParse(c.text.trim());
    if (v == null || !v.isFinite) {
      throw ArgumentError('Enter a valid number for $label.');
    }
    return v;
  }

  void _calculate() {
    try {
      final res = switch (widget.kind) {
        CivilAdvancedToolKind.slopeGradient =>
          CivilExtendedCalculators.calculateSlopeGradient(
            riseM: _num(_c1, 'Vertical rise'),
            runM: _num(_c2, 'Horizontal run'),
          ),
        CivilAdvancedToolKind.brickwork =>
          CivilExtendedCalculators.calculateBrickwork(
            wallLengthM: _num(_c1, 'Wall length'),
            wallHeightM: _num(_c2, 'Wall height'),
            wallThicknessM: _num(_c3, 'Wall thickness'),
            brickLengthMm: _num(_c4, 'Brick length'),
            brickWidthMm: _num(_c5, 'Brick width'),
            brickHeightMm: _num(_c6, 'Brick height'),
            deductionAreaM2: _num(_c7, 'Opening deduction'),
            mortarRatio: _opt1,
          ),
        CivilAdvancedToolKind.plasterPaint =>
          CivilExtendedCalculators.calculatePlasterPaint(
            areaM2: _num(_c1, 'Gross area'),
            deductionAreaM2: _num(_c2, 'Openings deduction'),
            thicknessMm: _num(_c3, 'Plaster thickness'),
            paintCoats: _num(_c4, 'Paint coats').round(),
            paintCoverageSqmPerLitre: _num(_c5, 'Paint coverage'),
            mortarRatio: _opt1,
          ),
        CivilAdvancedToolKind.bbsSteel =>
          CivilExtendedCalculators.calculateBbsEntry(
            barMark: _c1.text.trim().isEmpty ? 'B1' : _c1.text.trim(),
            memberType: _c2.text.trim().isEmpty ? 'Member' : _c2.text.trim(),
            shape: _opt1,
            diameterMm: double.parse(_opt2),
            spanAMm: _num(_c3, 'Span / Dimension A'),
            spanBMm: _opt1 == 'straight' || _opt1 == 'circ_stirrup'
                ? 0
                : _num(_c4, 'Dimension B'),
            coverMm: _num(_c5, 'Cover'),
            numBars: _num(_c6, 'Number of bars').round(),
          ),
        CivilAdvancedToolKind.staircase =>
          CivilExtendedCalculators.calculateStaircase(
            floorHeightM: _num(_c1, 'Floor height'),
            riserMm: _num(_c2, 'Riser height'),
            treadMm: _num(_c3, 'Tread depth'),
            widthM: _num(_c4, 'Stair width'),
            waistThicknessMm: _num(_c5, 'Waist thickness'),
          ),
        CivilAdvancedToolKind.earthwork =>
          CivilExtendedCalculators.calculateEarthworkCompaction(
            lengthM: _num(_c1, 'Length'),
            widthM: _num(_c2, 'Width'),
            depthM: _num(_c3, 'Depth'),
            swellPct: _num(_c4, 'Swell %'),
            shrinkagePct: _num(_c5, 'Shrinkage %'),
          ),
        CivilAdvancedToolKind.surveying =>
          CivilExtendedCalculators.calculateSurveyingLevel(
            benchmarkRlM: _num(_c1, 'Benchmark RL'),
            backSightM: _num(_c2, 'Back Sight'),
            foreOrIntermediateSightM: _num(_c3, 'Fore/Intermediate Sight'),
            useRiseAndFall: _flag,
          ),
        CivilAdvancedToolKind.roadHighway =>
          CivilExtendedCalculators.calculateRoadLayer(
            lengthM: _num(_c1, 'Road length'),
            widthM: _num(_c2, 'Carriageway width'),
            thicknessMm: _num(_c3, 'Layer thickness'),
            camberPct: _num(_c4, 'Camber %'),
            looseFactor: _num(_c5, 'Loose factor'),
          ),
        CivilAdvancedToolKind.costEstimator =>
          CivilExtendedCalculators.calculateCostEstimate(
            builtUpAreaSqft: _num(_c1, 'Built-up area'),
            ratePerSqft: _num(_c2, 'Rate per sq.ft'),
            materialSharePct: _num(_c3, 'Material %'),
            labourSharePct: _num(_c4, 'Labour %'),
            wastagePct: _num(_c5, 'Wastage %'),
            overheadPct: _num(_c6, 'Overheads %'),
            gstPct: _num(_c7, 'GST %'),
          ),
      };
      setState(() {
        _result = res;
        _error = null;
      });
    } on ArgumentError catch (e) {
      setState(() {
        _error = '${e.message}';
        _result = null;
      });
    }
  }

  String get _title => switch (widget.kind) {
    CivilAdvancedToolKind.slopeGradient => 'Slope & Gradient',
    CivilAdvancedToolKind.brickwork => 'Brickwork & Blockwork',
    CivilAdvancedToolKind.plasterPaint => 'Plaster, Putty & Paint',
    CivilAdvancedToolKind.bbsSteel => 'Bar Bending Schedule (BBS)',
    CivilAdvancedToolKind.staircase => 'Staircase & Waist Slab',
    CivilAdvancedToolKind.earthwork => 'Earthwork & Compaction',
    CivilAdvancedToolKind.surveying => 'Surveying & Levelling',
    CivilAdvancedToolKind.roadHighway => 'Road & Highway Layer',
    CivilAdvancedToolKind.costEstimator => 'Cost & Rate Analysis',
  };

  Widget _field(
    TextEditingController ctrl,
    String label, {
    bool numeric = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: ctrl,
        keyboardType: numeric
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  List<Widget> _buildInputs() {
    switch (widget.kind) {
      case CivilAdvancedToolKind.slopeGradient:
        return [
          _field(_c1, 'Vertical Rise (m)'),
          _field(_c2, 'Horizontal Run (m)'),
        ];
      case CivilAdvancedToolKind.brickwork:
        return [
          _field(_c1, 'Wall Length (m)'),
          _field(_c2, 'Wall Height (m)'),
          _field(_c3, 'Wall Thickness (m)'),
          _field(_c4, 'Brick/Block Length (mm)'),
          _field(_c5, 'Brick/Block Width (mm)'),
          _field(_c6, 'Brick/Block Height (mm)'),
          _field(_c7, 'Door/Window Deduction Area (m²)'),
          DropdownButtonFormField<String>(
            initialValue: _opt1,
            decoration: const InputDecoration(
              labelText: 'Mortar Ratio',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            items: const ['1:3', '1:4', '1:5', '1:6']
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _opt1 = v);
            },
          ),
        ];
      case CivilAdvancedToolKind.plasterPaint:
        return [
          _field(_c1, 'Gross Wall / Ceiling Area (m²)'),
          _field(_c2, 'Openings Deduction Area (m²)'),
          _field(_c3, 'Plaster Thickness (mm)'),
          _field(_c4, 'Number of Paint Coats'),
          _field(_c5, 'Paint Coverage (m²/L per coat)'),
          DropdownButtonFormField<String>(
            initialValue: _opt1,
            decoration: const InputDecoration(
              labelText: 'Plaster Mortar Ratio',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            items: const ['1:3', '1:4', '1:5', '1:6']
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _opt1 = v);
            },
          ),
        ];
      case CivilAdvancedToolKind.bbsSteel:
        return [
          _field(_c1, 'Bar Mark (e.g. B1)', numeric: false),
          _field(_c2, 'Member Type (e.g. Beam)', numeric: false),
          DropdownButtonFormField<String>(
            initialValue: _opt1,
            decoration: const InputDecoration(
              labelText: 'Bar Shape',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'straight', child: Text('Straight Bar')),
              DropdownMenuItem(value: 'l_bar', child: Text('L-Bar (90° Bend)')),
              DropdownMenuItem(value: 'u_bar', child: Text('U-Bar (2 Bends)')),
              DropdownMenuItem(
                value: 'rect_stirrup',
                child: Text('Rectangular Stirrup'),
              ),
              DropdownMenuItem(
                value: 'circ_stirrup',
                child: Text('Circular Stirrup'),
              ),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _opt1 = v);
            },
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _opt2,
            decoration: const InputDecoration(
              labelText: 'Bar Diameter D (mm)',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            items: const ['8', '10', '12', '16', '20', '25', '32']
                .map((d) => DropdownMenuItem(value: d, child: Text('Ø$d mm')))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _opt2 = v);
            },
          ),
          const SizedBox(height: 10),
          _field(_c3, 'Span / Dimension A (mm)'),
          if (_opt1 != 'straight' && _opt1 != 'circ_stirrup')
            _field(_c4, 'Leg / Depth B (mm)'),
          _field(_c5, 'Concrete Cover (mm)'),
          _field(_c6, 'Number of Bars'),
        ];
      case CivilAdvancedToolKind.staircase:
        return [
          _field(_c1, 'Floor-to-Floor Height (m)'),
          _field(_c2, 'Target Riser Height (mm)'),
          _field(_c3, 'Tread Depth (mm)'),
          _field(_c4, 'Stair Width (m)'),
          _field(_c5, 'Waist Slab Thickness (mm)'),
        ];
      case CivilAdvancedToolKind.earthwork:
        return [
          _field(_c1, 'Excavation Length (m)'),
          _field(_c2, 'Excavation Width (m)'),
          _field(_c3, 'Excavation Depth (m)'),
          _field(_c4, 'Soil Swell (%)'),
          _field(_c5, 'Compaction Shrinkage (%)'),
        ];
      case CivilAdvancedToolKind.surveying:
        return [
          _field(_c1, 'Benchmark / Previous RL (m)'),
          _field(_c2, 'Back Sight BS (m)'),
          _field(_c3, 'Fore / Intermediate Sight (m)'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Use Rise & Fall Method'),
            subtitle: const Text('Off = Height of Instrument (HI) Method'),
            value: _flag,
            onChanged: (v) => setState(() => _flag = v),
          ),
        ];
      case CivilAdvancedToolKind.roadHighway:
        return [
          _field(_c1, 'Road Section Length (m)'),
          _field(_c2, 'Carriageway Width (m)'),
          _field(_c3, 'Layer Thickness (mm)'),
          _field(_c4, 'Camber (%)'),
          _field(_c5, 'Loose Compaction Factor'),
        ];
      case CivilAdvancedToolKind.costEstimator:
        return [
          _field(_c1, 'Built-up Area (sq.ft)'),
          _field(_c2, 'Base Rate (₹ / sq.ft)'),
          _field(_c3, 'Material Share (%)'),
          _field(_c4, 'Labour Share (%)'),
          _field(_c5, 'Material Wastage (%)'),
          _field(_c6, 'Overheads (%)'),
          _field(_c7, 'GST (%)'),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final res = _result;
    return LiteScaffold(
      persona: widget.persona,
      title: _title,
      activeModule: LiteModule.calculators,
      showBackButton: true,
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.md),
        children: [
          IrisModuleCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ..._buildInputs(),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: IrisSecondaryButton(
                        label: 'Reset',
                        onPressed: () => setState(_applyDefaults),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: IrisPrimaryButton(
                        label: 'Calculate',
                        icon: Icons.calculate_outlined,
                        onPressed: _calculate,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.dangerBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _error!,
                style: const TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (res != null) ...[
            const SizedBox(height: 14),
            IrisModuleCard(
              elevated: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(res.primaryLabel, style: AppTokens.caption),
                  const SizedBox(height: 2),
                  Text(
                    res.primaryValue,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
                  ),
                  if (res.secondaryValue != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${res.secondaryLabel}: ${res.secondaryValue}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                  const Divider(height: 20),
                  Text(
                    'Formula: ${res.formula}',
                    style: AppTokens.caption.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('Substituted: ${res.substituted}', style: AppTokens.caption),
                  const SizedBox(height: 10),
                  const Text(
                    'Step-by-Step Calculation',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  for (final step in res.steps)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text('• $step', style: AppTokens.body),
                    ),
                  if (res.assumptions.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    for (final a in res.assumptions)
                      Text(
                        'Note: $a',
                        style: AppTokens.caption.copyWith(
                          color: res.isDesignEstimateWarning
                              ? AppColors.amberDark
                              : AppColors.textSecondary,
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
