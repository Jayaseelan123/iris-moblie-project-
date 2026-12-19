import 'dart:math' as math;

class CivilCalcStepResult {
  const CivilCalcStepResult({
    required this.title,
    required this.category,
    required this.formula,
    required this.substituted,
    required this.steps,
    required this.primaryLabel,
    required this.primaryValue,
    this.secondaryLabel,
    this.secondaryValue,
    this.assumptions = const [],
    this.isDesignEstimateWarning = false,
  });

  final String title;
  final String category;
  final String formula;
  final String substituted;
  final List<String> steps;
  final String primaryLabel;
  final String primaryValue;
  final String? secondaryLabel;
  final String? secondaryValue;
  final List<String> assumptions;
  final bool isDesignEstimateWarning;
}

class CivilExtendedCalculators {
  CivilExtendedCalculators._();

  static void _requirePositive(double v, String label) {
    if (!v.isFinite || v <= 0) {
      throw ArgumentError('$label must be greater than 0.');
    }
  }

  static void _requireNonNegative(double v, String label) {
    if (!v.isFinite || v < 0) {
      throw ArgumentError('$label cannot be negative.');
    }
  }

  /// Phase 1: Slope, Gradient & Percentage Calculator
  static CivilCalcStepResult calculateSlopeGradient({
    required double riseM,
    required double runM,
  }) {
    _requireNonNegative(riseM, 'Vertical rise (m)');
    _requirePositive(runM, 'Horizontal run (m)');

    final gradePct = (riseM / runM) * 100.0;
    final angleDeg = math.atan2(riseM, runM) * (180.0 / math.pi);
    final slopeLength = math.sqrt(riseM * riseM + runM * runM);
    final ratioText = riseM == 0
        ? 'Flat (0)'
        : '1 : ${(runM / riseM).toStringAsFixed(2)}';

    return CivilCalcStepResult(
      title: 'Slope & Gradient Calculator',
      category: 'Measurements',
      formula: 'Slope (%) = (Rise / Run) × 100; Angle = atan(Rise / Run)',
      substituted:
          '(${riseM.toStringAsFixed(3)} / ${runM.toStringAsFixed(3)}) × 100 = ${gradePct.toStringAsFixed(2)}%',
      steps: [
        'Gradient Ratio = $ratioText',
        'Slope Angle = ${angleDeg.toStringAsFixed(2)}°',
        'Inclined Slope Length = √(${riseM.toStringAsFixed(2)}² + ${runM.toStringAsFixed(2)}²) = ${slopeLength.toStringAsFixed(3)} m',
      ],
      primaryLabel: 'Gradient (%)',
      primaryValue: '${gradePct.toStringAsFixed(2)} %',
      secondaryLabel: 'Ratio & Angle',
      secondaryValue: '$ratioText · ${angleDeg.toStringAsFixed(2)}°',
    );
  }

