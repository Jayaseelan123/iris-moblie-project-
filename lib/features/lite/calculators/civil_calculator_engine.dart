import 'dart:math' as math;

/// Pure, deterministic, on-device civil engineering calculation engine.
/// Zero AI calls and zero network dependencies.
class CivilCalculatorEngine {
  CivilCalculatorEngine._();

  static const List<int> rebarDiametersMm = [8, 10, 12, 16, 20, 25, 32];

  static const Map<String, (double c, double s, double a)> concreteGrades = {
    'M5': (1, 5, 10),
    'M7.5': (1, 4, 8),
    'M10': (1, 3, 6),
    'M15': (1, 2, 4),
    'M20': (1, 1.5, 3),
    'M25': (1, 1, 2),
  };

  /// Verified mortar ratios supported by the existing calculator contract.
  static const Map<String, (double c, double s)> mortarRatios = {
    '1:3': (1, 3),
    '1:4': (1, 4),
    '1:6': (1, 6),
  };

  static const List<String> lengthUnits = [
    'm',
    'cm',
    'mm',
    'km',
    'ft',
    'in',
    'yd',
  ];
  static const List<String> diagonalUnits = ['m', 'ft', 'cm', 'mm', 'in', 'yd'];

  /// Standard Indian construction conversion factors to SI base units:
  /// - LENGTH base: metre (m) [1 in = 25.4 mm, 1 ft = 12 in, 1 yd = 3 ft]
  /// - AREA base: square metre (m²) [1 cent = 435.6 sq.ft, 1 ground = 2400 sq.ft,
  ///   1 gunta = 1089 sq.ft, 1 acre = 43560 sq.ft, 1 hectare = 10000 m²]
  /// - VOLUME base: cubic metre (m³) [1 cft = 0.028316846592 m³, 1 brass = 100 cft,
  ///   1 yd³ = 27 cft, 1 m³ = 1000 L]
  /// - WEIGHT base: kilogram (kg) [1 MT = 1000 kg, 1 lb = 0.45359237 kg]
  static const Map<String, Map<String, double>> unitFactors = {
    'LENGTH': {
      'm': 1.0,
      'cm': 0.01,
      'mm': 0.001,
      'km': 1000.0,
      'in': 0.0254,
      'ft': 0.3048,
      'yd': 0.9144,
    },
    'AREA': {
      'm²': 1.0,
      'mm²': 1e-6,
      'cm²': 1e-4,
      'sqft': 0.09290304,
      'sqyd': 0.83612736,
      'sqin': 0.00064516,
      'cent': 40.468564224,
      'ground': 222.967296,
      'gunta': 101.17141056,
      'acre': 4046.8564224,
      'hectare': 10000.0,
    },
    'VOLUME': {
      'm³': 1.0,
      'cum': 1.0,
      'mm³': 1e-9,
      'cm³': 1e-6,
      'cft': 0.028316846592,
      'in³': 0.000016387064,
      'yd³': 0.764554857984,
      'brass': 2.8316846592,
      'litre': 0.001,
      'ml': 1e-6,
    },
    'WEIGHT': {
      'kg': 1.0,
      'g': 0.001,
      'mg': 1e-6,
      '50kg cement bag': 50.0,
      'quintal': 100.0,
      'MT': 1000.0,
      'lb': 0.45359237,
    },
  };

  /// Converts a length value in [unit] to metres.
  static double toMetres(double value, String unit) {
    final factor = unitFactors['LENGTH']?[unit];
    if (factor == null) {
      throw ArgumentError('Unsupported length unit: $unit');
    }
    if (value.isNaN || value.isInfinite) {
      throw ArgumentError('Length value must be a finite number.');
    }
    return value * factor;
  }

  /// Converts metres to [unit].
  static double fromMetres(double metres, String unit) {
    final factor = unitFactors['LENGTH']?[unit];
    if (factor == null) {
      throw ArgumentError('Unsupported length unit: $unit');
    }
    return metres / factor;
  }

