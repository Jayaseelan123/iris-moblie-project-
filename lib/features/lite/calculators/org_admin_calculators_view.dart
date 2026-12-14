import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import 'civil_calculator_engine.dart';

class OrgAdminCalculatorsView extends StatelessWidget {
  const OrgAdminCalculatorsView({super.key, required this.persona});

  final LitePersona persona;

  @override
  Widget build(BuildContext context) {
    return LiteScaffold(
      persona: persona,
      title: 'Civil Calculators',
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.all(AppTokens.md),
          children: const [
            Text(
              'Deterministic Pure Math · Zero AI',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
                letterSpacing: 0.4,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Civil Engineering Calculators',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Instant IS-standard formulas computed locally on-device with zero credits or latency.',
              style: AppTokens.caption,
            ),
            SizedBox(height: 16),
            _RebarSectionCard(),
            SizedBox(height: 14),
            _ConcreteMixSectionCard(),
            SizedBox(height: 14),
            _AreaVolumeTilesSectionCard(),
            SizedBox(height: 14),
            _DiagonalSectionCard(),
            SizedBox(height: 14),
            _UnitConverterSectionCard(),
          ],
        ),
      ),
    );
  }
}

class _CalcSectionShell extends StatelessWidget {
  const _CalcSectionShell({
    required this.title,
    required this.subtitle,
    this.badge,
    required this.child,
  });

  final String title;
  final String subtitle;
  final String? badge;
  final Widget child;

  @override
  Widget build(BuildContext context) {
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTokens.h2),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppTokens.caption),
                  ],
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badge!,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _ResultBox extends StatelessWidget {
  const _ResultBox({required this.rows});

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    rows[i].$1,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    rows[i].$2,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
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

// 1. Rebar Weight Calculator
class _RebarSectionCard extends StatefulWidget {
  const _RebarSectionCard();

  @override
  State<_RebarSectionCard> createState() => _RebarSectionCardState();
}

class _RebarSectionCardState extends State<_RebarSectionCard> {
  int _diameterMm = 16;
  final _lenCtrl = TextEditingController(text: '12');
  final _qtyCtrl = TextEditingController(text: '20');
  final _wastageCtrl = TextEditingController(text: '5');

  @override
  void dispose() {
    _lenCtrl.dispose();
    _qtyCtrl.dispose();
    _wastageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final len = double.tryParse(_lenCtrl.text.trim());
    final qty = int.tryParse(_qtyCtrl.text.trim());
    final wast = double.tryParse(_wastageCtrl.text.trim());

    String? error;
    RebarResult? result;
    if (len == null || len <= 0) {
      error = 'Enter a valid positive Bar Length (m).';
    } else if (qty == null || qty <= 0) {
      error = 'Enter a valid positive integer Quantity (bars).';
    } else if (wast == null || wast < 0 || wast > 100) {
      error = 'Wastage (%) must be between 0 and 100.';
    } else {
      result = CivilCalculatorEngine.calculateRebar(
        diameterMm: _diameterMm.toDouble(),
        lengthM: len,
        quantity: qty,
        wastagePct: wast,
      );
    }

    return _CalcSectionShell(
      title: '1. Rebar Weight Calculator',
      subtitle: 'Weight (kg) = (d² / 162.2) × L × qty',
      badge: 'IS 1786',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _diameterMm,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Diameter (mm)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    for (final d in CivilCalculatorEngine.rebarDiametersMm)
                      DropdownMenuItem(value: d, child: Text('$d mm')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _diameterMm = v);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _wastageCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Wastage (%)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _lenCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Bar Length (m)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _qtyCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Quantity (bars)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (error != null)
            Text(
              error,
              style: const TextStyle(color: AppColors.danger, fontSize: 12),
            )
          else if (result != null)
            _ResultBox(
              rows: [
                (
                  'Unit Weight',
                  '${result.unitWeightKgPerM.toStringAsFixed(4)} kg/m',
                ),
                (
                  'Gross Weight',
                  '${result.grossWeightKg.toStringAsFixed(2)} kg',
                ),
                ('12m Bars', '${result.bars12m} bars'),
              ],
            ),
        ],
      ),
    );
  }
}