  /// Phase 2A: Brickwork & Blockwork + Mortar & Wastage Calculator
  static CivilCalcStepResult calculateBrickwork({
    required double wallLengthM,
    required double wallHeightM,
    required double wallThicknessM,
    required double brickLengthMm,
    required double brickWidthMm,
    required double brickHeightMm,
    double mortarJointMm = 10,
    double deductionAreaM2 = 0,
    String mortarRatio = '1:6',
    double wastagePct = 5,
  }) {
    _requirePositive(wallLengthM, 'Wall length (m)');
    _requirePositive(wallHeightM, 'Wall height (m)');
    _requirePositive(wallThicknessM, 'Wall thickness (m)');
    _requirePositive(brickLengthMm, 'Brick/Block length (mm)');
    _requirePositive(brickWidthMm, 'Brick/Block width (mm)');
    _requirePositive(brickHeightMm, 'Brick/Block height (mm)');
    _requireNonNegative(mortarJointMm, 'Mortar joint (mm)');
    _requireNonNegative(deductionAreaM2, 'Opening deduction area (m²)');
    _requireNonNegative(wastagePct, 'Wastage (%)');

    final grossArea = wallLengthM * wallHeightM;
    if (deductionAreaM2 >= grossArea) {
      throw ArgumentError('Deduction area must be smaller than gross wall area.');
    }
    final netArea = grossArea - deductionAreaM2;
    final wallVol = netArea * wallThicknessM;

    final unitWithMortarVol =
        ((brickLengthMm + mortarJointMm) / 1000.0) *
        ((brickWidthMm + mortarJointMm) / 1000.0) *
        ((brickHeightMm + mortarJointMm) / 1000.0);
    final actualUnitVol =
        (brickLengthMm / 1000.0) *
        (brickWidthMm / 1000.0) *
        (brickHeightMm / 1000.0);

    final theoreticalUnits = wallVol / unitWithMortarVol;
    final practicalUnits = (theoreticalUnits * (1 + wastagePct / 100.0)).ceil();

    final wetMortarVol = math.max(
      0.0,
      wallVol - (theoreticalUnits * actualUnitVol),
    );
    final dryMortarVol = wetMortarVol * 1.33;
    final parts = mortarRatio.split(':').map((e) => double.tryParse(e) ?? 0).toList();
    final cPart = parts.length == 2 && parts[0] > 0 ? parts[0] : 1.0;
    final sPart = parts.length == 2 && parts[1] > 0 ? parts[1] : 6.0;
    final sumParts = cPart + sPart;
    final cementM3 = dryMortarVol * (cPart / sumParts);
    final cementBags = (cementM3 * 1440.0) / 50.0;
    final sandM3 = dryMortarVol * (sPart / sumParts);

    return CivilCalcStepResult(
      title: 'Brickwork & Blockwork Estimator',
      category: 'Concrete & Masonry',
      formula:
          'Units = Net Wall Volume / ((L + t) × (W + t) × (H + t)); Dry Mortar = Wet Mortar × 1.33',
      substituted:
          '${wallVol.toStringAsFixed(3)} m³ / ${unitWithMortarVol.toStringAsFixed(6)} m³ = ${theoreticalUnits.toStringAsFixed(0)} units',
      steps: [
        'Net Wall Area = ${grossArea.toStringAsFixed(2)} - ${deductionAreaM2.toStringAsFixed(2)} = ${netArea.toStringAsFixed(2)} m²',
        'Net Wall Volume = ${wallVol.toStringAsFixed(3)} m³',
        'Theoretical Units = ${theoreticalUnits.toStringAsFixed(0)} nos · With ${wastagePct.toStringAsFixed(1)}% wastage = $practicalUnits nos',
        'Wet Mortar = ${wetMortarVol.toStringAsFixed(3)} m³ · Dry Mortar (×1.33) = ${dryMortarVol.toStringAsFixed(3)} m³',
        'Mortar ($mortarRatio): Cement = ${cementBags.toStringAsFixed(1)} bags (50 kg) · Sand = ${sandM3.toStringAsFixed(3)} m³ (${(sandM3 * 35.3147).toStringAsFixed(1)} cft)',
      ],
      primaryLabel: 'Units Required (incl. wastage)',
      primaryValue: '$practicalUnits nos',
      secondaryLabel: 'Cement & Sand',
      secondaryValue:
          '${cementBags.toStringAsFixed(1)} bags · ${sandM3.toStringAsFixed(2)} m³ sand',
      assumptions: [
        'Unit size: ${brickLengthMm.toStringAsFixed(0)}×${brickWidthMm.toStringAsFixed(0)}×${brickHeightMm.toStringAsFixed(0)} mm + ${mortarJointMm.toStringAsFixed(0)} mm mortar joint',
        'Dry mortar bulkage factor = 1.33; Cement bulk density = 1440 kg/m³',
      ],
    );
  }