  /// Formats a numeric value with user-controlled [decimals] (clamped 0..8),
  /// trimming trailing zeros unless [fixed] is true.
  static String formatNumber(
    double value, {
    int decimals = 4,
    bool fixed = false,
  }) {
    if (value.isNaN || value.isInfinite) return '—';
    final d = decimals.clamp(0, 8);
    if ((value.abs() > 0 && value.abs() < math.pow(10, -d)) && d > 0) {
      return value.toStringAsExponential(math.min(d, 4));
    }
    final str = value.toStringAsFixed(d);
    if (fixed || d == 0) return str;
    return str.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  /// 1. Rebar Weight Calculator (IS 1786):
  /// Weight (kg) = (d² / 162.2) × L × qty
  static RebarResult calculateRebar({
    required double diameterMm,
    required double lengthM,
    required int quantity,
    required double wastagePct,
  }) {
    if (diameterMm <= 0) {
      throw ArgumentError('Diameter must be greater than 0 mm.');
    }
    if (lengthM <= 0) {
      throw ArgumentError('Bar length must be greater than 0 m.');
    }
    if (quantity <= 0) {
      throw ArgumentError('Quantity must be at least 1 bar.');
    }
    if (wastagePct < 0 || wastagePct > 100) {
      throw ArgumentError('Wastage (%) must be between 0 and 100.');
    }

    final unitWeight = (diameterMm * diameterMm) / 162.2;
    final netWeight = unitWeight * lengthM * quantity;
    final factor = 1.0 + (wastagePct / 100.0);
    final grossWeight = netWeight * factor;
    final totalLengthWithWastage = lengthM * quantity * factor;
    final bars12m = (totalLengthWithWastage / 12.0).ceil();

    return RebarResult(
      unitWeightKgPerM: unitWeight,
      netWeightKg: netWeight,
      grossWeightKg: grossWeight,
      bars12m: bars12m,
    );
  }

  /// 2. Concrete & Mortar Mix (IS 456):
  /// Dry volume factor: 1.54× concrete / 1.33× mortar (configurable).
  /// 1 bag of 50kg cement = 0.0347 m³ (1440 kg/m³ bulk density).
  static MixResult calculateMix({
    required bool isConcrete,
    required String gradeOrRatio,
    required double wetVolumeCum,
    double? customDryFactor,
    double? waterCementRatio,
  }) {
    if (wetVolumeCum <= 0) {
      throw ArgumentError('Wet volume must be greater than 0 m³.');
    }
    if (waterCementRatio != null &&
        (waterCementRatio <= 0 || waterCementRatio > 2)) {
      throw ArgumentError('Water-cement ratio must be between 0 and 2.');
    }
    if (isConcrete) {
      final parts = concreteGrades[gradeOrRatio];
      if (parts == null) {
        throw ArgumentError('Unsupported concrete grade: $gradeOrRatio');
      }
      final dryFactor = customDryFactor ?? 1.54;
      if (dryFactor <= 0) {
        throw ArgumentError('Dry volume factor must be greater than 0.');
      }
      final (c, s, a) = parts;
      final dryVol = wetVolumeCum * dryFactor;
      final totalParts = c + s + a;
      final cementVol = dryVol * (c / totalParts);
      final bags = (cementVol / 0.0347).ceil();
      final sandCum = dryVol * (s / totalParts);
      final aggCum = dryVol * (a / totalParts);
      final waterL = waterCementRatio != null
          ? bags * 50.0 * waterCementRatio
          : 0.0;
      return MixResult(
        dryVolumeCum: dryVol,
        cementBags: bags,
        sandCum: sandCum,
        sandCft: sandCum * 35.3146667,
        aggregateCum: aggCum,
        waterLitres: waterL,
      );
    } else {
      final parts = mortarRatios[gradeOrRatio];
      if (parts == null) {
        throw ArgumentError('Unsupported mortar ratio: $gradeOrRatio');
      }
      final dryFactor = customDryFactor ?? 1.33;
      if (dryFactor <= 0) {
        throw ArgumentError('Dry volume factor must be greater than 0.');
      }
      final (c, s) = parts;
      final dryVol = wetVolumeCum * dryFactor;
      final totalParts = c + s;
      final cementVol = dryVol * (c / totalParts);
      final bags = (cementVol / 0.0347).ceil();
      final sandCum = dryVol * (s / totalParts);
      final waterL = waterCementRatio != null
          ? bags * 50.0 * waterCementRatio
          : 0.0;
      return MixResult(
        dryVolumeCum: dryVol,
        cementBags: bags,
        sandCum: sandCum,
        sandCft: sandCum * 35.3146667,
        aggregateCum: 0,
        waterLitres: waterL,
      );
    }
  }

  /// 3. Area, Volume & Tiles
  static AreaVolumeTilesResult calculateAreaVolumeTiles({
    required String mode, // 'AREA', 'VOLUME', 'TILES'
    required double lengthM,
    required double widthM,
    double? depthM,
    double? tileLengthMm,
    double? tileWidthMm,
    int? tilesPerBox,
    double wastagePct = 0,
  }) {
    if (lengthM <= 0 || widthM <= 0) {
      throw ArgumentError('Length and width must be greater than 0 m.');
    }
    final areaSqm = lengthM * widthM;
    final areaSqft = areaSqm * 10.7639104167;

    if (mode == 'AREA') {
      return AreaVolumeTilesResult(areaSqm: areaSqm, areaSqft: areaSqft);
    }
    if (mode == 'VOLUME') {
      if (depthM == null || depthM <= 0) {
        throw ArgumentError('Depth / height must be greater than 0 m.');
      }
      final volCum = areaSqm * depthM;
      return AreaVolumeTilesResult(
        areaSqm: areaSqm,
        areaSqft: areaSqft,
        volumeCum: volCum,
        volumeCft: volCum * 35.3146667,
      );
    }
    if (mode == 'TILES') {
      if (tileLengthMm == null ||
          tileLengthMm <= 0 ||
          tileWidthMm == null ||
          tileWidthMm <= 0) {
        throw ArgumentError('Tile length and width must be greater than 0 mm.');
      }
      if (tilesPerBox == null || tilesPerBox <= 0) {
        throw ArgumentError('Tiles per box must be at least 1.');
      }
      if (wastagePct < 0 || wastagePct > 100) {
        throw ArgumentError('Wastage (%) must be between 0 and 100.');
      }
      final tileAreaSqm = (tileLengthMm / 1000.0) * (tileWidthMm / 1000.0);
      final grossTiles = ((areaSqm / tileAreaSqm) * (1.0 + wastagePct / 100.0))
          .ceil();
      final boxesNeeded = (grossTiles / tilesPerBox).ceil();
      return AreaVolumeTilesResult(
        areaSqm: areaSqm,
        areaSqft: areaSqft,
        grossTiles: grossTiles,
        boxesNeeded: boxesNeeded,
      );
    }
    throw ArgumentError('Unsupported mode: $mode');
  }

  /// 4. 90° Diagonal / Hypotenuse: c = √(a² + b²)
  static DiagonalResult calculateDiagonal({
    required double sideA,
    required double sideB,
    required String unit,
  }) {
    if (sideA <= 0 || sideB <= 0) {
      throw ArgumentError('Side A and Side B must be greater than 0.');
    }
    if (!diagonalUnits.contains(unit)) {
      throw ArgumentError('Unsupported unit: $unit');
    }
    final diagonal = math.sqrt(sideA * sideA + sideB * sideB);
    final angleA = math.atan2(sideA, sideB) * 180.0 / math.pi;
    final angleB = 90.0 - angleA;
    final rectArea = sideA * sideB;
    return DiagonalResult(
      diagonal: diagonal,
      angleADeg: angleA,
      angleBDeg: angleB,
      rectArea: rectArea,
      unit: unit,
    );
  }

  /// Extended Diagonal & Triangle calculator supporting Rectangle, Square,
  /// Cuboid Space Diagonal, Triangle (SSS or SAS), and 4-sided Plot Diagonal.
  static ExtendedDiagonalResult calculateExtendedDiagonal({
    required DiagonalMode mode,
    required String unit,
    double? a,
    double? b,
    double? c,
    double? angleDeg,
  }) {
    if (!lengthUnits.contains(unit)) {
      throw ArgumentError('Unsupported unit: $unit');
    }
    switch (mode) {
      case DiagonalMode.rectangle:
        if (a == null || b == null || a <= 0 || b <= 0) {
          throw ArgumentError('Length and Width must be greater than 0.');
        }
        final d = math.sqrt(a * a + b * b);
        final ang = math.atan2(b, a) * 180.0 / math.pi;
        return ExtendedDiagonalResult(
          primaryLabel: 'Rectangle Diagonal',
          primaryValue: d,
          unit: unit,
          secondaryRows: [
            ('Perimeter', '${formatNumber(2 * (a + b))} $unit'),
            ('Area', '${formatNumber(a * b)} $unit²'),
            ('Diagonal Angle', '${formatNumber(ang, decimals: 2)}°'),
          ],
          formula:
              'd = √(L² + W²) = √(${formatNumber(a)}² + ${formatNumber(b)}²)',
        );
      case DiagonalMode.square:
        if (a == null || a <= 0) {
          throw ArgumentError('Side length must be greater than 0.');
        }
        final d = a * math.sqrt2;
        return ExtendedDiagonalResult(
          primaryLabel: 'Square Diagonal',
          primaryValue: d,
          unit: unit,
          secondaryRows: [
            ('Perimeter', '${formatNumber(4 * a)} $unit'),
            ('Area', '${formatNumber(a * a)} $unit²'),
            ('Diagonal Angle', '45°'),
          ],
          formula: 'd = s × √2 = ${formatNumber(a)} × 1.4142',
        );
      case DiagonalMode.cuboidSpace:
        if (a == null || b == null || c == null || a <= 0 || b <= 0 || c <= 0) {
          throw ArgumentError(
            'Length, Width, and Height must be greater than 0.',
          );
        }
        final d = math.sqrt(a * a + b * b + c * c);
        final baseD = math.sqrt(a * a + b * b);
        return ExtendedDiagonalResult(
          primaryLabel: 'Space Diagonal',
          primaryValue: d,
          unit: unit,
          secondaryRows: [
            ('Base Diagonal', '${formatNumber(baseD)} $unit'),
            ('Volume', '${formatNumber(a * b * c)} $unit³'),
          ],
          formula:
              'D = √(L² + W² + H²) = √(${formatNumber(a)}² + ${formatNumber(b)}² + ${formatNumber(c)}²)',
        );
      case DiagonalMode.triangleSas:
        if (a == null || b == null || angleDeg == null || a <= 0 || b <= 0) {
          throw ArgumentError('Side A and Side B must be greater than 0.');
        }
        if (angleDeg <= 0 || angleDeg >= 180) {
          throw ArgumentError(
            'Included angle must be strictly between 0° and 180°.',
          );
        }
        final rad = angleDeg * math.pi / 180.0;
        final thirdSide = math.sqrt(a * a + b * b - 2 * a * b * math.cos(rad));
        final area = 0.5 * a * b * math.sin(rad);
        return ExtendedDiagonalResult(
          primaryLabel: 'Third Side (c)',
          primaryValue: thirdSide,
          unit: unit,
          secondaryRows: [
            ('Perimeter', '${formatNumber(a + b + thirdSide)} $unit'),
            ('Triangle Area', '${formatNumber(area)} $unit²'),
          ],
          formula: 'c = √(a² + b² − 2ab·cos(C))',
        );
    }
  }

  /// 5. Indian Civil Unit Converter (compatible categories only).
  static double convertUnit({
    required String category,
    required String fromUnit,
    required String toUnit,
    required double value,
  }) {
    final map = unitFactors[category];
    if (map == null) {
      throw ArgumentError('Unsupported category: $category');
    }
    final fromFactor = map[fromUnit];
    final toFactor = map[toUnit];
    if (fromFactor == null || toFactor == null) {
      throw ArgumentError(
        'Incompatible or unsupported unit conversion: $fromUnit -> $toUnit ($category)',
      );
    }
    if (value.isNaN || value.isInfinite) {
      throw ArgumentError('Value must be a finite number.');
    }
    return (value * fromFactor) / toFactor;
  }

  /// Detailed conversion returning converted value, factor ratio, and formula.
  static UnitConversionResult convertUnitDetailed({
    required String category,
    required String fromUnit,
    required String toUnit,
    required double value,
  }) {
    final converted = convertUnit(
      category: category,
      fromUnit: fromUnit,
      toUnit: toUnit,
      value: value,
    );
    final map = unitFactors[category]!;
    final factor = map[fromUnit]! / map[toUnit]!;
    return UnitConversionResult(
      category: category,
      fromUnit: fromUnit,
      toUnit: toUnit,
      inputValue: value,
      convertedValue: converted,
      multiplier: factor,
      formula: '1 $fromUnit = ${formatNumber(factor, decimals: 6)} $toUnit',
    );
  }

  /// 6. Area Calculator for 20 Basic, Combined & Land Shapes (inputs in metres).
  static AreaShapeResult calculateShapeArea({
    required AreaShape shape,
    Map<String, double> inputsM = const {},
    List<(double x, double y)> polygonPointsM = const [],
  }) {
    double req(String key, String label) {
      final v = inputsM[key];
      if (v == null || v.isNaN || v.isInfinite || v <= 0) {
        throw ArgumentError('$label must be greater than 0.');
      }
      return v;
    }

    double optNonNeg(String key, String label) {
      final v = inputsM[key] ?? 0;
      if (v.isNaN || v.isInfinite || v < 0) {
        throw ArgumentError('$label cannot be negative.');
      }
      return v;
    }

    double areaSqm;
    double? perimeterM;
    double? diagonalM;
    String formula;

    switch (shape) {
      case AreaShape.square:
      case AreaShape.squareLand:
        final s = req('side', 'Side');
        areaSqm = s * s;
        perimeterM = 4 * s;
        diagonalM = s * math.sqrt2;
        formula = 'Area = Side × Side; Diagonal = Side × √2';
        break;

      case AreaShape.rectangle:
      case AreaShape.rectangularLand:
        final l = req('length', 'Length');
        final w = req('width', 'Width');
        areaSqm = l * w;
        perimeterM = 2 * (l + w);
        diagonalM = math.sqrt(l * l + w * w);
        formula = 'Area = Length × Width; Diagonal = √(L² + W²)';
        break;

      case AreaShape.triangle:
        final b = req('base', 'Base');
        final h = req('height', 'Height');
        areaSqm = 0.5 * b * h;
        formula = 'Area = ½ × Base × Height';
        break;

      case AreaShape.rightTriangle:
        final b = req('base', 'Base');
        final h = req('height', 'Height');
        final hyp = math.sqrt(b * b + h * h);
        areaSqm = 0.5 * b * h;
        perimeterM = b + h + hyp;
        diagonalM = hyp;
        formula = 'Area = ½ × Base × Height; Hypotenuse = √(b² + h²)';
        break;

      case AreaShape.equilateralTriangle:
        final s = req('side', 'Side');
        areaSqm = (math.sqrt(3) / 4.0) * s * s;
        perimeterM = 3 * s;
        formula = 'Area = (√3 / 4) × Side²';
        break;

      case AreaShape.parallelogram:
        final b = req('base', 'Base');
        final h = req('height', 'Perpendicular Height');
        areaSqm = b * h;
        formula = 'Area = Base × Perpendicular Height';
        break;

      case AreaShape.trapezoid:
      case AreaShape.trapezoidalLandPlot:
        final a = req('sideA', 'Parallel Side 1 (a)');
        final b = req('sideB', 'Parallel Side 2 (b)');
        final h = req('height', 'Perpendicular Height');
        areaSqm = 0.5 * (a + b) * h;
        formula = 'Area = ½ × (Parallel Side 1 + Parallel Side 2) × Height';
        break;

      case AreaShape.rhombus:
        final d1 = req('d1', 'Diagonal 1');
        final d2 = req('d2', 'Diagonal 2');
        areaSqm = 0.5 * d1 * d2;
        final side = 0.5 * math.sqrt(d1 * d1 + d2 * d2);
        perimeterM = 4 * side;
        formula = 'Area = ½ × Diagonal 1 × Diagonal 2';
        break;

      case AreaShape.kite:
        final d1 = req('d1', 'Diagonal 1');
        final d2 = req('d2', 'Diagonal 2');
        areaSqm = 0.5 * d1 * d2;
        formula = 'Area = ½ × Diagonal 1 × Diagonal 2';
        break;

      case AreaShape.circle:
        final r = req('radius', 'Radius');
        areaSqm = math.pi * r * r;
        perimeterM = 2 * math.pi * r;
        diagonalM = 2 * r;
        formula = 'Area = π × Radius²; Circumference = 2πr';
        break;

      case AreaShape.semicircle:
        final r = req('radius', 'Radius');
        areaSqm = 0.5 * math.pi * r * r;
        perimeterM = math.pi * r + 2 * r;
        diagonalM = 2 * r;
        formula = 'Area = ½ × π × Radius²';
        break;

      case AreaShape.quarterCircle:
        final r = req('radius', 'Radius');
        areaSqm = 0.25 * math.pi * r * r;
        perimeterM = 0.5 * math.pi * r + 2 * r;
        formula = 'Area = ¼ × π × Radius²';
        break;

      case AreaShape.ellipse:
        final a = req('majorAxis', 'Semi-Major Axis (a)');
        final b = req('minorAxis', 'Semi-Minor Axis (b)');
        areaSqm = math.pi * a * b;
        formula = 'Area = π × Semi-major Axis × Semi-minor Axis';
        break;

      case AreaShape.lShape:
        final l1 = req('l1', 'Outer Length');
        final w1 = req('w1', 'Outer Width');
        final l2 = req('l2', 'Cutout Length');
        final w2 = req('w2', 'Cutout Width');
        if (l2 >= l1 || w2 >= w1) {
          throw ArgumentError(
            'Cutout dimensions must be smaller than outer dimensions.',
          );
        }
        areaSqm = (l1 * w1) - (l2 * w2);
        perimeterM = 2 * (l1 + w1);
        formula = 'Area = (Outer L × Outer W) − (Cutout L × Cutout W)';
        break;

      case AreaShape.tShape:
        final topW = req('topW', 'Flange Width');
        final topT = req('topT', 'Flange Thickness');
        final stemW = req('stemW', 'Web Width');
        final stemH = req('stemH', 'Web Height');
        if (stemW > topW) {
          throw ArgumentError('Web width cannot exceed flange width.');
        }
        areaSqm = (topW * topT) + (stemW * stemH);
        perimeterM = 2 * (topW + topT + stemH);
        formula = 'Area = (Flange W × Flange T) + (Web W × Web H)';
        break;

      case AreaShape.uShape:
        final outerW = req('outerW', 'Outer Width');
        final outerH = req('outerH', 'Outer Height');
        final innerW = req('innerW', 'Inner Opening Width');
        final innerH = req('innerH', 'Inner Opening Depth');
        if (innerW >= outerW || innerH >= outerH) {
          throw ArgumentError(
            'Inner opening must be smaller than outer bounds.',
          );
        }
        areaSqm = (outerW * outerH) - (innerW * innerH);
        perimeterM = 2 * (outerW + outerH) + 2 * innerH;
        formula = 'Area = (Outer W × Outer H) − (Inner W × Inner H)';
        break;

      case AreaShape.triangularLandPlot:
        final a = req('sideA', 'Side A');
        final b = req('sideB', 'Side B');
        final c = req('sideC', 'Side C');
        if (a + b <= c || a + c <= b || b + c <= a) {
          throw ArgumentError(
            'Invalid triangle: sum of any two sides must exceed the third side.',
          );
        }
        final s = (a + b + c) / 2.0;
        areaSqm = math.sqrt(s * (s - a) * (s - b) * (s - c));
        perimeterM = a + b + c;
        formula = "Heron's Formula: s = (a+b+c)/2; Area = √[s(s−a)(s−b)(s−c)]";
        break;

      case AreaShape.fourSidedPlot:
        // Exact triangulation via measured diagonal dividing (a, b, d) and (c, s4, d).
        final a = req('sideA', 'Side A');
        final b = req('sideB', 'Side B');
        final c = req('sideC', 'Side C');
        final d4 = req('sideD', 'Side D');
        final diag = req('diagonal', 'Measured Diagonal (A-C)');
        if (a + b <= diag || a + diag <= b || b + diag <= a) {
          throw ArgumentError(
            'Triangle 1 (Sides A, B, Diagonal) violates triangle inequality.',
          );
        }
        if (c + d4 <= diag || c + diag <= d4 || d4 + diag <= c) {
          throw ArgumentError(
            'Triangle 2 (Sides C, D, Diagonal) violates triangle inequality.',
          );
        }
        final s1 = (a + b + diag) / 2.0;
        final s2 = (c + d4 + diag) / 2.0;
        final a1 = math.sqrt(s1 * (s1 - a) * (s1 - b) * (s1 - diag));
        final a2 = math.sqrt(s2 * (s2 - c) * (s2 - d4) * (s2 - diag));
        areaSqm = a1 + a2;
        perimeterM = a + b + c + d4;
        diagonalM = diag;
        formula = 'Triangulation: Area = Heron(A, B, Diag) + Heron(C, D, Diag)';
        break;

      case AreaShape.irregularPolygon:
        if (polygonPointsM.length < 3) {
          throw ArgumentError(
            'At least 3 (x, y) coordinate vertices are required.',
          );
        }
        double sum = 0;
        double perim = 0;
        for (var i = 0; i < polygonPointsM.length; i++) {
          final p1 = polygonPointsM[i];
          final p2 = polygonPointsM[(i + 1) % polygonPointsM.length];
          if (p1.$1.isNaN ||
              p1.$2.isNaN ||
              p1.$1.isInfinite ||
              p1.$2.isInfinite) {
            throw ArgumentError(
              'All polygon coordinates must be finite numbers.',
            );
          }
          sum += (p1.$1 * p2.$2) - (p2.$1 * p1.$2);
          final dx = p2.$1 - p1.$1;
          final dy = p2.$2 - p1.$2;
          perim += math.sqrt(dx * dx + dy * dy);
        }
        areaSqm = 0.5 * sum.abs();
        if (areaSqm <= 0) {
          throw ArgumentError(
            'Polygon vertices are collinear and enclose zero area.',
          );
        }
        perimeterM = perim;
        formula = 'Shoelace Formula: Area = ½ |Σ(xᵢyᵢ₊₁ − xᵢ₊₁yᵢ)|';
        break;
    }

    // Touch optNonNeg to ensure clean lint if unused.
    optNonNeg('_unused', 'unused');

    return AreaShapeResult(
      shape: shape,
      areaSqm: areaSqm,
      areaSqft: areaSqm / unitFactors['AREA']!['sqft']!,
      perimeterM: perimeterM,
      diagonalM: diagonalM,
      formula: formula,
    );
  }

  /// 7. Volume Calculator for 15 3D Shapes (inputs in metres).
  static VolumeShapeResult calculateShapeVolume({
    required VolumeShape shape,
    Map<String, double> inputsM = const {},
  }) {
    double req(String key, String label) {
      final v = inputsM[key];
      if (v == null || v.isNaN || v.isInfinite || v <= 0) {
        throw ArgumentError('$label must be greater than 0.');
      }
      return v;
    }

    double volumeCum;
    double? spaceDiagonalM;
    String formula;

    switch (shape) {
      case VolumeShape.cube:
        final s = req('side', 'Side');
        volumeCum = s * s * s;
        spaceDiagonalM = s * math.sqrt(3);
        formula = 'Volume = Side³; Space Diagonal = Side × √3';
        break;

      case VolumeShape.cuboid:
      case VolumeShape.rectangularPrism:
        final l = req('length', 'Length');
        final w = req('width', 'Width');
        final h = req('height', 'Height');
        volumeCum = l * w * h;
        spaceDiagonalM = math.sqrt(l * l + w * w + h * h);
        formula = 'Volume = L × W × H; Space Diagonal = √(L² + W² + H²)';
        break;

      case VolumeShape.squarePrism:
        final s = req('side', 'Base Side');
        final h = req('height', 'Height');
        volumeCum = s * s * h;
        spaceDiagonalM = math.sqrt(2 * s * s + h * h);
        formula = 'Volume = Side² × Height';
        break;

      case VolumeShape.cylinder:
        final r = req('radius', 'Radius');
        final h = req('height', 'Height');
        volumeCum = math.pi * r * r * h;
        formula = 'Volume = π × Radius² × Height';
        break;

      case VolumeShape.hollowCylinder:
        final ro = req('outerRadius', 'Outer Radius (R)');
        final ri = req('innerRadius', 'Inner Radius (r)');
        final h = req('height', 'Height');
        if (ri >= ro) {
          throw ArgumentError(
            'Inner radius must be strictly less than outer radius.',
          );
        }
        volumeCum = math.pi * h * (ro * ro - ri * ri);
        formula = 'Volume = π × Height × (R² − r²)';
        break;

      case VolumeShape.cone:
        final r = req('radius', 'Radius');
        final h = req('height', 'Height');
        volumeCum = (1.0 / 3.0) * math.pi * r * r * h;
        formula = 'Volume = ⅓ × π × Radius² × Height';
        break;

      case VolumeShape.frustumCone:
        final r1 = req('bottomRadius', 'Bottom Radius (R)');
        final r2 = req('topRadius', 'Top Radius (r)');
        final h = req('height', 'Height');
        volumeCum = (1.0 / 3.0) * math.pi * h * (r1 * r1 + r2 * r2 + r1 * r2);
        formula = 'Volume = ⅓ × π × Height × (R² + r² + R·r)';
        break;

      case VolumeShape.sphere:
        final r = req('radius', 'Radius');
        volumeCum = (4.0 / 3.0) * math.pi * r * r * r;
        formula = 'Volume = (4/3) × π × Radius³';
        break;

      case VolumeShape.hemisphere:
        final r = req('radius', 'Radius');
        volumeCum = (2.0 / 3.0) * math.pi * r * r * r;
        formula = 'Volume = (2/3) × π × Radius³';
        break;

      case VolumeShape.triangularPrism:
        final b = req('base', 'Triangle Base');
        final th = req('triHeight', 'Triangle Height');
        final l = req('length', 'Prism Length');
        volumeCum = 0.5 * b * th * l;
        formula = 'Volume = (½ × Base × Tri-Height) × Length';
        break;

      case VolumeShape.pyramid:
        final bl = req('baseLength', 'Base Length');
        final bw = req('baseWidth', 'Base Width');
        final h = req('height', 'Height');
        volumeCum = (1.0 / 3.0) * (bl * bw) * h;
        formula = 'Volume = ⅓ × Base Area × Height';
        break;

      case VolumeShape.frustumPyramid:
        final a1 = req('bottomArea', 'Bottom Base Area (A₁ in m²)');
        final a2 = req('topArea', 'Top Area (A₂ in m²)');
        final h = req('height', 'Height');
        volumeCum = (1.0 / 3.0) * h * (a1 + a2 + math.sqrt(a1 * a2));
        formula = 'Volume = ⅓ × Height × (A₁ + A₂ + √(A₁·A₂))';
        break;

      case VolumeShape.irregularExcavation:
        // Average-End-Area method between two cross-sections.
        final w1 = req('w1', 'Section 1 Width');
        final d1 = req('d1', 'Section 1 Depth');
        final w2 = req('w2', 'Section 2 Width');
        final d2 = req('d2', 'Section 2 Depth');
        final l = req('length', 'Trench Length');
        final a1 = w1 * d1;
        final a2 = w2 * d2;
        volumeCum = ((a1 + a2) / 2.0) * l;
        formula = 'Average-End-Area: V = ((A₁ + A₂) / 2) × Length';
        break;

      case VolumeShape.combinedConcreteVolume:
        final l1 = req('l1', 'Part 1 Length');
        final w1 = req('w1', 'Part 1 Width');
        final h1 = req('h1', 'Part 1 Depth');
        final l2 = req('l2', 'Part 2 Length');
        final w2 = req('w2', 'Part 2 Width');
        final h2 = req('h2', 'Part 2 Depth');
        volumeCum = (l1 * w1 * h1) + (l2 * w2 * h2);
        formula = 'Combined Volume = (L₁×W₁×H₁) + (L₂×W₂×H₂)';
        break;
    }

    return VolumeShapeResult(
      shape: shape,
      volumeCum: volumeCum,
      volumeCft: volumeCum / unitFactors['VOLUME']!['cft']!,
      spaceDiagonalM: spaceDiagonalM,
      formula: formula,
    );
  }

  /// 8. Concrete & Construction Element Volume + Mix Breakdown.
  static ConstructionConcreteResult calculateConstructionConcrete({
    required ConstructionElement element,
    required Map<String, double> inputsM,
    required String grade,
    double dryFactor = 1.54,
    double waterCementRatio = 0.50,
    int quantity = 1,
  }) {
    if (quantity <= 0) {
      throw ArgumentError('Quantity must be at least 1.');
    }
    double req(String key, String label) {
      final v = inputsM[key];
      if (v == null || v.isNaN || v.isInfinite || v <= 0) {
        throw ArgumentError('$label must be greater than 0.');
      }
      return v;
    }

    double unitVol;
    String formula;
    switch (element) {
      case ConstructionElement.slab:
        final l = req('length', 'Length');
        final w = req('width', 'Width');
        final t = req('thickness', 'Thickness');
        unitVol = l * w * t;
        formula = 'Slab Volume = Length × Width × Thickness';
        break;
      case ConstructionElement.beam:
        final b = req('breadth', 'Breadth');
        final d = req('depth', 'Depth');
        final l = req('length', 'Length');
        unitVol = b * d * l;
        formula = 'Beam Volume = Breadth × Depth × Length';
        break;
      case ConstructionElement.column:
        final w = req('width', 'Width');
        final d = req('depth', 'Depth');
        final h = req('height', 'Height');
        unitVol = w * d * h;
        formula = 'Column Volume = Width × Depth × Height';
        break;
      case ConstructionElement.rectangularFooting:
        final l = req('length', 'Length');
        final w = req('width', 'Width');
        final t = req('thickness', 'Thickness');
        unitVol = l * w * t;
        formula = 'Rectangular Footing = Length × Width × Thickness';
        break;
      case ConstructionElement.circularFooting:
        final r = req('radius', 'Radius');
        final t = req('thickness', 'Thickness');
        unitVol = math.pi * r * r * t;
        formula = 'Circular Footing = π × Radius² × Thickness';
        break;
      case ConstructionElement.trapezoidalExcavation:
        final bw = req('bottomWidth', 'Bottom Width');
        final tw = req('topWidth', 'Top Width');
        final d = req('depth', 'Depth');
        final l = req('length', 'Length');
        unitVol = 0.5 * (bw + tw) * d * l;
        formula =
            'Trapezoidal Excavation = ½ × (Bottom W + Top W) × Depth × Length';
        break;
      case ConstructionElement.directVolume:
        unitVol = req('volume', 'Wet Volume (m³)');
        formula = 'Direct Wet Concrete Volume';
        break;
    }

    final wetVol = unitVol * quantity;
    final mix = calculateMix(
      isConcrete: true,
      gradeOrRatio: grade,
      wetVolumeCum: wetVol,
      customDryFactor: dryFactor,
      waterCementRatio: waterCementRatio,
    );
    return ConstructionConcreteResult(
      element: element,
      wetVolumeCum: wetVol,
      wetVolumeCft: wetVol / unitFactors['VOLUME']!['cft']!,
      mix: mix,
      grade: grade,
      dryFactor: dryFactor,
      waterCementRatio: waterCementRatio,
      formula: formula,
    );
  }
}

enum DiagonalMode {
  rectangle('Rectangle Diagonal', '√(L² + W²)'),
  square('Square Diagonal', 's × √2'),
  cuboidSpace('Cuboid Space Diagonal', '√(L² + W² + H²)'),
  triangleSas('Triangle (2 Sides + Angle)', 'Law of Cosines');