// 2. Concrete & Mortar Mix
class _ConcreteMixSectionCard extends StatefulWidget {
  const _ConcreteMixSectionCard();

  @override
  State<_ConcreteMixSectionCard> createState() =>
      _ConcreteMixSectionCardState();
}

class _ConcreteMixSectionCardState extends State<_ConcreteMixSectionCard> {
  bool _isConcrete = true;
  String _gradeOrRatio = 'M20';
  final _volCtrl = TextEditingController(text: '10');

  @override
  void dispose() {
    _volCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final options = _isConcrete
        ? CivilCalculatorEngine.concreteGrades.keys.toList()
        : CivilCalculatorEngine.mortarRatios.keys.toList();
    if (!options.contains(_gradeOrRatio)) {
      _gradeOrRatio = options.first;
    }

    final vol = double.tryParse(_volCtrl.text.trim());
    String? error;
    MixResult? result;
    if (vol == null || vol <= 0) {
      error = 'Enter a valid positive Wet Volume (m³).';
    } else {
      result = CivilCalculatorEngine.calculateMix(
        isConcrete: _isConcrete,
        gradeOrRatio: _gradeOrRatio,
        wetVolumeCum: vol,
      );
    }

    return _CalcSectionShell(
      title: '2. Concrete & Mortar Mix',
      subtitle: '1.54× concrete / 1.33× mortar dry volume factor',
      badge: 'IS 456',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Concrete (1.54×)'),
                selected: _isConcrete,
                onSelected: (_) => setState(() {
                  _isConcrete = true;
                  _gradeOrRatio = 'M20';
                }),
              ),
              ChoiceChip(
                label: const Text('Mortar (1.33×)'),
                selected: !_isConcrete,
                onSelected: (_) => setState(() {
                  _isConcrete = false;
                  _gradeOrRatio = '1:4';
                }),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _volCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Wet Volume (m³)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _gradeOrRatio,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Grade / Ratio',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    for (final k in options)
                      DropdownMenuItem(value: k, child: Text(k)),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _gradeOrRatio = v);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (error != null)
            Text(
              error,
              style: const TextStyle(color: AppColors.danger, fontSize: 12),
            )
          else if (result != null)
            _ResultBox(
              rows: [
                ('Cement (50kg)', '${result.cementBags} bags'),
                (
                  'Sand',
                  '${result.sandCum.toStringAsFixed(2)} m³ (${result.sandCft.toStringAsFixed(2)} cft)',
                ),
                if (_isConcrete)
                  ('Aggregate', '${result.aggregateCum.toStringAsFixed(2)} m³')
                else
                  ('Aggregate', '0.00 m³ (Mortar)'),
              ],
            ),
        ],
      ),
    );
  }
}

// 3. Area, Volume & Tiles
class _AreaVolumeTilesSectionCard extends StatefulWidget {
  const _AreaVolumeTilesSectionCard();

  @override
  State<_AreaVolumeTilesSectionCard> createState() =>
      _AreaVolumeTilesSectionCardState();
}

