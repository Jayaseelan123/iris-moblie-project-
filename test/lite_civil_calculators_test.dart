import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/calculators/civil_calculator_engine.dart';
import 'package:fudho_app/features/lite/calculators/civil_calculator_engine_ext.dart';
import 'package:fudho_app/features/lite/calculators/civil_calculator_screens.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/screens/lite_calculators_screen.dart';
import 'package:provider/provider.dart';

void main() {
  group('CivilCalculatorEngine pure deterministic formulas', () {
    test('1-3. Rebar unit weight, gross weight with wastage, and 12m bars', () {
      final res = CivilCalculatorEngine.calculateRebar(
        diameterMm: 16,
        lengthM: 12,
        quantity: 20,
        wastagePct: 5,
      );
      expect(res.unitWeightKgPerM, closeTo(1.5783, 0.0001));
      expect(res.grossWeightKg, closeTo(397.73, 0.01));
      expect(res.bars12m, 21);
    });

    test(
      '4-6. Concrete (1.54x) & Mortar (1.33x) dry-volume and material splits',
      () {
        final m20 = CivilCalculatorEngine.calculateMix(
          isConcrete: true,
          gradeOrRatio: 'M20',
          wetVolumeCum: 10,
        );
        expect(m20.dryVolumeCum, closeTo(15.4, 0.001));
        expect(m20.cementBags, 81);
        expect(m20.sandCum, closeTo(4.2, 0.01));
        expect(m20.sandCft, closeTo(148.32, 0.05));
        expect(m20.aggregateCum, closeTo(8.4, 0.01));

        final m15 = CivilCalculatorEngine.calculateMix(
          isConcrete: true,
          gradeOrRatio: 'M15',
          wetVolumeCum: 1,
        );
        expect(m15.cementBags, greaterThan(0));
        expect(m15.cementBags, lessThan(m20.cementBags));

        final mortar = CivilCalculatorEngine.calculateMix(
          isConcrete: false,
          gradeOrRatio: '1:4',
          wetVolumeCum: 10,
        );
        expect(mortar.dryVolumeCum, closeTo(13.3, 0.001));
        expect(mortar.aggregateCum, 0);
        expect(mortar.cementBags, greaterThan(0));
      },
    );

    test('7-9. Area, sqft conversion, Volume, and Tile box rounding', () {
      final area = CivilCalculatorEngine.calculateAreaVolumeTiles(
        mode: 'AREA',
        lengthM: 5,
        widthM: 4,
      );
      expect(area.areaSqm, closeTo(20, 0.001));
      expect(area.areaSqft, closeTo(215.28, 0.01));

      final vol = CivilCalculatorEngine.calculateAreaVolumeTiles(
        mode: 'VOLUME',
        lengthM: 5,
        widthM: 4,
        depthM: 1.5,
      );
      expect(vol.volumeCum, closeTo(30, 0.001));

      final tiles = CivilCalculatorEngine.calculateAreaVolumeTiles(
        mode: 'TILES',
        lengthM: 5,
        widthM: 4,
        tileLengthMm: 600,
        tileWidthMm: 600,
        tilesPerBox: 4,
        wastagePct: 10,
      );
      expect(tiles.grossTiles, 62);
      expect(tiles.boxesNeeded, 16);
    });

    test('10-12. 90° Diagonal hypotenuse, angles, and rectangle area', () {
      final diag = CivilCalculatorEngine.calculateDiagonal(
        sideA: 3,
        sideB: 4,
        unit: 'm',
      );
      expect(diag.diagonal, closeTo(5, 0.0001));
      expect(diag.angleADeg, closeTo(36.87, 0.01));
      expect(diag.angleBDeg, closeTo(53.13, 0.01));
      expect(diag.rectArea, closeTo(12, 0.0001));
    });

    test('14-18. Length, Area (gunta/cent/acre), Volume (brass/cft/litre), and Weight conversions', () {
      expect(
        CivilCalculatorEngine.convertUnit(
          category: 'LENGTH',
          fromUnit: 'm',
          toUnit: 'ft',
          value: 1,
        ),
        closeTo(3.28084, 0.0001),
      );
      expect(
        CivilCalculatorEngine.convertUnit(
          category: 'AREA',
          fromUnit: 'acre',
          toUnit: 'gunta',
          value: 1,
        ),
        closeTo(40, 0.0001),
      );
      expect(
        CivilCalculatorEngine.convertUnit(
          category: 'AREA',
          fromUnit: 'acre',
          toUnit: 'cent',
          value: 1,
        ),
        closeTo(100, 0.0001),
      );
      expect(
        CivilCalculatorEngine.convertUnit(
          category: 'VOLUME',
          fromUnit: 'brass',
          toUnit: 'cft',
          value: 1,
        ),
        closeTo(100, 0.0001),
      );
      expect(
        CivilCalculatorEngine.convertUnit(
          category: 'VOLUME',
          fromUnit: 'brass',
          toUnit: 'cum',
          value: 1,
        ),
        closeTo(2.8317, 0.0001),
      );
      expect(
        CivilCalculatorEngine.convertUnit(
          category: 'VOLUME',
          fromUnit: 'brass',
          toUnit: 'litre',
          value: 1,
        ),
        closeTo(2831.6847, 0.001),
      );
      expect(
        CivilCalculatorEngine.convertUnit(
          category: 'WEIGHT',
          fromUnit: '50kg cement bag',
          toUnit: 'MT',
          value: 20,
        ),
        closeTo(1, 0.0001),
      );
      expect(
        CivilCalculatorEngine.convertUnit(
          category: 'WEIGHT',
          fromUnit: 'quintal',
          toUnit: 'kg',
          value: 1,
        ),
        closeTo(100, 0.0001),
      );
    });

    test('19. Invalid inputs throw ArgumentError cleanly', () {
      expect(
        () => CivilCalculatorEngine.calculateRebar(
          diameterMm: 16,
          lengthM: 0,
          quantity: 10,
          wastagePct: 5,
        ),
        throwsArgumentError,
      );
      expect(
        () => CivilCalculatorEngine.calculateMix(
          isConcrete: true,
          gradeOrRatio: 'M99',
          wetVolumeCum: 1,
        ),
        throwsArgumentError,
      );
      expect(
        () => CivilCalculatorEngine.convertUnit(
          category: 'LENGTH',
          fromUnit: 'm',
          toUnit: 'kg',
          value: 1,
        ),
        throwsArgumentError,
      );
    });

    test('20. All 20 Area shapes & land triangulation formulas', () {
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.square,
          inputsM: {'side': 4},
        ).areaSqm,
        closeTo(16, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.rectangle,
          inputsM: {'length': 5, 'width': 3},
        ).diagonalM,
        closeTo(5.83095, 1e-4),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.triangle,
          inputsM: {'base': 6, 'height': 4},
        ).areaSqm,
        closeTo(12, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.rightTriangle,
          inputsM: {'base': 3, 'height': 4},
        ).diagonalM,
        closeTo(5, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.equilateralTriangle,
          inputsM: {'side': 2},
        ).areaSqm,
        closeTo(1.73205, 1e-4),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.parallelogram,
          inputsM: {'base': 7, 'height': 3},
        ).areaSqm,
        closeTo(21, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.trapezoid,
          inputsM: {'sideA': 4, 'sideB': 6, 'height': 5},
        ).areaSqm,
        closeTo(25, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.rhombus,
          inputsM: {'d1': 8, 'd2': 6},
        ).areaSqm,
        closeTo(24, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.kite,
          inputsM: {'d1': 10, 'd2': 4},
        ).areaSqm,
        closeTo(20, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.circle,
          inputsM: {'radius': 2},
        ).areaSqm,
        closeTo(12.56637, 1e-4),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.semicircle,
          inputsM: {'radius': 2},
        ).areaSqm,
        closeTo(6.28318, 1e-4),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.quarterCircle,
          inputsM: {'radius': 2},
        ).areaSqm,
        closeTo(3.14159, 1e-4),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.ellipse,
          inputsM: {'majorAxis': 5, 'minorAxis': 3},
        ).areaSqm,
        closeTo(47.12389, 1e-4),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.lShape,
          inputsM: {'l1': 10, 'w1': 8, 'l2': 4, 'w2': 3},
        ).areaSqm,
        closeTo(68, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.tShape,
          inputsM: {'topW': 8, 'topT': 2, 'stemW': 2, 'stemH': 6},
        ).areaSqm,
        closeTo(28, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.uShape,
          inputsM: {'outerW': 10, 'outerH': 8, 'innerW': 4, 'innerH': 5},
        ).areaSqm,
        closeTo(60, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.triangularLandPlot,
          inputsM: {'sideA': 3, 'sideB': 4, 'sideC': 5},
        ).areaSqm,
        closeTo(6, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.fourSidedPlot,
          inputsM: {
            'sideA': 3,
            'sideB': 4,
            'sideC': 3,
            'sideD': 4,
            'diagonal': 5,
          },
        ).areaSqm,
        closeTo(12, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.irregularPolygon,
          polygonPointsM: const [(0, 0), (4, 0), (4, 3), (0, 3)],
        ).areaSqm,
        closeTo(12, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.trapezoidalLandPlot,
          inputsM: {'sideA': 10, 'sideB': 14, 'height': 6},
        ).areaSqm,
        closeTo(72, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.rectangularLand,
          inputsM: {'length': 12, 'width': 8},
        ).areaSqm,
        closeTo(96, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.squareLand,
          inputsM: {'side': 9},
        ).areaSqm,
        closeTo(81, 1e-6),
      );
    });

    test('21. All 15 Volume shapes & invalid geometry checks', () {
      expect(
        CivilCalculatorEngine.calculateShapeVolume(
          shape: VolumeShape.cube,
          inputsM: {'side': 3},
        ).volumeCum,
        closeTo(27, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeVolume(
          shape: VolumeShape.cuboid,
          inputsM: {'length': 3, 'width': 4, 'height': 12},
        ).spaceDiagonalM,
        closeTo(13, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeVolume(
          shape: VolumeShape.cylinder,
          inputsM: {'radius': 2, 'height': 5},
        ).volumeCum,
        closeTo(62.83185, 1e-4),
      );
      expect(
        CivilCalculatorEngine.calculateShapeVolume(
          shape: VolumeShape.hollowCylinder,
          inputsM: {'outerRadius': 3, 'innerRadius': 2, 'height': 5},
        ).volumeCum,
        closeTo(78.5398, 1e-3),
      );
      expect(
        CivilCalculatorEngine.calculateShapeVolume(
          shape: VolumeShape.cone,
          inputsM: {'radius': 3, 'height': 4},
        ).volumeCum,
        closeTo(37.6991, 1e-3),
      );
      expect(
        CivilCalculatorEngine.calculateShapeVolume(
          shape: VolumeShape.frustumCone,
          inputsM: {'bottomRadius': 3, 'topRadius': 1, 'height': 6},
        ).volumeCum,
        closeTo(81.6814, 1e-3),
      );
      expect(
        CivilCalculatorEngine.calculateShapeVolume(
          shape: VolumeShape.sphere,
          inputsM: {'radius': 3},
        ).volumeCum,
        closeTo(113.0973, 1e-3),
      );
      expect(
        CivilCalculatorEngine.calculateShapeVolume(
          shape: VolumeShape.hemisphere,
          inputsM: {'radius': 3},
        ).volumeCum,
        closeTo(56.5487, 1e-3),
      );
      expect(
        CivilCalculatorEngine.calculateShapeVolume(
          shape: VolumeShape.triangularPrism,
          inputsM: {'base': 3, 'triHeight': 4, 'length': 10},
        ).volumeCum,
        closeTo(60, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeVolume(
          shape: VolumeShape.pyramid,
          inputsM: {'baseLength': 3, 'baseWidth': 4, 'height': 6},
        ).volumeCum,
        closeTo(24, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeVolume(
          shape: VolumeShape.frustumPyramid,
          inputsM: {'bottomArea': 16, 'topArea': 4, 'height': 3},
        ).volumeCum,
        closeTo(28, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeVolume(
          shape: VolumeShape.irregularExcavation,
          inputsM: {'w1': 2, 'd1': 1, 'w2': 4, 'd2': 2, 'length': 10},
        ).volumeCum,
        closeTo(50, 1e-6),
      );
      expect(
        CivilCalculatorEngine.calculateShapeVolume(
          shape: VolumeShape.combinedConcreteVolume,
          inputsM: {'l1': 2, 'w1': 2, 'h1': 1, 'l2': 1, 'w2': 1, 'h2': 3},
        ).volumeCum,
        closeTo(7, 1e-6),
      );

      // Invalid hollow cylinder (inner >= outer) and triangle inequality
      expect(
        () => CivilCalculatorEngine.calculateShapeVolume(
          shape: VolumeShape.hollowCylinder,
          inputsM: {'outerRadius': 2, 'innerRadius': 3, 'height': 5},
        ),
        throwsArgumentError,
      );
      expect(
        () => CivilCalculatorEngine.calculateShapeArea(
          shape: AreaShape.triangularLandPlot,
          inputsM: {'sideA': 1, 'sideB': 2, 'sideC': 10},
        ),
        throwsArgumentError,
      );
    });

    test('22. Extended Diagonal, Indian Land Units & Concrete Construction', () {
      final sqDiag = CivilCalculatorEngine.calculateExtendedDiagonal(
        mode: DiagonalMode.square,
        unit: 'm',
        a: 10,
      );
      expect(sqDiag.primaryValue, closeTo(14.1421, 1e-3));

      final cuboidDiag = CivilCalculatorEngine.calculateExtendedDiagonal(
        mode: DiagonalMode.cuboidSpace,
        unit: 'm',
        a: 3,
        b: 4,
        c: 12,
      );
      expect(cuboidDiag.primaryValue, closeTo(13, 1e-6));

      final sas = CivilCalculatorEngine.calculateExtendedDiagonal(
        mode: DiagonalMode.triangleSas,
        unit: 'm',
        a: 3,
        b: 4,
        angleDeg: 90,
      );
      expect(sas.primaryValue, closeTo(5, 1e-6));

      // Indian Land: 1 ground = 2400 sqft, 1 hectare = 10000 m², 1 yd³ = 27 cft
      expect(
        CivilCalculatorEngine.convertUnit(
          category: 'AREA',
          fromUnit: 'ground',
          toUnit: 'sqft',
          value: 1,
        ),
        closeTo(2400, 1e-4),
      );
      expect(
        CivilCalculatorEngine.convertUnit(
          category: 'AREA',
          fromUnit: 'hectare',
          toUnit: 'm²',
          value: 1,
        ),
        closeTo(10000, 1e-4),
      );
      expect(
        CivilCalculatorEngine.convertUnit(
          category: 'VOLUME',
          fromUnit: 'yd³',
          toUnit: 'cft',
          value: 1,
        ),
        closeTo(27, 1e-4),
      );

      final slab = CivilCalculatorEngine.calculateConstructionConcrete(
        element: ConstructionElement.slab,
        inputsM: {'length': 5, 'width': 4, 'thickness': 0.15},
        grade: 'M20',
      );
      expect(slab.wetVolumeCum, closeTo(3.0, 1e-6));
      expect(slab.mix.cementBags, greaterThan(20));

      final circFooting = CivilCalculatorEngine.calculateConstructionConcrete(
        element: ConstructionElement.circularFooting,
        inputsM: {'radius': 1, 'thickness': 0.5},
        grade: 'M20',
      );
      expect(circFooting.wetVolumeCum, closeTo(1.5708, 1e-3));
    });
  });

  testWidgets(
    'Civil Engineering Calculators renders 6 separate tiles without overflow and navigates independently',
    (tester) async {
      final state = AppState();
      addTearDown(state.dispose);

      for (final size in [
        const Size(320, 640),
        const Size(360, 800),
        const Size(412, 915),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: const MaterialApp(
              home: LiteCalculatorsScreen(
                persona: LitePersona.organizationAdmin,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);

      expect(find.text('Deterministic Pure Math · Zero AI'), findsOneWidget);
      expect(find.text('Civil Engineering Calculators'), findsOneWidget);
      expect(find.text('Length & Diagonal Calculator'), findsOneWidget);
      expect(find.text('Area Calculator'), findsOneWidget);
      expect(find.text('Volume Calculator'), findsOneWidget);
      expect(find.text('Concrete & Construction Calculator'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Indian Civil Unit Converter'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Weight & Material Calculator'), findsOneWidget);
      expect(find.text('Indian Civil Unit Converter'), findsOneWidget);

      // Navigate into Area Calculator and verify single grouped Select Shape dropdown
      await tester.scrollUntilVisible(
        find.text('Area Calculator'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Area Calculator'));
      await tester.pumpAndSettle();
      expect(find.text('Select Shape'), findsOneWidget);
      expect(find.text('Basic Shapes (13)'), findsNothing);
      expect(find.text('Combined & Land Shapes (7)'), findsNothing);
      expect(find.byType(ChoiceChip), findsNothing);

      // Open the single dropdown and verify Basic Shapes + Land Shapes groups inside it
      await tester.tap(find.byType(DropdownButtonFormField<AreaShape>));
      await tester.pumpAndSettle();
      expect(find.text('Basic Shapes'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Rectangular Land'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Land Shapes'), findsOneWidget);
      expect(find.text('Rectangular Land'), findsWidgets);

      // Select Rectangular Land from the dropdown and verify dynamic inputs & calculation
      await tester.tap(find.text('Rectangular Land').last);
      await tester.pumpAndSettle();
      expect(find.text('Length (m)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Width (m)'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Width (m)'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Calculate'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Calculate'), findsOneWidget);
      expect(find.text('Reset'), findsOneWidget);
    },
  );

  testWidgets(
    'IndianUnitConverterScreen renders at 320px width without DropdownButtonFormField overflow',
    (tester) async {
      final state = AppState();
      addTearDown(state.dispose);

      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: IndianUnitConverterScreen(
              persona: LitePersona.organizationAdmin,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('WEIGHT'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  group('CivilExtendedCalculators deterministic engineering formulas', () {
    test('calculateSlopeGradient computes %, angle, and 1:N ratio', () {
      final res = CivilExtendedCalculators.calculateSlopeGradient(
        riseM: 1.5,
        runM: 10.0,
      );
      expect(res.primaryLabel, 'Gradient (%)');
      expect(res.primaryValue, '15.00 %');
      expect(res.secondaryValue, contains('1 : 6.67'));
      expect(res.steps.length, 3);

      expect(
        () => CivilExtendedCalculators.calculateSlopeGradient(
          riseM: 1.0,
          runM: 0,
        ),
        throwsArgumentError,
      );
    });

    test('calculateBrickwork computes brick count, mortar, cement & sand', () {
      final res = CivilExtendedCalculators.calculateBrickwork(
        wallLengthM: 5.0,
        wallHeightM: 3.0,
        wallThicknessM: 0.23,
        brickLengthMm: 190,
        brickWidthMm: 90,
        brickHeightMm: 90,
        deductionAreaM2: 1.5,
      );
      expect(res.primaryLabel, 'Units Required (incl. wastage)');
      expect(res.primaryValue, endsWith('nos'));
      expect(res.secondaryLabel, 'Cement & Sand');
      expect(res.steps.any((s) => s.contains('3.105 m³')), isTrue);

      expect(
        () => CivilExtendedCalculators.calculateBrickwork(
          wallLengthM: 0,
          wallHeightM: 3,
          wallThicknessM: 0.23,
          brickLengthMm: 190,
          brickWidthMm: 90,
          brickHeightMm: 90,
        ),
        throwsArgumentError,
      );
    });

    test('calculatePlasterPaint computes mortar, putty, and paint litres', () {
      final res = CivilExtendedCalculators.calculatePlasterPaint(
        areaM2: 100,
        deductionAreaM2: 10,
      );
      expect(res.primaryLabel, 'Cement & Sand');
      expect(res.secondaryLabel, 'Putty & Paint');
      expect(res.secondaryValue, contains('paint'));
      expect(res.steps.any((s) => s.contains('90.00 m²')), isTrue);

      expect(
        () => CivilExtendedCalculators.calculatePlasterPaint(
          areaM2: 10,
          deductionAreaM2: 10,
        ),
        throwsArgumentError,
      );
    });

    test('calculateBbsEntry computes cut length and steel weight', () {
      final res = CivilExtendedCalculators.calculateBbsEntry(
        barMark: 'B1',
        memberType: 'Beam',
        shape: 'rect_stirrup',
        diameterMm: 8,
        spanAMm: 300,
        spanBMm: 450,
        coverMm: 25,
        numBars: 10,
      );
      expect(res.primaryLabel, 'Total BBS Weight');
      expect(res.primaryValue, endsWith('kg'));
      expect(res.secondaryLabel, 'Cutting Length / Bar');
      expect(res.isDesignEstimateWarning, isTrue);

      expect(
        () => CivilExtendedCalculators.calculateBbsEntry(
          barMark: 'B1',
          memberType: 'Beam',
          shape: 'straight',
          diameterMm: 0,
          spanAMm: 3000,
        ),
        throwsArgumentError,
      );
    });

    test('calculateStaircase computes risers, treads, and concrete volume', () {
      final res = CivilExtendedCalculators.calculateStaircase(
        floorHeightM: 3.0,
        riserMm: 150,
        treadMm: 250,
        widthM: 1.2,
        waistThicknessMm: 150,
      );
      expect(res.primaryLabel, 'Total Concrete Volume');
      expect(res.primaryValue, endsWith('m³'));
      expect(res.secondaryValue, contains('20 R / 19 T'));
      expect(res.isDesignEstimateWarning, isTrue);

      expect(
        () => CivilExtendedCalculators.calculateStaircase(
          floorHeightM: -3.0,
          riserMm: 150,
          treadMm: 250,
          widthM: 1.2,
          waistThicknessMm: 150,
        ),
        throwsArgumentError,
      );
    });

    test('calculateEarthworkCompaction computes bank, loose & compacted volumes', () {
      final res = CivilExtendedCalculators.calculateEarthworkCompaction(
        lengthM: 10,
        widthM: 5,
        depthM: 2,
      );
      expect(res.primaryLabel, 'Loose Haulage Volume');
      expect(res.primaryValue, '120.00 m³');
      expect(res.secondaryValue, '100.00 / 90.00 m³');
    });

    test('calculateSurveyingLevel supports HI and Rise & Fall methods', () {
      final hi = CivilExtendedCalculators.calculateSurveyingLevel(
        benchmarkRlM: 100.0,
        backSightM: 1.5,
        foreOrIntermediateSightM: 1.2,
        useRiseAndFall: false,
      );
      expect(hi.primaryLabel, 'New Reduced Level (RL)');
      expect(hi.primaryValue, '100.300 m');
      expect(hi.secondaryValue, contains('HI 101.500 m'));

      final rf = CivilExtendedCalculators.calculateSurveyingLevel(
        benchmarkRlM: 100.0,
        backSightM: 1.5,
        foreOrIntermediateSightM: 2.0,
        useRiseAndFall: true,
      );
      expect(rf.primaryValue, '99.500 m');
      expect(rf.steps.any((s) => s.contains('Fall -0.500 m')), isTrue);
    });

    test('calculateRoadLayer computes compacted, loose & camber volume', () {
      final res = CivilExtendedCalculators.calculateRoadLayer(
        lengthM: 100,
        widthM: 7.0,
        thicknessMm: 150,
      );
      expect(res.primaryLabel, 'Loose Layer Volume');
      expect(res.secondaryValue, contains('105.00 m³'));
      expect(res.secondaryValue, contains('87.5 mm'));
    });

    test('calculateCostEstimate computes base, material/labour, and total', () {
      final res = CivilExtendedCalculators.calculateCostEstimate(
        builtUpAreaSqft: 1000,
        ratePerSqft: 2000,
      );
      expect(res.primaryLabel, 'Total Project Estimate');
      expect(res.steps.any((s) => s.contains('₹2000000')), isTrue);
      expect(res.steps.any((s) => s.contains('Material = ₹1300000')), isTrue);
      expect(res.steps.any((s) => s.contains('Labour = ₹700000')), isTrue);
    });
  });

  testWidgets(
    'LiteCalculatorsScreen filters 15 calculators by category and search query',
    (tester) async {
      final state = AppState();
      addTearDown(state.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: LiteCalculatorsScreen(
              persona: LitePersona.organizationAdmin,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Category filter: Steel & Structure
      await tester.tap(find.text('Steel & Structure'));
      await tester.pumpAndSettle();
      expect(find.text('Bar Bending Schedule (BBS)'), findsOneWidget);
      expect(find.text('Staircase & Waist Slab Estimator'), findsOneWidget);
      expect(find.text('Area Calculator'), findsNothing);

      // Switch back to All and search
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Brickwork');
      await tester.pumpAndSettle();
      expect(find.text('Brickwork & Blockwork Estimator'), findsOneWidget);
      expect(find.text('Area Calculator'), findsNothing);
    },
  );
}