  const DiagonalMode(this.label, this.subtitle);
  final String label;
  final String subtitle;
}

enum AreaShape {
  square('Square', 'Basic Shapes'),
  rectangle('Rectangle', 'Basic Shapes'),
  triangle('Triangle', 'Basic Shapes'),
  rightTriangle('Right-Angled Triangle', 'Basic Shapes'),
  equilateralTriangle('Equilateral Triangle', 'Basic Shapes'),
  parallelogram('Parallelogram', 'Basic Shapes'),
  trapezoid('Trapezoid', 'Basic Shapes'),
  rhombus('Rhombus', 'Basic Shapes'),
  kite('Kite', 'Basic Shapes'),
  circle('Circle', 'Basic Shapes'),
  semicircle('Semicircle', 'Basic Shapes'),
  quarterCircle('Quarter Circle', 'Basic Shapes'),
  ellipse('Ellipse', 'Basic Shapes'),
  rectangularLand('Rectangular Land', 'Land Shapes'),
  squareLand('Square Land', 'Land Shapes'),
  triangularLandPlot('Triangular Land', 'Land Shapes'),
  trapezoidalLandPlot('Trapezoidal Land', 'Land Shapes'),
  fourSidedPlot('Four-Sided Land Plot', 'Land Shapes'),
  irregularPolygon('Irregular Land Plot', 'Land Shapes'),
  lShape('L-Shape Land', 'Land Shapes'),
  tShape('T-Shape Land', 'Land Shapes'),
  uShape('U-Shape Land', 'Land Shapes');