  /// Phase 2B: Plastering, Putty & Painting Calculator
  static CivilCalcStepResult calculatePlasterPaint({
    required double areaM2,
    double deductionAreaM2 = 0,
    double thicknessMm = 12,
    String mortarRatio = '1:4',
    int paintCoats = 2,
    double paintCoverageSqmPerLitre = 11,
    double wastagePct = 10,
  }) {
    _requirePositive(areaM2, 'Gross wall/ceiling area (m²)');
    _requireNonNegative(deductionAreaM2, 'Openings deduction (m²)');
    _requirePositive(thicknessMm, 'Plaster thickness (mm)');
    _requirePositive(paintCoats.toDouble(), 'Paint coats');
    _requirePositive(paintCoverageSqmPerLitre, 'Paint coverage (m²/L)');
    _requireNonNegative(wastagePct, 'Wastage (%)');
    if (deductionAreaM2 >= areaM2) {
      throw ArgumentError('Deduction area must be smaller than gross area.');
    }

    final netArea = areaM2 - deductionAreaM2;
    final wetVol = netArea * (thicknessMm / 1000.0);
    final dryVol = wetVol * 1.33 * (1 + wastagePct / 100.0);
    final parts = mortarRatio.split(':').map((e) => double.tryParse(e) ?? 0).toList();
    final cPart = parts.length == 2 && parts[0] > 0 ? parts[0] : 1.0;
    final sPart = parts.length == 2 && parts[1] > 0 ? parts[1] : 4.0;
    final sumParts = cPart + sPart;
    final cementBags = (dryVol * (cPart / sumParts) * 1440.0) / 50.0;
    final sandM3 = dryVol * (sPart / sumParts);
    final puttyKg = netArea * 0.85; // ~0.85 kg/m² for 2 coats general estimate
    final paintLitres = (netArea * paintCoats) / paintCoverageSqmPerLitre;

    return CivilCalcStepResult(
      title: 'Plastering, Putty & Paint Estimator',
      category: 'Concrete & Masonry',
      formula: 'Wet Volume = Net Area × (Thickness / 1000); Paint (L) = (Net Area × Coats) / Coverage',
      substituted:
          '${netArea.toStringAsFixed(2)} m² × ${(thicknessMm / 1000).toStringAsFixed(3)} m = ${wetVol.toStringAsFixed(3)} m³',
      steps: [
        'Net Plaster/Paint Area = ${areaM2.toStringAsFixed(2)} - ${deductionAreaM2.toStringAsFixed(2)} = ${netArea.toStringAsFixed(2)} m²',
        'Dry Mortar (incl. 1.33 bulkage + ${wastagePct.toStringAsFixed(0)}% wastage) = ${dryVol.toStringAsFixed(3)} m³',
        'Cement ($mortarRatio) = ${cementBags.toStringAsFixed(1)} bags · Sand = ${sandM3.toStringAsFixed(3)} m³',
        'Wall Putty (2 coats est.) ≈ ${puttyKg.toStringAsFixed(1)} kg · Paint ($paintCoats coats) = ${paintLitres.toStringAsFixed(1)} L',
      ],
      primaryLabel: 'Cement & Sand',
      primaryValue:
          '${cementBags.toStringAsFixed(1)} bags · ${sandM3.toStringAsFixed(2)} m³',
      secondaryLabel: 'Putty & Paint',
      secondaryValue:
          '${puttyKg.toStringAsFixed(0)} kg putty · ${paintLitres.toStringAsFixed(1)} L paint',
      assumptions: [
        'General quantity estimate: putty ~0.85 kg/m² for 2 coats; verify manufacturer TDS.',
      ],
    );
  }

