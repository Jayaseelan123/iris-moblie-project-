import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../design_system/iris_lite_ui.dart';
import '../lite_modules.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import 'civil_calculator_engine.dart';
import 'civil_shape_diagrams.dart';

class CalcResultPanel extends StatelessWidget {
  const CalcResultPanel({
    super.key,
    required this.rows,
    required this.formula,
    required this.copySummary,
    this.assumptions,
  });

  final List<(String label, String value)> rows;
  final String formula;
  final String copySummary;
  final String? assumptions;

  @override
  Widget build(BuildContext context) {
    return IrisModuleCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Calculated Result',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
              IrisSecondaryButton(
                label: 'Copy',
                icon: Icons.copy_rounded,
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: copySummary));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Result copied to clipboard.'),
                    ),
                  );
                },
              ),
            ],
          ),
          const Divider(height: 12),
          for (final (label, value) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      value,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const Divider(height: 14),
          Text(
            'Formula: $formula',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          if (assumptions != null) ...[
            const SizedBox(height: 4),
            Text(
              assumptions!,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

Widget _actionButtons({
  required VoidCallback onCalculate,
  required VoidCallback onReset,
}) {
  return Row(
    children: [
      Expanded(
        child: IrisPrimaryButton(
          label: 'Calculate',
          expanded: true,
          onPressed: onCalculate,
        ),
      ),
      const SizedBox(width: 10),
      IrisSecondaryButton(label: 'Reset', onPressed: onReset),
    ],
  );
}

Widget _errorBanner(String? error) {
  if (error == null) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.dangerBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
      ),
      child: Text(
        error,
        style: const TextStyle(
          color: AppColors.danger,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

Widget _precisionSelector(int decimals, ValueChanged<int> onChanged) {
  return DropdownButtonFormField<int>(
    isExpanded: true,
    isDense: true,
    initialValue: decimals,
    decoration: const InputDecoration(
      labelText: 'Precision',
      isDense: true,
      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    ),
    items: const [2, 3, 4, 5, 6]
        .map(
          (d) => DropdownMenuItem(
            value: d,
            child: Text('$d dec', overflow: TextOverflow.ellipsis),
          ),
        )
        .toList(),
    onChanged: (v) {
      if (v != null) onChanged(v);
    },
  );
}

double? _parsePositive(TextEditingController ctrl) =>
    double.tryParse(ctrl.text.trim());

// 1. Length & Diagonal Calculator
class LengthDiagonalCalculatorScreen extends StatefulWidget {
  const LengthDiagonalCalculatorScreen({super.key, required this.persona});
  final LitePersona persona;

  @override
  State<LengthDiagonalCalculatorScreen> createState() =>
      _LengthDiagonalCalculatorScreenState();
}

class _LengthDiagonalCalculatorScreenState
    extends State<LengthDiagonalCalculatorScreen> {
  DiagonalMode _mode = DiagonalMode.rectangle;
  String _unit = 'm';
  int _decimals = 4;
  final _a = TextEditingController(text: '4');
  final _b = TextEditingController(text: '3');
  final _c = TextEditingController(text: '3');
  final _angle = TextEditingController(text: '90');
  ExtendedDiagonalResult? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    _calculate();
  }

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    _c.dispose();
    _angle.dispose();
    super.dispose();
  }

  void _calculate() {
    final a = _parsePositive(_a);
    final b = _parsePositive(_b);
    final c = _parsePositive(_c);
    final ang = _parsePositive(_angle);
    try {
      final res = CivilCalculatorEngine.calculateExtendedDiagonal(
        mode: _mode,
        unit: _unit,
        a: a,
        b: b,
        c: c,
        angleDeg: ang,
      );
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

  void _reset() {
    _a.text = '4';
    _b.text = '3';
    _c.text = '3';
    _angle.text = '90';
    setState(() {
      _mode = DiagonalMode.rectangle;
      _unit = 'm';
      _decimals = 4;
    });
    _calculate();
  }

  @override
  Widget build(BuildContext context) {
    return LiteScaffold(
      persona: widget.persona,
      title: 'Length & Diagonal',
      activeModule: LiteModule.calculators,
      showBackButton: true,
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.md),
        children: [
          const IrisPageHeader(
            eyebrow: 'Civil Calculators',
            title: 'Length & Diagonal',
            description:
                'Deterministic pure-math diagonal and length tools · Zero AI.',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in DiagonalMode.values)
                ChoiceChip(
                  label: Text(m.label),
                  selected: _mode == m,
                  onSelected: (_) {
                    setState(() => _mode = m);
                    _calculate();
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          ShapeDiagramBox(
            title: _mode.label,
            subtitle: _mode.subtitle,
            painter: DiagonalModePainter(mode: _mode, unit: _unit),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _unit,
                  decoration: const InputDecoration(labelText: 'Unit'),
                  items: CivilCalculatorEngine.lengthUnits
                      .map(
                        (u) => DropdownMenuItem(
                          value: u,
                          child: Text(u, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _unit = v);
                      _calculate();
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _precisionSelector(_decimals, (d) {
                  setState(() => _decimals = d);
                }),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _a,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: _mode == DiagonalMode.square
                  ? 'Side Length ($_unit)'
                  : _mode == DiagonalMode.triangleSas
                  ? 'Side A ($_unit)'
                  : 'Length ($_unit)',
            ),
          ),
          if (_mode != DiagonalMode.square) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _b,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: _mode == DiagonalMode.triangleSas
                    ? 'Side B ($_unit)'
                    : 'Width ($_unit)',
              ),
            ),
          ],
          if (_mode == DiagonalMode.cuboidSpace) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _c,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: 'Height ($_unit)'),
            ),
          ],
          if (_mode == DiagonalMode.triangleSas) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _angle,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Included Angle C (degrees)',
              ),
            ),
          ],
          const SizedBox(height: 14),
          _errorBanner(_error),
          _actionButtons(onCalculate: _calculate, onReset: _reset),
          if (_result != null) ...[
            const SizedBox(height: 16),
            CalcResultPanel(
              rows: [
                (
                  _result!.primaryLabel,
                  '${CivilCalculatorEngine.formatNumber(_result!.primaryValue, decimals: _decimals)} ${_result!.unit}',
                ),
                ..._result!.secondaryRows,
              ],
              formula: _result!.formula,
              copySummary:
                  '${_result!.primaryLabel}: ${CivilCalculatorEngine.formatNumber(_result!.primaryValue, decimals: _decimals)} ${_result!.unit}',
            ),
          ],
        ],
      ),
    );
  }
}