class _AreaVolumeTilesSectionCardState
    extends State<_AreaVolumeTilesSectionCard> {
  String _mode = 'AREA';
  final _lenCtrl = TextEditingController(text: '5');
  final _widCtrl = TextEditingController(text: '4');
  final _depthCtrl = TextEditingController(text: '1.5');
  final _tileLCtrl = TextEditingController(text: '600');
  final _tileWCtrl = TextEditingController(text: '600');
  final _perBoxCtrl = TextEditingController(text: '4');
  final _wastageCtrl = TextEditingController(text: '10');

  @override
  void dispose() {
    _lenCtrl.dispose();
    _widCtrl.dispose();
    _depthCtrl.dispose();
    _tileLCtrl.dispose();
    _tileWCtrl.dispose();
    _perBoxCtrl.dispose();
    _wastageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final len = double.tryParse(_lenCtrl.text.trim());
    final wid = double.tryParse(_widCtrl.text.trim());
    final depth = double.tryParse(_depthCtrl.text.trim());
    final tileL = double.tryParse(_tileLCtrl.text.trim());
    final tileW = double.tryParse(_tileWCtrl.text.trim());
    final perBox = int.tryParse(_perBoxCtrl.text.trim());
    final wast = double.tryParse(_wastageCtrl.text.trim());

    String? error;
    AreaVolumeTilesResult? result;
    if (len == null || len <= 0 || wid == null || wid <= 0) {
      error = 'Enter valid positive Length (m) and Width (m).';
    } else if (_mode == 'VOLUME' && (depth == null || depth <= 0)) {
      error = 'Enter a valid positive Depth / Height (m).';
    } else if (_mode == 'TILES' &&
        (tileL == null ||
            tileL <= 0 ||
            tileW == null ||
            tileW <= 0 ||
            perBox == null ||
            perBox <= 0 ||
            wast == null ||
            wast < 0 ||
            wast > 100)) {
      error = 'Enter valid tile dimensions, tiles/box, and wastage (0–100%).';
    } else {
      result = CivilCalculatorEngine.calculateAreaVolumeTiles(
        mode: _mode,
        lengthM: len,
        widthM: wid,
        depthM: depth,
        tileLengthMm: tileL,
        tileWidthMm: tileW,
        tilesPerBox: perBox,
        wastagePct: wast ?? 0,
      );
    }

    return _CalcSectionShell(
      title: '3. Area, Volume & Tiles',
      subtitle: 'Floor area, excavation volume, or tile boxes with wastage',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in const ['AREA', 'VOLUME', 'TILES'])
                ChoiceChip(
                  label: Text(m),
                  selected: _mode == m,
                  onSelected: (_) => setState(() => _mode = m),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _lenCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Length (m)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _widCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Width (m)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          if (_mode == 'VOLUME') ...[
            const SizedBox(height: 10),
            TextField(
              controller: _depthCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Depth / Height (m)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
          if (_mode == 'TILES') ...[
            const SizedBox(height: 10),
            const Text('Tile Length × Width (mm)', style: AppTokens.caption),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tileLCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Tile Length (mm)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _tileWCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Tile Width (mm)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text('Tiles / Box & Wastage %', style: AppTokens.caption),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _perBoxCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Tiles / Box',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _wastageCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Wastage %',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          if (error != null)
            Text(
              error,
              style: const TextStyle(color: AppColors.danger, fontSize: 12),
            )
          else if (result != null)
            _ResultBox(
              rows: [
                (
                  'Area',
                  '${_trimZero(result.areaSqm)} m² (${result.areaSqft.toStringAsFixed(2)} sqft)',
                ),
                if (_mode == 'VOLUME' && result.volumeCum != null)
                  (
                    'Volume',
                    '${result.volumeCum!.toStringAsFixed(2)} m³ (${result.volumeCft!.toStringAsFixed(2)} cft)',
                  ),
                if (_mode == 'TILES' && result.grossTiles != null) ...[
                  ('Gross Tiles', '${result.grossTiles} tiles'),
                  ('Boxes Needed', '${result.boxesNeeded} boxes'),
                ],
              ],
            ),
        ],
      ),
    );
  }

  String _trimZero(double v) =>
      v == v.truncateToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
}

// 4. 90° Diagonal / Hypotenuse
class _DiagonalSectionCard extends StatefulWidget {
  const _DiagonalSectionCard();

  @override
  State<_DiagonalSectionCard> createState() => _DiagonalSectionCardState();
}

class _DiagonalSectionCardState extends State<_DiagonalSectionCard> {
  final _sideACtrl = TextEditingController(text: '3');
  final _sideBCtrl = TextEditingController(text: '4');
  String _unit = 'm';

  @override
  void dispose() {
    _sideACtrl.dispose();
    _sideBCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = double.tryParse(_sideACtrl.text.trim());
    final b = double.tryParse(_sideBCtrl.text.trim());
    String? error;
    DiagonalResult? result;
    if (a == null || a <= 0 || b == null || b <= 0) {
      error = 'Enter valid positive lengths for Side A and Side B.';
    } else {
      result = CivilCalculatorEngine.calculateDiagonal(
        sideA: a,
        sideB: b,
        unit: _unit,
      );
    }

    return _CalcSectionShell(
      title: '4. 90° Diagonal / Hypotenuse',
      subtitle: 'Site layout squaring check · c = √(a² + b²)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              onPressed: () {
                _sideACtrl.text = '3';
                _sideBCtrl.text = '4';
                setState(() {});
              },
              child: const Text('3-4-5 Check'),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _sideACtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Side A',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _sideBCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Side B',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _unit,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Unit',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            items: [
              for (final u in CivilCalculatorEngine.diagonalUnits)
                DropdownMenuItem(value: u, child: Text(u)),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _unit = v);
            },
          ),
          const SizedBox(height: 12),
          if (error != null)
            Text(
              error,
              style: const TextStyle(color: AppColors.danger, fontSize: 12),
            )
          else if (result != null)
            _ResultBox(
              rows: [
                (
                  'Diagonal (c)',
                  '${_fmtClean(result.diagonal)} ${result.unit}',
                ),
                (
                  'Angles',
                  '${result.angleADeg.toStringAsFixed(2)}° / ${result.angleBDeg.toStringAsFixed(2)}°',
                ),
                (
                  'Rect Area',
                  '${_fmtClean(result.rectArea)} ${result.unit}²',
                ),
              ],
            ),
        ],
      ),
    );
  }

  String _fmtClean(double v) =>
      v == v.truncateToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(3);
}