  /// Phase 3A: Bar Bending Schedule (BBS) & Cutting Length (IS 2502 / IS 1786)
  static CivilCalcStepResult calculateBbsEntry({
    required String barMark,
    required String memberType,
    required String shape, // straight, l_bar, u_bar, rect_stirrup, circ_stirrup
    required double diameterMm,
    required double spanAMm,
    double spanBMm = 0,
    double coverMm = 25,
    int numBars = 1,
  }) {
    _requirePositive(diameterMm, 'Bar diameter D (mm)');
    _requirePositive(spanAMm, 'Dimension A / Span (mm)');
    _requireNonNegative(coverMm, 'Concrete cover (mm)');
    if (numBars < 1) throw ArgumentError('Number of bars must be at least 1.');

    double cuttingLengthMm;
    String formula;
    switch (shape) {
      case 'straight':
        cuttingLengthMm = math.max(0, spanAMm - 2 * coverMm);
        formula = 'Cutting Length = Span - (2 × Cover)';
        break;
      case 'l_bar':
        _requirePositive(spanBMm, 'Leg B (mm)');
        // 1 × 90-deg bend deduction = 2D
        cuttingLengthMm = math.max(0, (spanAMm - coverMm) + (spanBMm - coverMm) - 2 * diameterMm);
        formula = 'Cutting Length = (A - Cover) + (B - Cover) - 2D (90° bend)';
        break;
      case 'u_bar':
        _requirePositive(spanBMm, 'Leg B (mm)');
        // 2 × 90-deg bend deduction = 4D
        cuttingLengthMm = math.max(0, (spanAMm - 2 * coverMm) + 2 * (spanBMm - coverMm) - 4 * diameterMm);
        formula = 'Cutting Length = (A - 2×Cover) + 2×(B - Cover) - 4D (two 90° bends)';
        break;
      case 'rect_stirrup':
        _requirePositive(spanBMm, 'Depth B (mm)');
        final a = math.max(0, spanAMm - 2 * coverMm);
        final b = math.max(0, spanBMm - 2 * coverMm);
        // 2×(a+b) + 2×10D hooks - 3×2D (90° bends) - 2×3D (135° hooks)
        cuttingLengthMm = 2 * (a + b) + 20 * diameterMm - 12 * diameterMm;
        formula = 'Cutting Length = 2(a + b) + 2×10D (hooks) - bend deductions (IS 2502)';
        break;
      case 'circ_stirrup':
        final coreD = math.max(0, spanAMm - 2 * coverMm);
        cuttingLengthMm = math.pi * coreD + 20 * diameterMm;
        formula = 'Cutting Length = π × (D_member - 2×Cover) + 20D (hooks)';
        break;
      default:
        throw ArgumentError('Unsupported bar shape: $shape');
    }

    final cuttingLengthM = cuttingLengthMm / 1000.0;
    final totalLengthM = cuttingLengthM * numBars;
    final unitWeightKgPerM = (diameterMm * diameterMm) / 162.0;
    final totalWeightKg = totalLengthM * unitWeightKgPerM;

    return CivilCalcStepResult(
      title: 'BBS Entry ($barMark · $memberType)',
      category: 'Steel & Structure',
      formula: '$formula; Unit Weight = D² / 162',
      substituted:
          'L_cut = ${cuttingLengthM.toStringAsFixed(3)} m × $numBars = ${totalLengthM.toStringAsFixed(2)} m · Unit Wt = ${unitWeightKgPerM.toStringAsFixed(3)} kg/m',
      steps: [
        'Bar Mark: $barMark ($memberType, Ø${diameterMm.toStringAsFixed(0)} mm)',
        'Cutting Length = ${cuttingLengthMm.toStringAsFixed(1)} mm (${cuttingLengthM.toStringAsFixed(3)} m)',
        'Total Length ($numBars bars) = ${totalLengthM.toStringAsFixed(2)} m',
        'Total Steel Weight = ${totalLengthM.toStringAsFixed(2)} × ${unitWeightKgPerM.toStringAsFixed(3)} = ${totalWeightKg.toStringAsFixed(2)} kg',
      ],
      primaryLabel: 'Total BBS Weight',
      primaryValue: '${totalWeightKg.toStringAsFixed(2)} kg',
      secondaryLabel: 'Cutting Length / Bar',
      secondaryValue: '${cuttingLengthM.toStringAsFixed(3)} m',
      isDesignEstimateWarning: true,
      assumptions: [
        'Unit weight formula D²/162 per IS 1786 theoretical steel density 7850 kg/m³.',
        'Quantity estimate only; verify lap lengths & anchorage with a qualified structural engineer.',
      ],
    );
  }