// 2. Area Calculator (20 Shapes + Irregular Polygon + Land Plots)
class AreaCalculatorScreen extends StatefulWidget {
  const AreaCalculatorScreen({super.key, required this.persona});
  final LitePersona persona;

  @override
  State<AreaCalculatorScreen> createState() => _AreaCalculatorScreenState();
}

class _AreaCalculatorScreenState extends State<AreaCalculatorScreen> {
  AreaShape _shape = AreaShape.rectangle;
  String _inputUnit = 'm';
  String _outputUnit = 'sqft';
  int _decimals = 4;

  final Map<String, TextEditingController> _ctrls = {};
  final List<(TextEditingController x, TextEditingController y)> _polyCtrls = [
    (TextEditingController(text: '0'), TextEditingController(text: '0')),
    (TextEditingController(text: '10'), TextEditingController(text: '0')),
    (TextEditingController(text: '12'), TextEditingController(text: '8')),
    (TextEditingController(text: '2'), TextEditingController(text: '9')),
  ];

  AreaShapeResult? _result;
  String? _error;

  static const _defaults = <String, String>{
    'side': '5',
    'length': '10',
    'width': '6',
    'base': '8',
    'height': '5',
    'sideA': '6',
    'sideB': '10',
    'sideC': '8',
    'sideD': '7',
    'diagonal': '11',
    'd1': '8',
    'd2': '6',
    'radius': '3',
    'majorAxis': '6',
    'minorAxis': '4',
    'l1': '10',
    'w1': '8',
    'l2': '4',
    'w2': '3',
    'topW': '8',
    'topT': '2',
    'stemW': '2',
    'stemH': '6',
    'outerW': '10',
    'outerH': '8',
    'innerW': '4',
    'innerH': '5',
  };

  TextEditingController _ctrl(String key) => _ctrls.putIfAbsent(
    key,
    () => TextEditingController(text: _defaults[key] ?? '1'),
  );

  List<(String key, String label)> _fieldsForShape(AreaShape s) => switch (s) {
    AreaShape.square ||
    AreaShape.squareLand ||
    AreaShape.equilateralTriangle => [('side', 'Side')],
    AreaShape.rectangle ||
    AreaShape.rectangularLand => [('length', 'Length'), ('width', 'Width')],
    AreaShape.triangle ||
    AreaShape.rightTriangle => [('base', 'Base'), ('height', 'Height')],
    AreaShape.parallelogram => [
      ('base', 'Base'),
      ('height', 'Perpendicular Height'),
    ],
    AreaShape.trapezoid || AreaShape.trapezoidalLandPlot => [
      ('sideA', 'Parallel Side 1 (a)'),
      ('sideB', 'Parallel Side 2 (b)'),
      ('height', 'Perpendicular Height'),
    ],
    AreaShape.rhombus ||
    AreaShape.kite => [('d1', 'Diagonal 1'), ('d2', 'Diagonal 2')],
    AreaShape.circle ||
    AreaShape.semicircle ||
    AreaShape.quarterCircle => [('radius', 'Radius')],
    AreaShape.ellipse => [
      ('majorAxis', 'Semi-Major Axis (a)'),
      ('minorAxis', 'Semi-Minor Axis (b)'),
    ],
    AreaShape.lShape => [
      ('l1', 'Outer Length'),
      ('w1', 'Outer Width'),
      ('l2', 'Cutout Length'),
      ('w2', 'Cutout Width'),
    ],
    AreaShape.tShape => [
      ('topW', 'Flange Width'),
      ('topT', 'Flange Thickness'),
      ('stemW', 'Web Width'),
      ('stemH', 'Web Height'),
    ],
    AreaShape.uShape => [
      ('outerW', 'Outer Width'),
      ('outerH', 'Outer Height'),
      ('innerW', 'Inner Opening Width'),
      ('innerH', 'Inner Opening Depth'),
    ],
    AreaShape.triangularLandPlot => [
      ('sideA', 'Side A'),
      ('sideB', 'Side B'),
      ('sideC', 'Side C'),
    ],
    AreaShape.fourSidedPlot => [
      ('sideA', 'Side A'),
      ('sideB', 'Side B'),
      ('sideC', 'Side C'),
      ('sideD', 'Side D'),
      ('diagonal', 'Measured Diagonal (A–C)'),
    ],
    AreaShape.irregularPolygon => const [],
  };