  const AreaShape(this.label, this.category);
  final String label;
  final String category;
}

enum VolumeShape {
  cube('Cube', 'Prisms & Cubes'),
  cuboid('Cuboid', 'Prisms & Cubes'),
  rectangularPrism('Rectangular Prism', 'Prisms & Cubes'),
  squarePrism('Square Prism', 'Prisms & Cubes'),
  triangularPrism('Triangular Prism', 'Prisms & Cubes'),
  cylinder('Cylinder', 'Cylinders & Spheres'),
  hollowCylinder('Hollow Cylinder', 'Cylinders & Spheres'),
  sphere('Sphere', 'Cylinders & Spheres'),
  hemisphere('Hemisphere', 'Cylinders & Spheres'),
  cone('Cone', 'Cones & Pyramids'),
  frustumCone('Frustum of Cone', 'Cones & Pyramids'),
  pyramid('Pyramid', 'Cones & Pyramids'),
  frustumPyramid('Frustum of Pyramid', 'Cones & Pyramids'),
  irregularExcavation('Irregular Excavation', 'Site & Combined'),
  combinedConcreteVolume('Combined Concrete Vol', 'Site & Combined');

  const VolumeShape(this.label, this.category);
  final String label;
  final String category;
}

enum ConstructionElement {
  slab('Slab'),
  beam('Beam'),
  column('Column'),
  rectangularFooting('Rectangular Footing'),
  circularFooting('Circular Footing'),
  trapezoidalExcavation('Trapezoidal Excavation'),
  directVolume('Direct Wet Volume');