  /// Phase 3B: Staircase Geometry & Waist Slab Concrete Estimate
  static CivilCalcStepResult calculateStaircase({
    required double floorHeightM,
    required double riserMm,
    required double treadMm,
    required double widthM,
    required double waistThicknessMm,
  }) {
    _requirePositive(floorHeightM, 'Floor-to-floor height (m)');
    _requirePositive(riserMm, 'Riser height (mm)');
    _requirePositive(treadMm, 'Tread depth (mm)');
    _requirePositive(widthM, 'Stair width (m)');
    _requirePositive(waistThicknessMm, 'Waist slab thickness (mm)');

    final numRisers = (floorHeightM * 1000.0 / riserMm).round().clamp(1, 200);
    final actualRiserMm = (floorHeightM * 1000.0) / numRisers;
    final numTreads = math.max(1, numRisers - 1);
    final runM = (numTreads * treadMm) / 1000.0;
    final slopeLengthM = math.sqrt(floorHeightM * floorHeightM + runM * runM);
    final slopeAngleDeg = math.atan2(floorHeightM, runM) * (180.0 / math.pi);

    final waistVolM3 = slopeLengthM * widthM * (waistThicknessMm / 1000.0);
    final stepsVolM3 =
        numTreads * (0.5 * (actualRiserMm / 1000.0) * (treadMm / 1000.0) * widthM);
    final totalConcreteM3 = waistVolM3 + stepsVolM3;

    return CivilCalcStepResult(
      title: 'Staircase & Waist Slab Estimator',
      category: 'Steel & Structure',
      formula:
          'Risers = Height / Riser; Concrete = (Slope × Width × Waist) + (Treads × 0.5 × R × T × Width)',
      substituted:
          'Waist ${waistVolM3.toStringAsFixed(3)} m³ + Steps ${stepsVolM3.toStringAsFixed(3)} m³ = ${totalConcreteM3.toStringAsFixed(3)} m³',
      steps: [
        'Number of Risers = $numRisers (Actual Riser = ${actualRiserMm.toStringAsFixed(1)} mm) · Treads = $numTreads',
        'Horizontal Run = ${runM.toStringAsFixed(2)} m · Slope Length = ${slopeLengthM.toStringAsFixed(2)} m (${slopeAngleDeg.toStringAsFixed(1)}°)',
        'Waist Slab Volume = ${waistVolM3.toStringAsFixed(3)} m³ · Steps Volume = ${stepsVolM3.toStringAsFixed(3)} m³',
        'Total Concrete = ${totalConcreteM3.toStringAsFixed(3)} m³ (${(totalConcreteM3 * 35.3147).toStringAsFixed(1)} cft)',
      ],
      primaryLabel: 'Total Concrete Volume',
      primaryValue: '${totalConcreteM3.toStringAsFixed(3)} m³',
      secondaryLabel: 'Risers / Treads & Slope',
      secondaryValue: '$numRisers R / $numTreads T · ${slopeAngleDeg.toStringAsFixed(1)}°',
      isDesignEstimateWarning: true,
      assumptions: [
        'Excludes intermediate/top landing slabs unless added separately.',
        'Geometric quantity estimate only; structural reinforcement must be designed by a structural engineer.',
      ],
    );
  }

  /// Phase 4A: Earthwork Excavation, Swell & Compaction Calculator
  static CivilCalcStepResult calculateEarthworkCompaction({
    required double lengthM,
    required double widthM,
    required double depthM,
    double swellPct = 20,
    double shrinkagePct = 10,
  }) {
    _requirePositive(lengthM, 'Excavation length (m)');
    _requirePositive(widthM, 'Excavation width (m)');
    _requirePositive(depthM, 'Excavation depth (m)');
    _requireNonNegative(swellPct, 'Soil swell (%)');
    _requireNonNegative(shrinkagePct, 'Compaction shrinkage (%)');
    if (shrinkagePct >= 90) {
      throw ArgumentError('Shrinkage (%) must be below 90%.');
    }

    final inSituVol = lengthM * widthM * depthM;
    final looseVol = inSituVol * (1 + swellPct / 100.0);
    final compactedVol = inSituVol * (1 - shrinkagePct / 100.0);

    return CivilCalcStepResult(
      title: 'Earthwork, Swell & Compaction',
      category: 'Earthwork & Survey',
      formula:
          'In-Situ = L×W×D; Loose = In-Situ × (1 + Swell%); Compacted = In-Situ × (1 - Shrinkage%)',
      substituted:
          'In-Situ = ${inSituVol.toStringAsFixed(2)} m³ · Loose = ${looseVol.toStringAsFixed(2)} m³ · Compacted = ${compactedVol.toStringAsFixed(2)} m³',
      steps: [
        'In-Situ (Bank) Volume = ${inSituVol.toStringAsFixed(3)} m³ (${(inSituVol * 35.3147).toStringAsFixed(1)} cft)',
        'Loose (Haulage) Volume (+${swellPct.toStringAsFixed(0)}% swell) = ${looseVol.toStringAsFixed(3)} m³',
        'Compacted Fill Volume (-${shrinkagePct.toStringAsFixed(0)}% shrinkage) = ${compactedVol.toStringAsFixed(3)} m³',
      ],
      primaryLabel: 'Loose Haulage Volume',
      primaryValue: '${looseVol.toStringAsFixed(2)} m³',
      secondaryLabel: 'In-Situ / Compacted',
      secondaryValue:
          '${inSituVol.toStringAsFixed(2)} / ${compactedVol.toStringAsFixed(2)} m³',
    );
  }