  @override
  void initState() {
    super.initState();
    _calculate();
  }

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    for (final (x, y) in _polyCtrls) {
      x.dispose();
      y.dispose();
    }
    super.dispose();
  }

  void _calculate() {
    try {
      final inputsM = <String, double>{};
      for (final (key, label) in _fieldsForShape(_shape)) {
        final raw = double.tryParse(_ctrl(key).text.trim());
        if (raw == null) {
          throw ArgumentError('Enter a valid number for $label.');
        }
        inputsM[key] = CivilCalculatorEngine.toMetres(raw, _inputUnit);
      }

      final pts = <(double, double)>[];
      if (_shape == AreaShape.irregularPolygon) {
        for (var i = 0; i < _polyCtrls.length; i++) {
          final x = double.tryParse(_polyCtrls[i].$1.text.trim());
          final y = double.tryParse(_polyCtrls[i].$2.text.trim());
          if (x == null || y == null) {
            throw ArgumentError('Enter valid coordinates for Vertex ${i + 1}.');
          }
          pts.add((
            CivilCalculatorEngine.toMetres(x, _inputUnit),
            CivilCalculatorEngine.toMetres(y, _inputUnit),
          ));
        }
      }

      final res = CivilCalculatorEngine.calculateShapeArea(
        shape: _shape,
        inputsM: inputsM,
        polygonPointsM: pts,
      );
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

  void _reset() {
    for (final entry in _ctrls.entries) {
      entry.value.text = _defaults[entry.key] ?? '1';
    }
    setState(() {
      _inputUnit = 'm';
      _outputUnit = 'sqft';
      _decimals = 4;
    });
    _calculate();
  }

  @override
  Widget build(BuildContext context) {
    final basicShapes = AreaShape.values
        .where((s) => s.category == 'Basic Shapes')
        .toList();
    final landShapes = AreaShape.values
        .where((s) => s.category == 'Land Shapes')
        .toList();
    final fields = _fieldsForShape(_shape);

    DropdownMenuItem<AreaShape> groupHeader(String label) =>
        DropdownMenuItem<AreaShape>(
          enabled: false,
          value: null,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
              letterSpacing: 0.3,
            ),
          ),
        );

    final shapeItems = <DropdownMenuItem<AreaShape>>[
      groupHeader('Basic Shapes'),
      for (final s in basicShapes)
        DropdownMenuItem<AreaShape>(
          value: s,
          child: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Text(s.label, overflow: TextOverflow.ellipsis),
          ),
        ),
      groupHeader('Land Shapes'),
      for (final s in landShapes)
        DropdownMenuItem<AreaShape>(
          value: s,
          child: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Text(s.label, overflow: TextOverflow.ellipsis),
          ),
        ),
    ];

    return LiteScaffold(
      persona: widget.persona,
      title: 'Area Calculator',
      activeModule: LiteModule.calculators,
      showBackButton: true,
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.md),
        children: [
          const IrisPageHeader(
            eyebrow: 'Civil Calculators',
            title: 'Area Calculator',
            description:
                'Deterministic IS-style area formulas computed locally · Zero AI.',
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<AreaShape>(
            isExpanded: true,
            initialValue: _shape,
            hint: const Text('Choose an area shape'),
            decoration: const InputDecoration(
              labelText: 'Select Shape',
              hintText: 'Choose an area shape',
            ),
            items: shapeItems,
            selectedItemBuilder: (context) => [
              for (final item in shapeItems)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    item.value?.label ?? 'Choose an area shape',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) {
              if (v == null || v == _shape) return;
              setState(() {
                _shape = v;
                _error = null;
                _result = null;
              });
              _calculate();
            },
          ),
          const SizedBox(height: 14),
          ShapeDiagramBox(
            title: _shape.label,
            subtitle: _shape.category,
            painter: AreaShapePainter(shape: _shape, unit: _inputUnit),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _inputUnit,
                  decoration: const InputDecoration(labelText: 'Input Unit'),
                  items: CivilCalculatorEngine.lengthUnits
                      .map(
                        (u) => DropdownMenuItem(
                          value: u,
                          child: Text(u, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _inputUnit = v);
                      _calculate();
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _outputUnit,
                  decoration: const InputDecoration(labelText: 'Output Unit'),
                  items: CivilCalculatorEngine.unitFactors['AREA']!.keys
                      .map(
                        (u) => DropdownMenuItem(
                          value: u,
                          child: Text(u, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _outputUnit = v);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _precisionSelector(_decimals, (d) {
                  setState(() => _decimals = d);
                }),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final (key, label) in fields) ...[
            TextField(
              controller: _ctrl(key),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: '$label ($_inputUnit)'),
            ),
            const SizedBox(height: 10),
          ],
          if (_shape == AreaShape.irregularPolygon) ...[
            for (var i = 0; i < _polyCtrls.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _polyCtrls[i].$1,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'V${i + 1} X ($_inputUnit)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _polyCtrls[i].$2,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'V${i + 1} Y ($_inputUnit)',
                        ),
                      ),
                    ),
                    if (_polyCtrls.length > 3)
                      IconButton(
                        onPressed: () {
                          setState(() {
                            final removed = _polyCtrls.removeAt(i);
                            removed.$1.dispose();
                            removed.$2.dispose();
                          });
                        },
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                  ],
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () {
                  setState(() {
                    _polyCtrls.add((
                      TextEditingController(text: '0'),
                      TextEditingController(text: '0'),
                    ));
                  });
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Vertex'),
              ),
            ),
          ],
          const SizedBox(height: 6),
          _errorBanner(_error),
          _actionButtons(onCalculate: _calculate, onReset: _reset),
          if (_result != null) ...[
            const SizedBox(height: 16),
            Builder(
              builder: (_) {
                final converted = CivilCalculatorEngine.convertUnit(
                  category: 'AREA',
                  fromUnit: 'm²',
                  toUnit: _outputUnit,
                  value: _result!.areaSqm,
                );
                final rows = <(String, String)>[
                  (
                    'Area (m²)',
                    '${CivilCalculatorEngine.formatNumber(_result!.areaSqm, decimals: _decimals)} m²',
                  ),
                  (
                    'Area ($_outputUnit)',
                    '${CivilCalculatorEngine.formatNumber(converted, decimals: _decimals)} $_outputUnit',
                  ),
                  (
                    'Area (sq.ft)',
                    '${CivilCalculatorEngine.formatNumber(_result!.areaSqft, decimals: _decimals)} sq.ft',
                  ),
                  if (_result!.perimeterM != null)
                    (
                      'Perimeter',
                      '${CivilCalculatorEngine.formatNumber(CivilCalculatorEngine.fromMetres(_result!.perimeterM!, _inputUnit), decimals: _decimals)} $_inputUnit',
                    ),
                  if (_result!.diagonalM != null)
                    (
                      'Diagonal / Span',
                      '${CivilCalculatorEngine.formatNumber(CivilCalculatorEngine.fromMetres(_result!.diagonalM!, _inputUnit), decimals: _decimals)} $_inputUnit',
                    ),
                ];
                return CalcResultPanel(
                  rows: rows,
                  formula: _result!.formula,
                  copySummary:
                      '${_shape.label}: ${CivilCalculatorEngine.formatNumber(_result!.areaSqm, decimals: _decimals)} m² (${CivilCalculatorEngine.formatNumber(converted, decimals: _decimals)} $_outputUnit)',
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

// 3. Volume Calculator (15 3D Shapes)
class VolumeCalculatorScreen extends StatefulWidget {
  const VolumeCalculatorScreen({super.key, required this.persona});
  final LitePersona persona;

  @override
  State<VolumeCalculatorScreen> createState() => _VolumeCalculatorScreenState();
}

class _VolumeCalculatorScreenState extends State<VolumeCalculatorScreen> {
  VolumeShape _shape = VolumeShape.cuboid;
  String _inputUnit = 'm';
  String _outputUnit = 'cft';
  int _decimals = 4;
  final Map<String, TextEditingController> _ctrls = {};
  VolumeShapeResult? _result;
  String? _error;

  static const _defaults = <String, String>{
    'side': '3',
    'length': '5',
    'width': '4',
    'height': '3',
    'radius': '2',
    'outerRadius': '3',
    'innerRadius': '2',
    'bottomRadius': '3',
    'topRadius': '1.5',
    'base': '4',
    'triHeight': '3',
    'baseLength': '4',
    'baseWidth': '4',
    'bottomArea': '16',
    'topArea': '4',
    'w1': '2',
    'd1': '1.5',
    'w2': '3',
    'd2': '2',
    'l1': '4',
    'h1': '0.5',
    'l2': '2',
    'h2': '1.2',
  };

  TextEditingController _ctrl(String key) => _ctrls.putIfAbsent(
    key,
    () => TextEditingController(text: _defaults[key] ?? '1'),
  );

  List<(String key, String label, bool isArea)> _fieldsForShape(
    VolumeShape s,
  ) => switch (s) {
    VolumeShape.cube => [('side', 'Side', false)],
    VolumeShape.cuboid || VolumeShape.rectangularPrism => [
      ('length', 'Length', false),
      ('width', 'Width', false),
      ('height', 'Height', false),
    ],
    VolumeShape.squarePrism => [
      ('side', 'Base Side', false),
      ('height', 'Height', false),
    ],
    VolumeShape.triangularPrism => [
      ('base', 'Triangle Base', false),
      ('triHeight', 'Triangle Height', false),
      ('length', 'Prism Length', false),
    ],
    VolumeShape.cylinder || VolumeShape.cone => [
      ('radius', 'Radius', false),
      ('height', 'Height', false),
    ],
    VolumeShape.hollowCylinder => [
      ('outerRadius', 'Outer Radius (R)', false),
      ('innerRadius', 'Inner Radius (r)', false),
      ('height', 'Height', false),
    ],
    VolumeShape.frustumCone => [
      ('bottomRadius', 'Bottom Radius (R)', false),
      ('topRadius', 'Top Radius (r)', false),
      ('height', 'Height', false),
    ],
    VolumeShape.sphere ||
    VolumeShape.hemisphere => [('radius', 'Radius', false)],
    VolumeShape.pyramid => [
      ('baseLength', 'Base Length', false),
      ('baseWidth', 'Base Width', false),
      ('height', 'Height', false),
    ],
    VolumeShape.frustumPyramid => [
      ('bottomArea', 'Bottom Area (A₁ in m²)', true),
      ('topArea', 'Top Area (A₂ in m²)', true),
      ('height', 'Height', false),
    ],
    VolumeShape.irregularExcavation => [
      ('w1', 'Section 1 Width', false),
      ('d1', 'Section 1 Depth', false),
      ('w2', 'Section 2 Width', false),
      ('d2', 'Section 2 Depth', false),
      ('length', 'Trench Length', false),
    ],
    VolumeShape.combinedConcreteVolume => [
      ('l1', 'Part 1 Length', false),
      ('w1', 'Part 1 Width', false),
      ('h1', 'Part 1 Depth', false),
      ('l2', 'Part 2 Length', false),
      ('w2', 'Part 2 Width', false),
      ('h2', 'Part 2 Depth', false),
    ],
  };

  @override
  void initState() {
    super.initState();
    _calculate();
  }

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _calculate() {
    try {
      final inputsM = <String, double>{};
      for (final (key, label, isArea) in _fieldsForShape(_shape)) {
        final raw = double.tryParse(_ctrl(key).text.trim());
        if (raw == null) {
          throw ArgumentError('Enter a valid number for $label.');
        }
        inputsM[key] = isArea
            ? raw
            : CivilCalculatorEngine.toMetres(raw, _inputUnit);
      }
      final res = CivilCalculatorEngine.calculateShapeVolume(
        shape: _shape,
        inputsM: inputsM,
      );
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

  void _reset() {
    for (final e in _ctrls.entries) {
      e.value.text = _defaults[e.key] ?? '1';
    }
    setState(() {
      _inputUnit = 'm';
      _outputUnit = 'cft';
      _decimals = 4;
    });
    _calculate();
  }

  @override
  Widget build(BuildContext context) {
    final fields = _fieldsForShape(_shape);
    return LiteScaffold(
      persona: widget.persona,
      title: 'Volume Calculator',
      activeModule: LiteModule.calculators,
      showBackButton: true,
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.md),
        children: [
          const IrisPageHeader(
            eyebrow: 'Civil Calculators',
            title: 'Volume Calculator',
            description:
                'Deterministic volume formulas for common civil shapes · Zero AI.',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in VolumeShape.values)
                ChoiceChip(
                  label: Text(s.label),
                  selected: _shape == s,
                  onSelected: (_) {
                    setState(() => _shape = s);
                    _calculate();
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          ShapeDiagramBox(
            title: _shape.label,
            subtitle: _shape.category,
            painter: VolumeShapePainter(shape: _shape, unit: _inputUnit),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _inputUnit,
                  decoration: const InputDecoration(labelText: 'Input Unit'),
                  items: CivilCalculatorEngine.lengthUnits
                      .map(
                        (u) => DropdownMenuItem(
                          value: u,
                          child: Text(u, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _inputUnit = v);
                      _calculate();
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _outputUnit,
                  decoration: const InputDecoration(labelText: 'Output Unit'),
                  items: CivilCalculatorEngine.unitFactors['VOLUME']!.keys
                      .map(
                        (u) => DropdownMenuItem(
                          value: u,
                          child: Text(u, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _outputUnit = v);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _precisionSelector(_decimals, (d) {
                  setState(() => _decimals = d);
                }),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final (key, label, isArea) in fields) ...[
            TextField(
              controller: _ctrl(key),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: isArea ? label : '$label ($_inputUnit)',
              ),
            ),
            const SizedBox(height: 10),
          ],
          _errorBanner(_error),
          _actionButtons(onCalculate: _calculate, onReset: _reset),
          if (_result != null) ...[
            const SizedBox(height: 16),
            Builder(
              builder: (_) {
                final converted = CivilCalculatorEngine.convertUnit(
                  category: 'VOLUME',
                  fromUnit: 'm³',
                  toUnit: _outputUnit,
                  value: _result!.volumeCum,
                );
                final rows = <(String, String)>[
                  (
                    'Volume (m³)',
                    '${CivilCalculatorEngine.formatNumber(_result!.volumeCum, decimals: _decimals)} m³',
                  ),
                  (
                    'Volume ($_outputUnit)',
                    '${CivilCalculatorEngine.formatNumber(converted, decimals: _decimals)} $_outputUnit',
                  ),
                  (
                    'Volume (cft)',
                    '${CivilCalculatorEngine.formatNumber(_result!.volumeCft, decimals: _decimals)} cft',
                  ),
                  if (_result!.spaceDiagonalM != null)
                    (
                      'Space Diagonal',
                      '${CivilCalculatorEngine.formatNumber(CivilCalculatorEngine.fromMetres(_result!.spaceDiagonalM!, _inputUnit), decimals: _decimals)} $_inputUnit',
                    ),
                ];
                return CalcResultPanel(
                  rows: rows,
                  formula: _result!.formula,
                  copySummary:
                      '${_shape.label}: ${CivilCalculatorEngine.formatNumber(_result!.volumeCum, decimals: _decimals)} m³ (${CivilCalculatorEngine.formatNumber(converted, decimals: _decimals)} $_outputUnit)',
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

// 4. Concrete & Construction Calculator
class ConcreteConstructionScreen extends StatefulWidget {
  const ConcreteConstructionScreen({super.key, required this.persona});
  final LitePersona persona;

  @override
  State<ConcreteConstructionScreen> createState() =>
      _ConcreteConstructionScreenState();
}

class _ConcreteConstructionScreenState
    extends State<ConcreteConstructionScreen> {
  ConstructionElement _element = ConstructionElement.slab;
  String _unit = 'm';
  String _grade = 'M20';
  final _dryFactorCtrl = TextEditingController(text: '1.54');
  final _wcCtrl = TextEditingController(text: '0.50');
  final _qtyCtrl = TextEditingController(text: '1');
  final Map<String, TextEditingController> _ctrls = {};
  ConstructionConcreteResult? _result;
  String? _error;

  static const _defaults = <String, String>{
    'length': '5',
    'width': '4',
    'thickness': '0.15',
    'breadth': '0.23',
    'depth': '0.45',
    'height': '3.0',
    'radius': '1.0',
    'bottomWidth': '1.2',
    'topWidth': '2.0',
    'volume': '10',
  };

  TextEditingController _ctrl(String key) => _ctrls.putIfAbsent(
    key,
    () => TextEditingController(text: _defaults[key] ?? '1'),
  );

  List<(String key, String label)> _fieldsFor(ConstructionElement el) =>
      switch (el) {
        ConstructionElement.slab => [
          ('length', 'Length'),
          ('width', 'Width'),
          ('thickness', 'Thickness'),
        ],
        ConstructionElement.beam => [
          ('breadth', 'Breadth'),
          ('depth', 'Depth'),
          ('length', 'Length'),
        ],
        ConstructionElement.column => [
          ('width', 'Width'),
          ('depth', 'Depth'),
          ('height', 'Height'),
        ],
        ConstructionElement.rectangularFooting => [
          ('length', 'Length'),
          ('width', 'Width'),
          ('thickness', 'Thickness'),
        ],
        ConstructionElement.circularFooting => [
          ('radius', 'Radius'),
          ('thickness', 'Thickness'),
        ],
        ConstructionElement.trapezoidalExcavation => [
          ('bottomWidth', 'Bottom Width'),
          ('topWidth', 'Top Width'),
          ('depth', 'Depth'),
          ('length', 'Length'),
        ],
        ConstructionElement.directVolume => [('volume', 'Wet Volume (m³)')],
      };

  @override
  void initState() {
    super.initState();
    _calculate();
  }

  @override
  void dispose() {
    _dryFactorCtrl.dispose();
    _wcCtrl.dispose();
    _qtyCtrl.dispose();
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _calculate() {
    try {
      final qty = int.tryParse(_qtyCtrl.text.trim());
      final dry = double.tryParse(_dryFactorCtrl.text.trim());
      final wc = double.tryParse(_wcCtrl.text.trim());
      if (qty == null || dry == null || wc == null) {
        throw ArgumentError(
          'Enter valid numeric quantity, dry factor, and W/C ratio.',
        );
      }
      final inputsM = <String, double>{};
      for (final (key, label) in _fieldsFor(_element)) {
        final raw = double.tryParse(_ctrl(key).text.trim());
        if (raw == null) {
          throw ArgumentError('Enter a valid number for $label.');
        }
        inputsM[key] = _element == ConstructionElement.directVolume
            ? raw
            : CivilCalculatorEngine.toMetres(raw, _unit);
      }
      final res = CivilCalculatorEngine.calculateConstructionConcrete(
        element: _element,
        inputsM: inputsM,
        grade: _grade,
        dryFactor: dry,
        waterCementRatio: wc,
        quantity: qty,
      );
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

  void _reset() {
    for (final e in _ctrls.entries) {
      e.value.text = _defaults[e.key] ?? '1';
    }
    _dryFactorCtrl.text = '1.54';
    _wcCtrl.text = '0.50';
    _qtyCtrl.text = '1';
    setState(() {
      _unit = 'm';
      _grade = 'M20';
    });
    _calculate();
  }

  @override
  Widget build(BuildContext context) {
    final fields = _fieldsFor(_element);
    return LiteScaffold(
      persona: widget.persona,
      title: 'Concrete & Construction',
      activeModule: LiteModule.calculators,
      showBackButton: true,
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.md),
        children: [
          const IrisPageHeader(
            eyebrow: 'Civil Calculators',
            title: 'Concrete & Construction',
            description:
                'Mix quantities and concrete element math · Zero AI credits.',
          ),
          const SizedBox(height: 12),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final el in ConstructionElement.values)
                ChoiceChip(
                  label: Text(el.label),
                  selected: _element == el,
                  onSelected: (_) {
                    setState(() => _element = el);
                    _calculate();
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (_element != ConstructionElement.directVolume) ...[
                Expanded(
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _unit,
                    decoration: const InputDecoration(
                      labelText: 'Dimension Unit',
                    ),
                    items: CivilCalculatorEngine.lengthUnits
                        .map(
                          (u) => DropdownMenuItem(
                            value: u,
                            child: Text(u, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() => _unit = v);
                        _calculate();
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _grade,
                  decoration: const InputDecoration(
                    labelText: 'Mix Grade (IS 456)',
                  ),
                  items: CivilCalculatorEngine.concreteGrades.keys
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _grade = v);
                      _calculate();
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Count (Nos.)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _dryFactorCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Dry Volume Factor',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _wcCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Water-Cement (w/c)',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final (key, label) in fields) ...[
            TextField(
              controller: _ctrl(key),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: _element == ConstructionElement.directVolume
                    ? label
                    : '$label ($_unit)',
              ),
            ),
            const SizedBox(height: 10),
          ],
          _errorBanner(_error),
          _actionButtons(onCalculate: _calculate, onReset: _reset),
          if (_result != null) ...[
            const SizedBox(height: 16),
            CalcResultPanel(
              rows: [
                (
                  'Wet Concrete Volume',
                  '${CivilCalculatorEngine.formatNumber(_result!.wetVolumeCum)} m³ (${CivilCalculatorEngine.formatNumber(_result!.wetVolumeCft, decimals: 2)} cft)',
                ),
                (
                  'Dry Concrete Volume',
                  '${CivilCalculatorEngine.formatNumber(_result!.mix.dryVolumeCum)} m³',
                ),
                ('Cement (50 kg bags)', '${_result!.mix.cementBags} bags'),
                (
                  'Sand (Fine Agg.)',
                  '${CivilCalculatorEngine.formatNumber(_result!.mix.sandCum)} m³ (${CivilCalculatorEngine.formatNumber(_result!.mix.sandCft, decimals: 2)} cft)',
                ),
                (
                  'Coarse Aggregate',
                  '${CivilCalculatorEngine.formatNumber(_result!.mix.aggregateCum)} m³',
                ),
                (
                  'Estimated Water',
                  '${CivilCalculatorEngine.formatNumber(_result!.mix.waterLitres, decimals: 1)} litres',
                ),
              ],
              formula: _result!.formula,
              assumptions:
                  'Assumptions: Grade ${_result!.grade} ${CivilCalculatorEngine.concreteGrades[_result!.grade]}, Dry factor = ${_result!.dryFactor}×, 1 cement bag = 0.0347 m³ (50 kg), w/c = ${_result!.waterCementRatio}.',
              copySummary:
                  '${_result!.element.label} ($_grade): Wet ${CivilCalculatorEngine.formatNumber(_result!.wetVolumeCum)} m³, ${_result!.mix.cementBags} bags cement',
            ),
          ],
        ],
      ),
    );
  }
}

// 5. Weight & Material Calculator (Rebar IS 1786 + Tiles)
class WeightMaterialScreen extends StatefulWidget {
  const WeightMaterialScreen({super.key, required this.persona});
  final LitePersona persona;

  @override
  State<WeightMaterialScreen> createState() => _WeightMaterialScreenState();
}

class _WeightMaterialScreenState extends State<WeightMaterialScreen> {
  int _mode = 0; // 0 = Rebar, 1 = Tiles
  int _diaMm = 16;
  final _lenCtrl = TextEditingController(text: '12');
  final _qtyCtrl = TextEditingController(text: '20');
  final _wastageCtrl = TextEditingController(text: '5');

  final _roomL = TextEditingController(text: '5');
  final _roomW = TextEditingController(text: '4');
  final _tileL = TextEditingController(text: '600');
  final _tileW = TextEditingController(text: '600');
  final _perBox = TextEditingController(text: '4');
  final _tileWaste = TextEditingController(text: '10');

  RebarResult? _rebarRes;
  AreaVolumeTilesResult? _tileRes;
  String? _error;

  @override
  void initState() {
    super.initState();
    _calculate();
  }

  @override
  void dispose() {
    _lenCtrl.dispose();
    _qtyCtrl.dispose();
    _wastageCtrl.dispose();
    _roomL.dispose();
    _roomW.dispose();
    _tileL.dispose();
    _tileW.dispose();
    _perBox.dispose();
    _tileWaste.dispose();
    super.dispose();
  }

  void _calculate() {
    try {
      if (_mode == 0) {
        final len = double.tryParse(_lenCtrl.text.trim());
        final qty = int.tryParse(_qtyCtrl.text.trim());
        final waste = double.tryParse(_wastageCtrl.text.trim());
        if (len == null || qty == null || waste == null) {
          throw ArgumentError(
            'Enter valid numeric rebar length, quantity, and wastage.',
          );
        }
        final res = CivilCalculatorEngine.calculateRebar(
          diameterMm: _diaMm.toDouble(),
          lengthM: len,
          quantity: qty,
          wastagePct: waste,
        );
        setState(() {
          _rebarRes = res;
          _error = null;
        });
      } else {
        final rl = double.tryParse(_roomL.text.trim());
        final rw = double.tryParse(_roomW.text.trim());
        final tl = double.tryParse(_tileL.text.trim());
        final tw = double.tryParse(_tileW.text.trim());
        final pb = int.tryParse(_perBox.text.trim());
        final twPct = double.tryParse(_tileWaste.text.trim());
        if (rl == null ||
            rw == null ||
            tl == null ||
            tw == null ||
            pb == null ||
            twPct == null) {
          throw ArgumentError('Enter valid numeric room and tile dimensions.');
        }
        final res = CivilCalculatorEngine.calculateAreaVolumeTiles(
          mode: 'TILES',
          lengthM: rl,
          widthM: rw,
          tileLengthMm: tl,
          tileWidthMm: tw,
          tilesPerBox: pb,
          wastagePct: twPct,
        );
        setState(() {
          _tileRes = res;
          _error = null;
        });
      }
    } on ArgumentError catch (e) {
      setState(() => _error = '${e.message}');
    }
  }

  void _reset() {
    _lenCtrl.text = '12';
    _qtyCtrl.text = '20';
    _wastageCtrl.text = '5';
    _roomL.text = '5';
    _roomW.text = '4';
    _tileL.text = '600';
    _tileW.text = '600';
    _perBox.text = '4';
    _tileWaste.text = '10';
    setState(() => _diaMm = 16);
    _calculate();
  }

  @override
  Widget build(BuildContext context) {
    return LiteScaffold(
      persona: widget.persona,
      title: 'Weight & Material',
      activeModule: LiteModule.calculators,
      showBackButton: true,
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.md),
        children: [
          const IrisPageHeader(
            eyebrow: 'Civil Calculators',
            title: 'Weight & Material',
            description:
                'Rebar weight and tiling estimators with IS formulas · Zero AI.',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Rebar Steel (IS 1786)'),
                selected: _mode == 0,
                onSelected: (_) {
                  setState(() => _mode = 0);
                  _calculate();
                },
              ),
              ChoiceChip(
                label: const Text('Tiles & Boxes'),
                selected: _mode == 1,
                onSelected: (_) {
                  setState(() => _mode = 1);
                  _calculate();
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_mode == 0) ...[
            DropdownButtonFormField<int>(
              isExpanded: true,
              initialValue: _diaMm,
              decoration: const InputDecoration(labelText: 'Bar Diameter (mm)'),
              items: CivilCalculatorEngine.rebarDiametersMm
                  .map((d) => DropdownMenuItem(value: d, child: Text('$d mm')))
                  .toList(),
              onChanged: (v) {
                if (v != null) {
                  setState(() => _diaMm = v);
                  _calculate();
                }
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _lenCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Bar Length (m)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _qtyCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Quantity (bars)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _wastageCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Wastage (%)'),
            ),
          ] else ...[
            TextField(
              controller: _roomL,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Room Length (m)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _roomW,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Room Width (m)'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tileL,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Tile Length (mm)',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _tileW,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Tile Width (mm)',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _perBox,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Tiles per Box',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _tileWaste,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Wastage (%)'),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          _errorBanner(_error),
          _actionButtons(onCalculate: _calculate, onReset: _reset),
          if (_mode == 0 && _rebarRes != null) ...[
            const SizedBox(height: 16),
            CalcResultPanel(
              rows: [
                (
                  'Unit Weight',
                  '${_rebarRes!.unitWeightKgPerM.toStringAsFixed(4)} kg/m',
                ),
                (
                  'Net Weight',
                  '${_rebarRes!.netWeightKg.toStringAsFixed(2)} kg',
                ),
                (
                  'Gross Weight (incl. wastage)',
                  '${_rebarRes!.grossWeightKg.toStringAsFixed(2)} kg',
                ),
                (
                  'Metric Tonnes (MT)',
                  '${(_rebarRes!.grossWeightKg / 1000.0).toStringAsFixed(4)} MT',
                ),
                ('12m Standard Bars', '${_rebarRes!.bars12m} bars'),
              ],
              formula: 'Weight (kg) = (d² / 162.2) × L × Qty × (1 + Wastage%)',
              copySummary:
                  'Rebar $_diaMm mm: ${_rebarRes!.grossWeightKg.toStringAsFixed(2)} kg (${_rebarRes!.bars12m} × 12m bars)',
            ),
          ],
          if (_mode == 1 && _tileRes != null) ...[
            const SizedBox(height: 16),
            CalcResultPanel(
              rows: [
                (
                  'Floor Area',
                  '${_tileRes!.areaSqm.toStringAsFixed(2)} m² (${_tileRes!.areaSqft.toStringAsFixed(2)} sq.ft)',
                ),
                (
                  'Total Tiles (incl. wastage)',
                  '${_tileRes!.grossTiles} tiles',
                ),
                ('Boxes Required', '${_tileRes!.boxesNeeded} boxes'),
              ],
              formula: 'Tiles = ⌈(Floor Area / Tile Area) × (1 + Wastage%)⌉',
              copySummary:
                  'Tiles: ${_tileRes!.grossTiles} tiles, ${_tileRes!.boxesNeeded} boxes',
            ),
          ],
        ],
      ),
    );
  }
}

// 6. Indian Civil Unit Converter
class IndianUnitConverterScreen extends StatefulWidget {
  const IndianUnitConverterScreen({super.key, required this.persona});
  final LitePersona persona;

  @override
  State<IndianUnitConverterScreen> createState() =>
      _IndianUnitConverterScreenState();
}

class _IndianUnitConverterScreenState extends State<IndianUnitConverterScreen> {
  String _category = 'AREA';
  String _fromUnit = 'acre';
  String _toUnit = 'cent';
  int _decimals = 4;
  final _valCtrl = TextEditingController(text: '1');
  UnitConversionResult? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    _calculate();
  }

  @override
  void dispose() {
    _valCtrl.dispose();
    super.dispose();
  }

  void _selectCategory(String cat) {
    final keys = CivilCalculatorEngine.unitFactors[cat]!.keys.toList();
    setState(() {
      _category = cat;
      _fromUnit = keys.first;
      _toUnit = keys.length > 1 ? keys[1] : keys.first;
    });
    _calculate();
  }

  void _calculate() {
    final val = double.tryParse(_valCtrl.text.trim());
    if (val == null) {
      setState(() {
        _error = 'Enter a valid numeric value.';
        _result = null;
      });
      return;
    }
    try {
      final res = CivilCalculatorEngine.convertUnitDetailed(
        category: _category,
        fromUnit: _fromUnit,
        toUnit: _toUnit,
        value: val,
      );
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

  void _reset() {
    _valCtrl.text = '1';
    setState(() {
      _category = 'AREA';
      _fromUnit = 'acre';
      _toUnit = 'cent';
      _decimals = 4;
    });
    _calculate();
  }

  @override
  Widget build(BuildContext context) {
    final units = CivilCalculatorEngine.unitFactors[_category]!.keys.toList();
    return LiteScaffold(
      persona: widget.persona,
      title: 'Indian Civil Unit Converter',
      activeModule: LiteModule.calculators,
      showBackButton: true,
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.md),
        children: [
          const IrisPageHeader(
            eyebrow: 'Civil Calculators',
            title: 'Indian Civil Unit Converter',
            description:
                'Convert area, volume, length, and weight units used on Indian sites.',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final cat in CivilCalculatorEngine.unitFactors.keys)
                ChoiceChip(
                  label: Text(cat),
                  selected: _category == cat,
                  onSelected: (_) => _selectCategory(cat),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _valCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Input Value',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: _precisionSelector(_decimals, (d) {
                  setState(() => _decimals = d);
                }),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final fromField = DropdownButtonFormField<String>(
                isExpanded: true,
                isDense: true,
                initialValue: _fromUnit,
                decoration: const InputDecoration(
                  labelText: 'From Unit',
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 12,
                  ),
                ),
                items: units
                    .map(
                      (u) => DropdownMenuItem(
                        value: u,
                        child: Text(u, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _fromUnit = v);
                    _calculate();
                  }
                },
              );
              final toField = DropdownButtonFormField<String>(
                isExpanded: true,
                isDense: true,
                initialValue: _toUnit,
                decoration: const InputDecoration(
                  labelText: 'To Unit',
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 12,
                  ),
                ),
                items: units
                    .map(
                      (u) => DropdownMenuItem(
                        value: u,
                        child: Text(u, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _toUnit = v);
                    _calculate();
                  }
                },
              );
              final swapBtn = IconButton(
                tooltip: 'Swap units',
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                padding: EdgeInsets.zero,
                onPressed: () {
                  setState(() {
                    final t = _fromUnit;
                    _fromUnit = _toUnit;
                    _toUnit = t;
                  });
                  _calculate();
                },
                icon: const Icon(Icons.swap_horiz_rounded),
              );
              if (constraints.maxWidth < 340) {
                return Column(
                  children: [
                    fromField,
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              final t = _fromUnit;
                              _fromUnit = _toUnit;
                              _toUnit = t;
                            });
                            _calculate();
                          },
                          icon: const Icon(Icons.swap_vert_rounded, size: 18),
                          label: const Text('Swap Units'),
                        ),
                      ],
                    ),
                    toField,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: fromField),
                  swapBtn,
                  Expanded(child: toField),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          _errorBanner(_error),
          _actionButtons(onCalculate: _calculate, onReset: _reset),
          if (_result != null) ...[
            const SizedBox(height: 16),
            CalcResultPanel(
              rows: [
                (
                  'Input',
                  '${CivilCalculatorEngine.formatNumber(_result!.inputValue, decimals: _decimals)} ${_result!.fromUnit}',
                ),
                (
                  'Converted Result',
                  '${CivilCalculatorEngine.formatNumber(_result!.convertedValue, decimals: _decimals)} ${_result!.toUnit}',
                ),
              ],
              formula: _result!.formula,
              assumptions: _category == 'AREA'
                  ? 'Indian Land Standards: 1 cent = 435.6 sq.ft · 1 ground = 2,400 sq.ft · 1 gunta = 1,089 sq.ft · 1 acre = 43,560 sq.ft (100 cents) · 1 hectare = 10,000 m².'
                  : _category == 'WEIGHT'
                  ? 'Mass units only (mg, g, kg, quintal, MT, lb). Do not confuse mass (kg) with force (kN).'
                  : null,
              copySummary:
                  '${CivilCalculatorEngine.formatNumber(_result!.inputValue, decimals: _decimals)} ${_result!.fromUnit} = ${CivilCalculatorEngine.formatNumber(_result!.convertedValue, decimals: _decimals)} ${_result!.toUnit}',
            ),
          ],
        ],
      ),
    );
  }
}