// 5. Indian Civil Unit Converter
class _UnitConverterSectionCard extends StatefulWidget {
  const _UnitConverterSectionCard();

  @override
  State<_UnitConverterSectionCard> createState() =>
      _UnitConverterSectionCardState();
}

class _UnitConverterSectionCardState extends State<_UnitConverterSectionCard> {
  String _category = 'VOLUME';
  String _fromUnit = 'brass';
  String _toUnit = 'cum';
  final _valCtrl = TextEditingController(text: '1');

  @override
  void dispose() {
    _valCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unitList = CivilCalculatorEngine.unitFactors[_category]!.keys.toList();
    if (!unitList.contains(_fromUnit)) _fromUnit = unitList.first;
    if (!unitList.contains(_toUnit)) {
      _toUnit = unitList.length > 1 ? unitList[1] : unitList.first;
    }

    final val = double.tryParse(_valCtrl.text.trim());
    String? error;
    double? converted;
    if (val == null || val < 0) {
      error = 'Enter a valid non-negative numeric Value.';
    } else {
      converted = CivilCalculatorEngine.convertUnit(
        category: _category,
        fromUnit: _fromUnit,
        toUnit: _toUnit,
        value: val,
      );
    }

    return _CalcSectionShell(
      title: '5. Indian Civil Unit Converter',
      subtitle:
          'Supports brass, cft, gunta, cent, acre, 50kg cement bag, quintal, MT',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final cat in const ['LENGTH', 'AREA', 'VOLUME', 'WEIGHT'])
                ChoiceChip(
                  label: Text(cat),
                  selected: _category == cat,
                  onSelected: (_) {
                    final list =
                        CivilCalculatorEngine.unitFactors[cat]!.keys.toList();
                    setState(() {
                      _category = cat;
                      _fromUnit = list.first;
                      _toUnit = list.length > 1 ? list[1] : list.first;
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _valCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Value',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _fromUnit,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'From Unit',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    for (final u in unitList)
                      DropdownMenuItem(
                        value: u,
                        child: Text(u, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _fromUnit = v);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _toUnit,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'To Unit',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    for (final u in unitList)
                      DropdownMenuItem(
                        value: u,
                        child: Text(u, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _toUnit = v);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (error != null)
            Text(
              error,
              style: const TextStyle(color: AppColors.danger, fontSize: 12),
            )
          else if (converted != null)
            _ResultBox(
              rows: [
                (
                  'Converted Result',
                  '${_fmtConverted(converted)} $_toUnit',
                ),
              ],
            ),
        ],
      ),
    );
  }

  String _fmtConverted(double v) =>
      v == v.truncateToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(4);
}