  /// Phase 4B: Surveying & Levelling (Height of Instrument & Rise/Fall)
  static CivilCalcStepResult calculateSurveyingLevel({
    required double benchmarkRlM,
    required double backSightM,
    required double foreOrIntermediateSightM,
    required bool useRiseAndFall,
  }) {
    _requireNonNegative(backSightM, 'Back Sight (m)');
    _requireNonNegative(foreOrIntermediateSightM, 'Fore / Intermediate Sight (m)');

    final hi = benchmarkRlM + backSightM;
    final diff = backSightM - foreOrIntermediateSightM;
    final newRl = useRiseAndFall ? (benchmarkRlM + diff) : (hi - foreOrIntermediateSightM);

    return CivilCalcStepResult(
      title: useRiseAndFall ? 'Levelling (Rise & Fall)' : 'Levelling (Height of Instrument)',
      category: 'Earthwork & Survey',
      formula: useRiseAndFall
          ? 'Rise/Fall = BS - FS; New RL = Old RL + (BS - FS)'
          : 'HI = BM RL + BS; New RL = HI - FS',
      substituted: useRiseAndFall
          ? '${benchmarkRlM.toStringAsFixed(3)} + (${backSightM.toStringAsFixed(3)} - ${foreOrIntermediateSightM.toStringAsFixed(3)}) = ${newRl.toStringAsFixed(3)} m'
          : '(${benchmarkRlM.toStringAsFixed(3)} + ${backSightM.toStringAsFixed(3)}) - ${foreOrIntermediateSightM.toStringAsFixed(3)} = ${newRl.toStringAsFixed(3)} m',
      steps: [
        'Height of Instrument (HI) = ${hi.toStringAsFixed(3)} m',
        'Level Difference = ${diff >= 0 ? 'Rise +' : 'Fall '}${diff.toStringAsFixed(3)} m',
        'Reduced Level (RL) = ${newRl.toStringAsFixed(3)} m',
      ],
      primaryLabel: 'New Reduced Level (RL)',
      primaryValue: '${newRl.toStringAsFixed(3)} m',
      secondaryLabel: 'HI & Rise/Fall',
      secondaryValue: 'HI ${hi.toStringAsFixed(3)} m · Δ ${diff.toStringAsFixed(3)} m',
    );
  }

  /// Phase 4C: Road & Highway Layer + Camber Calculator
  static CivilCalcStepResult calculateRoadLayer({
    required double lengthM,
    required double widthM,
    required double thicknessMm,
    double camberPct = 2.5,
    double looseFactor = 1.28,
  }) {
    _requirePositive(lengthM, 'Road length (m)');
    _requirePositive(widthM, 'Carriageway width (m)');
    _requirePositive(thicknessMm, 'Layer thickness (mm)');
    _requireNonNegative(camberPct, 'Camber (%)');
    _requirePositive(looseFactor, 'Loose compaction factor');

    final areaM2 = lengthM * widthM;
    final compactedM3 = areaM2 * (thicknessMm / 1000.0);
    final looseM3 = compactedM3 * looseFactor;
    final camberHeightMm = (widthM / 2.0) * (camberPct / 100.0) * 1000.0;

    return CivilCalcStepResult(
      title: 'Road Layer (GSB / WMM / Bitumen) & Camber',
      category: 'Earthwork & Survey',
      formula: 'Compacted = L × W × (t/1000); Crown Camber = (W / 2) × Camber%',
      substituted:
          '${areaM2.toStringAsFixed(1)} m² × ${(thicknessMm / 1000).toStringAsFixed(3)} m = ${compactedM3.toStringAsFixed(2)} m³',
      steps: [
        'Pavement Area = ${areaM2.toStringAsFixed(2)} m²',
        'Compacted Layer Volume = ${compactedM3.toStringAsFixed(2)} m³',
        'Loose Material Quantity (×${looseFactor.toStringAsFixed(2)}) = ${looseM3.toStringAsFixed(2)} m³',
        'Crown Camber Drop (at ${camberPct.toStringAsFixed(1)}%) = ${camberHeightMm.toStringAsFixed(1)} mm',
      ],
      primaryLabel: 'Loose Layer Volume',
      primaryValue: '${looseM3.toStringAsFixed(2)} m³',
      secondaryLabel: 'Compacted & Camber',
      secondaryValue:
          '${compactedM3.toStringAsFixed(2)} m³ · ${camberHeightMm.toStringAsFixed(1)} mm',
    );
  }