  const ConstructionElement(this.label);
  final String label;
}

class RebarResult {
  const RebarResult({
    required this.unitWeightKgPerM,
    required this.netWeightKg,
    required this.grossWeightKg,
    required this.bars12m,
  });

  final double unitWeightKgPerM;
  final double netWeightKg;
  final double grossWeightKg;
  final int bars12m;
}

class MixResult {
  const MixResult({
    required this.dryVolumeCum,
    required this.cementBags,
    required this.sandCum,
    required this.sandCft,
    required this.aggregateCum,
    this.waterLitres = 0,
  });

  final double dryVolumeCum;
  final int cementBags;
  final double sandCum;
  final double sandCft;
  final double aggregateCum;
  final double waterLitres;
}

class AreaVolumeTilesResult {
  const AreaVolumeTilesResult({
    required this.areaSqm,
    required this.areaSqft,
    this.volumeCum,
    this.volumeCft,
    this.grossTiles,
    this.boxesNeeded,
  });

  final double areaSqm;
  final double areaSqft;
  final double? volumeCum;
  final double? volumeCft;
  final int? grossTiles;
  final int? boxesNeeded;
}

class DiagonalResult {
  const DiagonalResult({
    required this.diagonal,
    required this.angleADeg,
    required this.angleBDeg,
    required this.rectArea,
    required this.unit,
  });