  /// Phase 5: Estimation, Rate Analysis & GST Cost Calculator
  static CivilCalcStepResult calculateCostEstimate({
    required double builtUpAreaSqft,
    required double ratePerSqft,
    double materialSharePct = 65,
    double labourSharePct = 35,
    double wastagePct = 3,
    double overheadPct = 10,
    double gstPct = 18,
  }) {
    _requirePositive(builtUpAreaSqft, 'Built-up area (sq.ft)');
    _requirePositive(ratePerSqft, 'Base rate (₹/sq.ft)');
    _requireNonNegative(materialSharePct, 'Material share (%)');
    _requireNonNegative(labourSharePct, 'Labour share (%)');
    _requireNonNegative(wastagePct, 'Wastage (%)');
    _requireNonNegative(overheadPct, 'Overheads (%)');
    _requireNonNegative(gstPct, 'GST (%)');

    final baseCost = builtUpAreaSqft * ratePerSqft;
    final shareSum = (materialSharePct + labourSharePct) > 0
        ? (materialSharePct + labourSharePct)
        : 100.0;
    final materialCost = baseCost * (materialSharePct / shareSum);
    final labourCost = baseCost * (labourSharePct / shareSum);
    final wastageCost = materialCost * (wastagePct / 100.0);
    final overheadCost = (baseCost + wastageCost) * (overheadPct / 100.0);
    final subtotal = baseCost + wastageCost + overheadCost;
    final gstAmount = subtotal * (gstPct / 100.0);
    final totalCost = subtotal + gstAmount;
    final effectivePerSqft = totalCost / builtUpAreaSqft;
    final areaM2 = builtUpAreaSqft * 0.09290304;
    final effectivePerM2 = totalCost / areaM2;

    return CivilCalcStepResult(
      title: 'Construction Cost & Rate Analysis',
      category: 'Cost & Estimation',
      formula:
          'Total = (Base + Material Wastage + Overheads) × (1 + GST%)',
      substituted:
          '₹${subtotal.toStringAsFixed(0)} × (1 + ${gstPct.toStringAsFixed(1)}%) = ₹${totalCost.toStringAsFixed(0)}',
      steps: [
        'Base Cost (${builtUpAreaSqft.toStringAsFixed(0)} sq.ft × ₹${ratePerSqft.toStringAsFixed(0)}) = ₹${baseCost.toStringAsFixed(0)}',
        'Material = ₹${materialCost.toStringAsFixed(0)} · Labour = ₹${labourCost.toStringAsFixed(0)}',
        'Material Wastage (${wastagePct.toStringAsFixed(1)}%) = ₹${wastageCost.toStringAsFixed(0)} · Overheads (${overheadPct.toStringAsFixed(1)}%) = ₹${overheadCost.toStringAsFixed(0)}',
        'GST (${gstPct.toStringAsFixed(1)}%) = ₹${gstAmount.toStringAsFixed(0)} · Total = ₹${totalCost.toStringAsFixed(0)}',
        'Effective Rate: ₹${effectivePerSqft.toStringAsFixed(0)}/sq.ft · ₹${effectivePerM2.toStringAsFixed(0)}/m²',
      ],
      primaryLabel: 'Total Project Estimate',
      primaryValue: '₹${totalCost.toStringAsFixed(0)}',
      secondaryLabel: 'All-in Unit Rate',
      secondaryValue:
          '₹${effectivePerSqft.toStringAsFixed(0)}/sq.ft (₹${effectivePerM2.toStringAsFixed(0)}/m²)',
      assumptions: [
        'Uses user-supplied local rates only; verify GST slab & BOQ specification before tendering.',
      ],
    );
  }
}