  final double diagonal;
  final double angleADeg;
  final double angleBDeg;
  final double rectArea;
  final String unit;
}

class ExtendedDiagonalResult {
  const ExtendedDiagonalResult({
    required this.primaryLabel,
    required this.primaryValue,
    required this.unit,
    required this.secondaryRows,
    required this.formula,
  });

  final String primaryLabel;
  final double primaryValue;
  final String unit;
  final List<(String, String)> secondaryRows;
  final String formula;
}

class UnitConversionResult {
  const UnitConversionResult({
    required this.category,
    required this.fromUnit,
    required this.toUnit,
    required this.inputValue,
    required this.convertedValue,
    required this.multiplier,
    required this.formula,
  });

  final String category;
  final String fromUnit;
  final String toUnit;
  final double inputValue;
  final double convertedValue;
  final double multiplier;
  final String formula;
}

class AreaShapeResult {
  const AreaShapeResult({
    required this.shape,
    required this.areaSqm,
    required this.areaSqft,
    this.perimeterM,
    this.diagonalM,
    required this.formula,
  });

  final AreaShape shape;
  final double areaSqm;
  final double areaSqft;
  final double? perimeterM;
  final double? diagonalM;
  final String formula;
}

class VolumeShapeResult {
  const VolumeShapeResult({
    required this.shape,
    required this.volumeCum,
    required this.volumeCft,
    this.spaceDiagonalM,
    required this.formula,
  });

  final VolumeShape shape;
  final double volumeCum;
  final double volumeCft;
  final double? spaceDiagonalM;
  final String formula;
}

class ConstructionConcreteResult {
  const ConstructionConcreteResult({
    required this.element,
    required this.wetVolumeCum,
    required this.wetVolumeCft,
    required this.mix,
    required this.grade,
    required this.dryFactor,
    required this.waterCementRatio,
    required this.formula,
  });

  final ConstructionElement element;
  final double wetVolumeCum;
  final double wetVolumeCft;
  final MixResult mix;
  final String grade;
  final double dryFactor;
  final double waterCementRatio;
  final String formula;
}
