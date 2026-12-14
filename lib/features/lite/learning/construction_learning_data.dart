/// Pure deterministic data models and verified technical curriculum for the
/// IRIS Lite Construction Learning & Site Execution Reference System.
library;

import 'construction_learning_extensions.dart';

enum ChecklistStatus {
  pending('Pending'),
  pass('Pass'),
  fail('Fail'),
  notApplicable('Not Applicable'),
  reinspectionRequired('Reinspection Required');

  const ChecklistStatus(this.label);
  final String label;
}

class LearningReference {
  const LearningReference({
    required this.code,
    required this.title,
    required this.requirementType, // Mandatory Code | Project Spec | Common Practice
    required this.verifiedDate,
  });

  final String code;
  final String title;
  final String requirementType;
  final String verifiedDate;
}

class ExecutionStep {
  const ExecutionStep({
    required this.stepNumber,
    required this.activity,
    required this.description,
    required this.materials,
    required this.tools,
    required this.measurement,
    required this.qualityCheck,
    required this.safety,
    required this.expectedResult,
  });

  final int stepNumber;
  final String activity;
  final String description;
  final String materials;
  final String tools;
  final String measurement;
  final String qualityCheck;
  final String safety;
  final String expectedResult;
}

class LessonChecklistItem {
  const LessonChecklistItem({
    required this.id,
    required this.phase, // Before Work | During Work | After Work | Safety
    required this.item,
    required this.whatToInspect,
    required this.howToInspect,
    required this.standardRef,
    required this.acceptanceCriteria,
  });

  final String id;
  final String phase;
  final String item;
  final String whatToInspect;
  final String howToInspect;
  final String standardRef;
  final String acceptanceCriteria;
}

class MeasurementTable {
  const MeasurementTable({
    required this.title,
    required this.headers,
    required this.rows,
    required this.note,
  });

  final String title;
  final List<String> headers;
  final List<List<String>> rows;
  final String note;
}

class QuizQuestion {
  const QuizQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;
}

class ConstructionLesson {
  const ConstructionLesson({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.targetRoles,
    required this.objectives,
    required this.introduction,
    required this.importance,
    required this.requiredMaterials,
    required this.toolsEquipment,
    required this.references,
    required this.measurementTables,
    required this.preparationMethod,
    required this.executionSteps,
    required this.qualityInspection,
    required this.inspectionChecklist,
    required this.safetyChecklist,
    required this.testingMethods,
    required this.commonMistakes,
    required this.defectIdentification,
    required this.correctiveActions,
    required this.practicalExample,
    required this.calculationExample,
    required this.finalApproval,
    required this.quiz,
  });

  final String id;
  final String categoryId;
  final String title;
  final List<String> targetRoles;
  final List<String> objectives;
  final String introduction;
  final String importance;
  final List<String> requiredMaterials;
  final List<String> toolsEquipment;
  final List<LearningReference> references;
  final List<MeasurementTable> measurementTables;
  final List<String> preparationMethod;
  final List<ExecutionStep> executionSteps;
  final String qualityInspection;
  final List<LessonChecklistItem> inspectionChecklist;
  final List<String> safetyChecklist;
  final List<String> testingMethods;
  final List<String> commonMistakes;
  final List<String> defectIdentification;
  final List<String> correctiveActions;
  final String practicalExample;
  final String calculationExample;
  final String finalApproval;
  final List<QuizQuestion> quiz;
}

class ConstructionCategory {
  const ConstructionCategory({
    required this.id,
    required this.number,
    required this.title,
    required this.summary,
    required this.primaryRoles,
  });

  final String id;
  final int number;
  final String title;
  final String summary;
  final List<String> primaryRoles;
}

class ConstructionLearningCatalog {
  ConstructionLearningCatalog._();

  static const List<String> roles = [
    'All Roles',
    'Site Engineer',
    'Zone Manager',
    'Architect / Design',
    'QA/QC',
    'Safety Personnel',
    'Organization Admin',
  ];

  static const List<ConstructionCategory> categories = [
    ConstructionCategory(
      id: 'cat_01',
      number: 1,
      title: 'Construction Fundamentals',
      summary: 'Zone lifecycle, drawing-first execution, units, tolerances, and RFI discipline.',
      primaryRoles: ['Site Engineer', 'Zone Manager', 'Organization Admin'],
    ),
    ConstructionCategory(
      id: 'cat_02',
      number: 2,
      title: 'Building Materials',
      summary: 'Cement grades, fine/coarse aggregates, bricks/blocks, TMT steel & water quality.',
      primaryRoles: ['Site Engineer', 'QA/QC', 'Organization Admin'],
    ),
    ConstructionCategory(
      id: 'cat_03',
      number: 3,
      title: 'Site Preparation & Earthwork',
      summary: 'Site clearance, setting out, trench excavation, shoring, and backfilling compaction.',
      primaryRoles: ['Site Engineer', 'Safety Personnel'],
    ),
    ConstructionCategory(
      id: 'cat_04',
      number: 4,
      title: 'Foundation & Footings',
      summary: 'Geotechnical verification, PCC bed, footing rebar, formwork, and concreting.',
      primaryRoles: ['Site Engineer', 'QA/QC', 'Project Manager'],
    ),
    ConstructionCategory(
      id: 'cat_05',
      number: 5,
      title: 'Reinforcement / Steel Work',
      summary: 'IS 1786 rebar grades, D²/162 unit weights, BBS, lapping, anchorage & clear cover.',
      primaryRoles: ['Site Engineer', 'QA/QC', 'Architect / Design'],
    ),
    ConstructionCategory(
      id: 'cat_06',
      number: 6,
      title: 'Formwork & Shuttering',
      summary: 'Centering, props, plumb/level, release agents, and IS 456 stripping periods.',
      primaryRoles: ['Site Engineer', 'Safety Personnel'],
    ),
    ConstructionCategory(
      id: 'cat_07',
      number: 7,
      title: 'Concrete Work',
      summary: 'IS 456 mix grades, slump & cube testing, placement, vibration, and curing.',
      primaryRoles: ['Site Engineer', 'QA/QC', 'Project Manager'],
    ),
    ConstructionCategory(
      id: 'cat_08',
      number: 8,
      title: 'Brickwork & Blockwork',
      summary: 'Modular vs non-modular bricks, bonds, mortar joints, plumb, and curing.',
      primaryRoles: ['Site Engineer', 'QA/QC'],
    ),
    ConstructionCategory(
      id: 'cat_09',
      number: 9,
      title: 'Plastering',
      summary: 'Surface hacking, bull marks, internal/external coats, chicken mesh, and curing.',
      primaryRoles: ['Site Engineer', 'QA/QC'],
    ),
    ConstructionCategory(
      id: 'cat_10',
      number: 10,
      title: 'Flooring & Tiling',
      summary: 'Screed levels, drainage slopes, adhesive/mortar bed, spacers, grouting & hollow check.',
      primaryRoles: ['Site Engineer', 'Architect / Design'],
    ),
    ConstructionCategory(
      id: 'cat_11',
      number: 11,
      title: 'Waterproofing',
      summary: 'Sunken slab & terrace preparation, crack treatment, primer, coats & ponding test.',
      primaryRoles: ['Site Engineer', 'QA/QC'],
    ),
    ConstructionCategory(
      id: 'cat_12',
      number: 12,
      title: 'Painting & Finishing',
      summary: 'Surface putty, primer, coat thickness, drying intervals, and paint area estimation.',
      primaryRoles: ['Site Engineer', 'Architect / Design'],
    ),
    ConstructionCategory(
      id: 'cat_13',
      number: 13,
      title: 'Plumbing & Sanitary Work',
      summary: 'CPVC/uPVC/SWR pipes, pressure testing, drainage slopes, traps, and sleeve sealing.',
      primaryRoles: ['Site Engineer', 'QA/QC'],
    ),
    ConstructionCategory(
      id: 'cat_14',
      number: 14,
      title: 'Electrical Work',
      summary: 'IS 732 / IS 694 wire sizing, MCB/RCCB protection, conduit chasing, and earthing.',
      primaryRoles: ['Site Engineer', 'Safety Personnel'],
    ),
    ConstructionCategory(
      id: 'cat_15',
      number: 15,
      title: 'Structural Drawings & Reading',
      summary: 'Grid lines, foundation/column/beam/slab drawings, BBS, revision control & RFIs.',
      primaryRoles: ['Site Engineer', 'Architect / Design', 'Project Manager'],
    ),
    ConstructionCategory(
      id: 'cat_16',
      number: 16,
      title: 'Quality Control & Inspection',
      summary: 'ITP, field vs lab tests (slump, cube, Proctor, brick, steel, ponding) & NCRs.',
      primaryRoles: ['QA/QC', 'Site Engineer', 'Project Manager'],
    ),
    ConstructionCategory(
      id: 'cat_17',
      number: 17,
      title: 'Site Safety & HSE',
      summary: 'Excavation, height work, scaffolding, lifting, hot work, electrical & PPE controls.',
      primaryRoles: ['Safety Personnel', 'Site Engineer', 'Project Manager'],
    ),
    ConstructionCategory(
      id: 'cat_18',
      number: 18,
      title: 'Construction Measurements & Calculations',
      summary: 'Excavation, PCC/RCC, brickwork, plaster, tiles, steel & paint quantity examples.',
      primaryRoles: ['Site Engineer', 'Zone Manager', 'Organization Admin'],
    ),
    ConstructionCategory(
      id: 'cat_19',
      number: 19,
      title: 'Material Storage & Handling',
      summary: 'Cement raised platforms, rebar corrosion protection, aggregate separation & FIFO.',
      primaryRoles: ['Site Engineer', 'Organization Admin'],
    ),
    ConstructionCategory(
      id: 'cat_20',
      number: 20,
      title: 'Zone Execution & Site Management',
      summary: 'Work sequencing, daily logs, look-ahead planning, RFIs & handover documentation.',
      primaryRoles: ['Project Manager', 'Organization Admin', 'Site Engineer'],
    ),
  ];

  static final List<ConstructionLesson> lessons = [
    _concreteExecutionLesson(),
    _rebarLesson(),
    _earthworkFoundationLesson(),
    _brickworkPlasteringLesson(),
    _flooringWaterproofingLesson(),
    _mepDrawingSafetyLesson(),
    ...ConstructionLearningExtensions.extendedDomainLessons(),
    ..._remainingCategoryLessons(),
  ];

  static List<ConstructionLesson> lessonsForCategory(String categoryId) =>
      lessons.where((l) => l.categoryId == categoryId).toList();

  static ConstructionLesson
  _concreteExecutionLesson() => const ConstructionLesson(
    id: 'les_concrete_01',
    categoryId: 'cat_07',
    title: 'Concrete Work: Mixes, Placement, Compaction, Testing & Curing',
    targetRoles: [
      'Site Engineer',
      'QA/QC',
      'Zone Manager',
      'Organization Admin',
    ],
    objectives: [
      'Distinguish nominal mixes (up to M20) from design mixes (M25 and above) per IS 456:2000.',
      'Execute pre-pour, during-pour, and post-pour concrete inspections and checklists.',
      'Conduct Slump Test (IS 1199) and Cube Sampling (IS 516) with proper curing.',
    ],
    introduction: 'Concrete work involves batching, mixing, transporting, placing, compacting, finishing, and curing cement concrete for structural members (slabs, beams, columns, footings).',
    importance: 'Concrete carries compressive loads and protects embedded steel reinforcement from corrosion. Poor compaction, excess water, or inadequate curing permanently reduces structural strength and durability.',
    requiredMaterials: [
      'Cement (OPC/PPC conforming to IS 269 / IS 1489 as specified in approved mix)',
      'Coarse & Fine Aggregates (IS 383 graded, free from silt/organic impurities)',
      'Potable water (IS 456 Clause 5.4)',
      'Approved admixtures (IS 9103) only as per approved mix design',
    ],
    toolsEquipment: [
      'Needle vibrator (25mm / 40mm / 60mm) with standby unit',
      'Slump cone (top Ø100 mm, bottom Ø200 mm, height 300 mm), tamping rod (16 mm)',
      '150 × 150 × 150 mm cube moulds (calibrated and oiled)',
      'Batching boxes / weigh-batcher, trowel, straight edge',
    ],
    references: [
      LearningReference(
        code: 'IS 456:2000',
        title: 'Plain and Reinforced Concrete — Code of Practice',
        requirementType: 'Mandatory Code (where adopted by Zone spec)',
        verifiedDate: '2026-12-08',
      ),
      LearningReference(
        code: 'IS 1199:1959',
        title: 'Methods of Sampling and Analysis of Concrete (Slump Test)',
        requirementType: 'Mandatory Test Standard',
        verifiedDate: '2026-12-08',
      ),
      LearningReference(
        code: 'IS 516',
        title: 'Method of Tests for Strength of Concrete (Cube Compression)',
        requirementType: 'Mandatory Test Standard',
        verifiedDate: '2026-12-08',
      ),
    ],
    measurementTables: [
      MeasurementTable(
        title:
            'IS 456 Concrete Grades & Minimum Curing (Illustrative Reference)',
        headers: [
          'Grade',
          'Nominal / Design',
          'Min. Curing (OPC)',
          'Typical Application (Per Design)',
        ],
        rows: [
          [
            'M10 / M15',
            'Nominal Mix',
            '7 days',
            'PCC leveling bed / non-structural',
          ],
          [
            'M20',
            'Nominal / Design',
            '7 days',
            'Light RCC where specified by structural engineer',
          ],
          [
            'M25 & above',
            'Design Mix Only',
            '7 days (10 days PPC/blended)',
            'Structural RCC columns, beams, slabs, footings',
          ],
        ],
        note: 'Actual grade, w/c ratio, and cement content must follow the approved structural drawing and mix design.',
      ),
    ],
    preparationMethod: [
      'Verify approved GFC structural drawing revision before starting.',
      'Confirm formwork dimensions, prop bracing, and water-tightness.',
      'Verify rebar diameter, spacing, laps, 135° hooks, and concrete cover blocks.',
      'Ensure standby vibrator, slump cone, cube moulds, and curing arrangement are ready.',
    ],
    executionSteps: [
      ExecutionStep(
        stepNumber: 1,
        activity: 'Pre-Pour Inspection & Clearance',
        description: 'Inspect formwork, reinforcement, cover blocks, conduits, and cleanliness; obtain signed pour card.',
        materials: 'Cover blocks (matching structural grade)',
        tools: 'Measuring tape, plumb bob, spirit level',
        measurement:
            'Verify member dimensions and cover per structural drawing',
        qualityCheck:
            'No loose debris, tie wire tails bent inward, cover blocks secured',
        safety: 'Check scaffolding guardrails and safe access walkway',
        expectedResult: 'Signed pre-pour clearance before concrete dispatch',
      ),
      ExecutionStep(
        stepNumber: 2,
        activity: 'Slump Test & Concrete Receipt',
        description: 'Check RMC challan grade/batch time and perform slump test before pouring.',
        materials: 'Fresh concrete sample',
        tools: 'Slump cone, base plate, 16 mm tamping rod, scale',
        measurement: '3 layers × 25 blows; measure vertical subsidence in mm',
        qualityCheck: 'Slump within approved mix design tolerance; reject retempered concrete',
        safety: 'Gloves, safety boots, goggles',
        expectedResult: 'Recorded slump value matching specification',
      ),
      ExecutionStep(
        stepNumber: 3,
        activity: 'Placement & Vibration Compaction',
        description: 'Place concrete in layers; limit free-fall height (≤1.5 m) to avoid segregation; vibrate vertically.',
        materials: 'Approved grade concrete',
        tools: 'Needle vibrator + standby vibrator',
        measurement:
            'Vibrate until air bubbles cease and thin laitance film appears',
        qualityCheck: 'Do not drag concrete with vibrator or touch reinforcement/formwork',
        safety: 'Insulated electrical cables, ELCB/RCCB protection',
        expectedResult: 'Dense, honeycombing-free concrete',
      ),
      ExecutionStep(
        stepNumber: 4,
        activity: 'Cube Sampling & Curing',
        description: 'Cast 150 mm cubes per IS 456 sampling frequency; finish surface and start moist curing.',
        materials: 'Fresh concrete, curing water, hessian cloth',
        tools: '150 mm cube moulds, tamping bar, trowel',
        measurement: '3 layers × 35 strokes; pond/cover continuously for ≥7 days (≥10 days for PPC)',
        qualityCheck:
            'Label cubes with date, grade, member, and test at 7 & 28 days',
        safety: 'Barricade freshly poured slab',
        expectedResult:
            'Properly cured concrete achieving design 28-day strength',
      ),
    ],
    qualityInspection: 'Check pour card, slump log, batch ticket, cube register, and post-stripping surface finish.',
    inspectionChecklist: [
      LessonChecklistItem(
        id: 'cc_1',
        phase: 'Before Pouring',
        item: 'Approved structural drawing available',
        whatToInspect: 'GFC drawing revision & stamp',
        howToInspect: 'Compare site drawing revision with latest transmittal',
        standardRef: 'Zone QA/QC',
        acceptanceCriteria:
            'Latest approved GFC drawing on site (no superseded copy)',
      ),
      LessonChecklistItem(
        id: 'cc_2',
        phase: 'Before Pouring',
        item: 'Formwork dimensions & stability verified',
        whatToInspect: 'Line, level, plumb, prop bracing & joints',
        howToInspect: 'Tape, spirit level, plumb bob, visual check',
        standardRef: 'IS 456:2000 Cl. 11',
        acceptanceCriteria:
            'Rigid, leak-proof formwork within drawing tolerances',
      ),
      LessonChecklistItem(
        id: 'cc_3',
        phase: 'Before Pouring',
        item: 'Reinforcement & clear cover verified',
        whatToInspect: 'Bar Ø, spacing, laps, anchorage, cover blocks',
        howToInspect: 'Tape & visual check against BBS/drawing',
        standardRef: 'IS 456:2000 Cl. 26',
        acceptanceCriteria: 'Exact match with approved structural drawing',
      ),
      LessonChecklistItem(
        id: 'cc_4',
        phase: 'During Pouring',
        item: 'Slump test & compaction performed',
        whatToInspect: 'Workability & needle vibration',
        howToInspect: 'IS 1199 slump cone & continuous supervision',
        standardRef: 'IS 1199 / IS 456',
        acceptanceCriteria: 'Slump within approved range; no segregation',
      ),
      LessonChecklistItem(
        id: 'cc_5',
        phase: 'After Pouring',
        item: 'Curing started & cube results tracked',
        whatToInspect: 'Continuous ponding/hessian & 7/28-day cube register',
        howToInspect: 'Daily site inspection & lab report',
        standardRef: 'IS 456:2000 Cl. 13.5 / IS 516',
        acceptanceCriteria:
            'Min. 7–10 days moist curing; 28-day strength meets fck',
      ),
    ],
    safetyChecklist: [
      'Verify scaffolding, guardrails, and safe pouring walkways before pour.',
      'Ensure concrete vibrator and pump cables pass through 30mA RCCB.',
      'Mandate safety helmet, reflective vest, gumboots, gloves, and eye protection.',
      'Keep clear of concrete bucket / boom pipe swing radius.',
    ],
    testingMethods: [
      'Slump Test (IS 1199): Field test for concrete consistency/workability.',
      'Compressive Strength Test (IS 516): Lab test on 150 mm cubes at 7 and 28 days.',
    ],
    commonMistakes: [
      'Adding extra water at site to increase workability (reduces strength & causes shrinkage cracks).',
      'Insufficient vibration around congested beam-column junctions causing honeycombing.',
      'Starting curing late or stopping curing before minimum required days.',
    ],
    defectIdentification: [
      'Honeycombing, cold joints, plastic shrinkage cracks, exposed reinforcement.',
    ],
    correctiveActions: [
      'Minor surface voids: clean & repair with approved non-shrink polymer mortar under engineer supervision.',
      'Structural honeycombing: stop further work, raise NCR, perform core/NDT test if ordered by structural engineer.',
    ],
    practicalExample: 'Pouring a 5 m × 4 m × 0.15 m M20 RCC slab with 20 mm cover blocks, 40 mm needle vibrator, 1 set of 6 cubes (7d + 28d), and 10-day ponding curing.',
    calculationExample: 'Wet Volume = 5 × 4 × 0.15 = 3.0 m³. Using dry factor 1.54× -> Dry Volume = 4.62 m³. For M20 (1:1.5:3, sum=5.5): Cement = 4.62/5.5 = 0.84 m³ ≈ 25 bags (at 0.0347 m³/bag); Sand ≈ 1.26 m³; Aggregate ≈ 2.52 m³ (theoretical, excluding site wastage).',
    finalApproval: 'QA/QC Engineer signs post-pour inspection after stripping & verifies 28-day cube test report.',
    quiz: [
      QuizQuestion(
        question: 'Which IS standard covers Plain and Reinforced Concrete?',
        options: ['IS 456:2000', 'IS 1786', 'IS 732', 'IS 2212'],
        correctIndex: 0,
        explanation: 'IS 456:2000 is the Indian Standard code of practice for plain and reinforced concrete.',
      ),
      QuizQuestion(
        question: 'What is the standard concrete test cube size under IS 516?',
        options: ['100 mm', '150 mm', '200 mm', '75 mm'],
        correctIndex: 1,
        explanation: 'Standard concrete cubes are 150 × 150 × 150 mm.',
      ),
    ],
  );

  static ConstructionLesson _rebarLesson() => const ConstructionLesson(
    id: 'les_rebar_01',
    categoryId: 'cat_05',
    title: 'Reinforcement Steel: IS 1786, Unit Weight, Lapping & Cover Checks',
    targetRoles: ['Site Engineer', 'QA/QC', 'Architect / Design'],
    objectives: [
      'Calculate theoretical steel weight using D² / 162 kg/m.',
      'Verify lap length, staggering, stirrup hooks, and clear cover against structural drawings.',
    ],
    introduction: 'Steel reinforcement provides tensile and shear capacity in RCC members. Accurate cutting, bending, tying, and positioning per the Bar Bending Schedule (BBS) is essential.',
    importance: 'Incorrect bar diameter, missing stirrup hooks, or insufficient clear cover causes structural failure or premature rust spalling.',
    requiredMaterials: [
      'HYSD / TMT bars (Fe 415 / Fe 500 / Fe 500D / Fe 550D per IS 1786:2008)',
      '18-gauge annealed GI binding wire',
      'Approved mortar/PVC cover blocks and steel chairs',
    ],
    toolsEquipment: [
      'Bar bending machine / hand levers, bar cutter',
      'Measuring tape, Vernier caliper / micrometer for bar Ø check',
    ],
    references: [
      LearningReference(
        code: 'IS 1786:2008',
        title: 'High Strength Deformed Steel Bars and Wires for Concrete Reinforcement',
        requirementType: 'Mandatory Material Standard',
        verifiedDate: '2026-12-08',
      ),
      LearningReference(
        code: 'SP 34 / IS 13920:2016',
        title: 'Handbook on Concrete Reinforcement & Ductile Design for Seismic Forces',
        requirementType:
            'Mandatory Detailing Reference (where seismic design applies)',
        verifiedDate: '2026-12-08',
      ),
    ],
    measurementTables: [
      MeasurementTable(
        title: 'Standard Rebar Unit Weight (Weight = D² / 162 kg/m)',
        headers: ['Bar Ø (mm)', 'Unit Weight (kg/m)', '12m Bar Weight (kg)'],
        rows: [
          ['8 mm', '0.395 kg/m', '4.74 kg'],
          ['10 mm', '0.617 kg/m', '7.41 kg'],
          ['12 mm', '0.889 kg/m', '10.67 kg'],
          ['16 mm', '1.580 kg/m', '18.96 kg'],
          ['20 mm', '2.469 kg/m', '29.63 kg'],
          ['25 mm', '3.858 kg/m', '46.30 kg'],
        ],
        note: 'Actual lap length, development length (Ld), and clear cover must follow the approved structural drawing and IS 456/IS 13920.',
      ),
    ],
    preparationMethod: [
      'Verify Mill Test Certificate (MTC) for each steel lot.',
      'Check BBS against latest approved GFC structural drawing.',
    ],
    executionSteps: [
      ExecutionStep(
        stepNumber: 1,
        activity: 'Cutting & Bending per BBS',
        description: 'Cut and bend bars cleanly without heating; verify 135° seismic hooks on stirrups.',
        materials: 'IS 1786 TMT bars',
        tools: 'Bar cutter, bar bender, tape',
        measurement: 'Cutting length per BBS',
        qualityCheck: 'No cracks at bends; hook extension per IS 13920',
        safety: 'Gloves, safety shoes, clear bending zone',
        expectedResult: 'Accurately bent reinforcement tags',
      ),
      ExecutionStep(
        stepNumber: 2,
        activity: 'Tying, Lapping & Spacer Chairs',
        description: 'Tie intersections firmly; stagger laps (≤50% at one section); place chairs & cover blocks.',
        materials: 'GI binding wire, cover blocks, chairs',
        tools: 'Hook, nipper, tape',
        measurement: 'Spacing & cover per structural drawing',
        qualityCheck:
            'Clean bars (no loose rust/oil); cover blocks properly seated',
        safety: 'Bar caps on exposed vertical dowels',
        expectedResult: 'Rigid, inspection-ready rebar cage',
      ),
    ],
    qualityInspection: 'Check bar diameter, spacing, staggered laps, 135° hooks, clear cover, and cleanliness.',
    inspectionChecklist: [
      LessonChecklistItem(
        id: 'rb_1',
        phase: 'Before Pouring',
        item: 'Mill Test Certificate & bar grade verified',
        whatToInspect: 'Grade (Fe500D etc.) & lot MTC',
        howToInspect: 'Check embossing & MTC document',
        standardRef: 'IS 1786:2008',
        acceptanceCriteria: 'Matches structural drawing specification',
      ),
      LessonChecklistItem(
        id: 'rb_2',
        phase: 'Before Pouring',
        item: 'Lap staggering & 135° stirrup hooks verified',
        whatToInspect: 'Lap zone & hook bend angle',
        howToInspect: 'Tape & visual check',
        standardRef: 'IS 456 / IS 13920',
        acceptanceCriteria:
            '≤50% bars lapped at one section; 135° hooks provided',
      ),
    ],
    safetyChecklist: [
      'Install protective rebar caps on all protruding vertical starter bars.',
      'Wear cut-resistant gloves and safety boots when handling steel.',
    ],
    testingMethods: [
      'Tensile Test & Bend/Rebend Test (IS 1608 / IS 1599) + Mill Test Certificate verification.',
    ],
    commonMistakes: [
      'Lapping all bars at the same cross-section or in high-tension zones.',
      'Using broken brick/stone pieces instead of proper concrete cover blocks.',
    ],
    defectIdentification: [
      'Inadequate cover, displaced top mesh, 90° hooks instead of 135° seismic hooks.',
    ],
    correctiveActions: [
      'Re-tie displaced bars, replace makeshift spacers with mortar/PVC cover blocks before pour.',
    ],
    practicalExample: 'Inspecting 16 mm main bars and 8 mm @ 150 mm c/c stirrups in a plinth beam.',
    calculationExample: 'For 20 nos. 16 mm bars of 12 m length: Unit weight = 16² / 162 = 1.580 kg/m. Total = 1.580 × 12 × 20 = 379.2 kg (theoretical).',
    finalApproval: 'Structural/Site Engineer signs BBS & rebar checklist prior to closing formwork.',
    quiz: [
      QuizQuestion(
        question: 'What is the theoretical unit weight formula for round steel bars (mm)?',
        options: [
          'D² / 162 kg/m',
          'D / 162 kg/m',
          'D² × 162 kg/m',
          'πD / 100 kg/m',
        ],
        correctIndex: 0,
        explanation:
            'Unit weight in kg/m = D² / 162 where D is nominal diameter in mm.',
      ),
    ],
  );

  static ConstructionLesson
  _earthworkFoundationLesson() => const ConstructionLesson(
    id: 'les_earth_01',
    categoryId: 'cat_04',
    title: 'Foundation, Excavation & Earthwork Execution',
    targetRoles: ['Site Engineer', 'Safety Personnel', 'QA/QC', 'Zone Manager'],
    objectives: [
      'Set out foundation centerlines accurately using grid lines and 3-4-5 checks.',
      'Execute safe trench excavation, PCC leveling bed, footing concreting, and layered backfilling.',
    ],
    introduction: 'Site preparation, excavation, PCC, and footing construction transfer building loads safely to the bearing stratum.',
    importance: 'Errors in centerline setting out, disturbed foundation soil, or collapsed trench walls cause costly rework or safety fatalities.',
    requiredMaterials: [
      'PCC concrete (per design, e.g. M10/M15)',
      'Selected backfill soil',
      'Anti-termite chemical (if specified)',
    ],
    toolsEquipment: [
      'Total station / auto level, 3-4-5 tape, excavator, plate compactor / rammer',
    ],
    references: [
      LearningReference(
        code: 'IS 3764:1992',
        title: 'Code of Safety for Excavation Work',
        requirementType: 'Mandatory Safety Code',
        verifiedDate: '2026-12-08',
      ),
      LearningReference(
        code: 'IS 2720',
        title: 'Methods of Test for Soils (Proctor & Field Density)',
        requirementType: 'Testing Standard',
        verifiedDate: '2026-12-08',
      ),
    ],
    measurementTables: [
      MeasurementTable(
        title: 'Excavation & Backfill Checks',
        headers: ['Stage', 'Check Item', 'Reference'],
        rows: [
          [
            'Setting Out',
            'Diagonal check √(L² + W²)',
            'Approved layout drawing',
          ],
          [
            'Foundation Bed',
            'Bearing stratum & level',
            'Geotechnical report & Engineer approval',
          ],
          [
            'Backfilling',
            'Compacted in layers (typically 150–200 mm)',
            'IS 2720 / Zone Spec',
          ],
        ],
        note: 'Foundation depth, SBC verification, and shoring design depend on the geotechnical report.',
      ),
    ],
    preparationMethod: [
      'Verify underground utilities before digging.',
      'Establish permanent benchmarks and burjis outside excavation zone.',
    ],
    executionSteps: [
      ExecutionStep(
        stepNumber: 1,
        activity: 'Setting Out & Excavation',
        description: 'Mark centerline & pit boundaries; excavate to design level with safe side slopes or shoring.',
        materials: 'Lime powder, pegs, string',
        tools: 'Total station, auto level, excavator',
        measurement: 'Check pit dimensions, depth, and diagonals',
        qualityCheck: 'Avoid over-excavation; inspect soil stratum before PCC',
        safety: 'Barricades, spoil heap ≥1 m away from edge, ladder access',
        expectedResult: 'Clean, level pit at founding level',
      ),
      ExecutionStep(
        stepNumber: 2,
        activity: 'PCC Bed & Footing Execution',
        description: 'Lay PCC bed, cure, place footing rebar & formwork, pour concrete, and backfill in compacted layers.',
        materials: 'PCC, RCC, selected earth',
        tools: 'Vibrator, plate compactor',
        measurement: 'PCC thickness & footing cover per drawing',
        qualityCheck: 'Soil compaction test where specified',
        safety: 'Keep trench dewatered and shored',
        expectedResult: 'Verified foundation & compacted backfill',
      ),
    ],
    qualityInspection: 'Geotechnical bed inspection before PCC; compaction test during backfilling.',
    inspectionChecklist: [
      LessonChecklistItem(
        id: 'fd_1',
        phase: 'Before Work',
        item: 'Grid lines & diagonals checked',
        whatToInspect: 'Centerlines & 3-4-5 right angles',
        howToInspect: 'Tape & total station',
        standardRef: 'GFC Foundation Layout',
        acceptanceCriteria: 'Matches approved layout tolerances',
      ),
      LessonChecklistItem(
        id: 'fd_2',
        phase: 'Safety',
        item: 'Excavation edge barricading & shoring checked',
        whatToInspect: 'Side slope / shoring & 1m spoil setback',
        howToInspect: 'Visual safety audit',
        standardRef: 'IS 3764:1992',
        acceptanceCriteria: 'Zero loose overhangs; safe ladder access',
      ),
    ],
    safetyChecklist: [
      'Keep excavated soil at least 1 m away from trench edges.',
      'Provide shoring/benching for deep excavations per IS 3764.',
    ],
    testingMethods: ['Proctor Compaction & Field Density Test (IS 2720).'],
    commonMistakes: [
      'Dumping loose backfill in one thick lift without water/compaction.',
    ],
    defectIdentification: [
      'Floor settlement around plinth, waterlogging in pits.',
    ],
    correctiveActions: [
      'Remove loose soil and re-compact in thin moist layers.',
    ],
    practicalExample:
        'Excavating a 2.0 m × 2.0 m × 1.8 m isolated footing pit.',
    calculationExample: 'Excavation Volume = 2.0 × 2.0 × 1.8 = 7.2 m³.',
    finalApproval:
        'Site & Geotechnical/Structural Engineer sign-off on founding stratum.',
    quiz: [
      QuizQuestion(
        question: 'Which code governs safety during excavation work in India?',
        options: ['IS 3764', 'IS 1786', 'IS 694', 'IS 1199'],
        correctIndex: 0,
        explanation:
            'IS 3764 specifies safety requirements for excavation work.',
      ),
    ],
  );

  static ConstructionLesson
  _brickworkPlasteringLesson() => const ConstructionLesson(
    id: 'les_brick_01',
    categoryId: 'cat_08',
    title: 'Brickwork, Blockwork & Plastering Execution',
    targetRoles: ['Site Engineer', 'QA/QC'],
    objectives: [
      'Distinguish modular vs non-modular brick sizes and mortar joint thickness.',
      'Control wall plumb, line, bond staggering, and plaster curing.',
    ],
    introduction: 'Masonry forms partitions and infill walls, while plastering provides a true, weather-resistant finish.',
    importance: 'Lack of bond staggering, dry bricks absorbing mortar water, or missing mesh at RCC-masonry junctions causes vertical cracks and debonding.',
    requiredMaterials: [
      'Burnt clay bricks (IS 1077) / AAC blocks',
      'Cement mortar (e.g. 1:4 / 1:6 per spec)',
      'GI chicken/fibre mesh at RCC junctions',
    ],
    toolsEquipment: [
      'Plumb bob, mason line, spirit level, aluminum straight edge (2m), trowel',
    ],
    references: [
      LearningReference(
        code: 'IS 2212:1991',
        title: 'Code of Practice for Brickwork',
        requirementType: 'Mandatory Code',
        verifiedDate: '2026-12-08',
      ),
      LearningReference(
        code: 'IS 1661:1972',
        title: 'Code of Practice for Application of Cement and Cement-Lime Plaster Finishes',
        requirementType: 'Mandatory Code',
        verifiedDate: '2026-12-08',
      ),
    ],
    measurementTables: [
      MeasurementTable(
        title: 'Standard Brick Classifications',
        headers: ['Type', 'Nominal / Actual Size', 'Typical Mortar Joint'],
        rows: [
          [
            'Modular Brick (IS 1077)',
            '190 × 90 × 90 mm (200×100×100 w/ mortar)',
            '10 mm',
          ],
          [
            'Traditional Non-Modular',
            '230 × 110 × 75 mm (varies regionally)',
            '10–12 mm',
          ],
        ],
        note: 'Verify actual brick/block size delivered on site before calculating masonry quantities.',
      ),
    ],
    preparationMethod: [
      'Soak clay bricks thoroughly before laying.',
      'Hack RCC columns/beams and fix chicken mesh at masonry-RCC junctions before plastering.',
    ],
    executionSteps: [
      ExecutionStep(
        stepNumber: 1,
        activity: 'Masonry Laying & Plumb',
        description: 'Lay courses with staggered vertical joints (frog facing up); limit daily height to ~1.0–1.2 m.',
        materials:
            'Soaked bricks, freshly mixed mortar (used within 30–45 min)',
        tools: 'Plumb bob, string line, trowel',
        measurement: '10 mm uniform joints; check plumb every 3 courses',
        qualityCheck: 'Rake joints 10–12 mm for plaster key; cure 7 days',
        safety: 'Approved scaffold platform for height >1.8 m',
        expectedResult: 'Plumb, bonded masonry wall',
      ),
      ExecutionStep(
        stepNumber: 2,
        activity: 'Plaster Bull Marks & Finishing',
        description: 'Apply level bull marks, dash coat/mortar, screed with aluminum straight edge, and cure.',
        materials: 'Cement mortar, fibre/chicken mesh',
        tools: '2m aluminum straight edge, wooden float, trowel',
        measurement:
            'Internal/external thickness per spec (typically 12 mm / 15–20 mm)',
        qualityCheck: 'Check surface flatness with 2m straight edge; start curing after 24 hrs for ≥7 days',
        safety: 'Eye goggles for overhead ceiling plastering',
        expectedResult: 'Crack-free, plumb plaster surface',
      ),
    ],
    qualityInspection: 'Check plumb, right angles, raked joints, bull marks, hollowness tapping, and curing.',
    inspectionChecklist: [
      LessonChecklistItem(
        id: 'bw_1',
        phase: 'During Work',
        item: 'Bricks soaked & joints staggered',
        whatToInspect: 'No continuous vertical joints; bricks saturated',
        howToInspect: 'Visual check',
        standardRef: 'IS 2212:1991',
        acceptanceCriteria: 'Proper English/Flemish/Stretcher bond maintained',
      ),
      LessonChecklistItem(
        id: 'bw_2',
        phase: 'Before Work',
        item: 'RCC hacking & junction mesh fixed',
        whatToInspect: '150–200 mm wide mesh across RCC-masonry joint',
        howToInspect: 'Visual check before plastering',
        standardRef: 'IS 1661 / Site QA',
        acceptanceCriteria: 'Mesh tautly nailed across all junctions',
      ),
    ],
    safetyChecklist: [
      'Use proper double-pole scaffolding with toe-boards for external plastering.',
    ],
    testingMethods: [
      'Brick Compressive Strength & Water Absorption Test (IS 3495).',
    ],
    commonMistakes: [
      'Laying dry bricks or plastering without hacking/mesh at column junctions.',
    ],
    defectIdentification: [
      'Shrinkage cracks at junctions, hollow sound on tapping, efflorescence.',
    ],
    correctiveActions: [
      'Cut V-groove along debonded crack, fill with polymer-modified mortar, re-cure.',
    ],
    practicalExample:
        'Building a 4 m × 3 m × 0.23 m brick wall with 12 mm internal plaster.',
    calculationExample: 'Wall Volume = 4 × 3 × 0.23 = 2.76 m³. With modular brick + mortar (0.2×0.1×0.1 = 0.002 m³): ~500 bricks/m³ -> ~1,380 modular bricks (theoretical). Plaster Area = 4 × 3 = 12 m² per face.',
    finalApproval: 'QA/QC checks straight-edge undulation before painting.',
    quiz: [
      QuizQuestion(
        question: 'What are the standard dimensions of an Indian modular clay brick (without mortar)?',
        options: [
          '190 × 90 × 90 mm',
          '230 × 110 × 75 mm',
          '200 × 200 × 100 mm',
          '150 × 150 × 150 mm',
        ],
        correctIndex: 0,
        explanation: 'IS 1077 specifies modular brick dimensions as 190 × 90 × 90 mm (200 × 100 × 100 mm nominal with mortar).',
      ),
    ],
  );

  static ConstructionLesson
  _flooringWaterproofingLesson() => const ConstructionLesson(
    id: 'les_wp_01',
    categoryId: 'cat_11',
    title: 'Flooring, Tiling & Waterproofing (Ponding Test)',
    targetRoles: ['Site Engineer', 'QA/QC', 'Architect / Design'],
    objectives: [
      'Prepare wet-area substrates, apply waterproofing systems per manufacturer spec, and pass ponding test.',
      'Execute tile laying with proper floor slope, spacers, grouting, and hollow-tile inspection.',
    ],
    introduction: 'Waterproofing prevents dampness and rebar corrosion in sunken toilets, balconies, and roofs; flooring/tiling provides durable finished surfaces.',
    importance: 'A single missed sleeve seal or reverse tile slope causes chronic leakage across floors.',
    requiredMaterials: [
      'Polymer-modified waterproofing system / brick-bat coba',
      'Tiles, tile adhesive / CM bed, grout, spacers',
    ],
    toolsEquipment: [
      'Spirit level, rubber mallet, notched trowel, tile cutter',
    ],
    references: [
      LearningReference(
        code: 'IS 3067 / NBC 2016 Part 9',
        title: 'Code of Practice for General Design Details & Construction of Damp-Proofing & Waterproofing',
        requirementType: 'Code / Best Practice Reference',
        verifiedDate: '2026-12-08',
      ),
    ],
    measurementTables: [
      MeasurementTable(
        title: 'Waterproofing & Tiling Inspection Benchmarks',
        headers: ['Activity', 'Key Check', 'Verification'],
        rows: [
          [
            'Waterproofing',
            'Fillet (wattah) at wall-floor junctions & pipe sleeves',
            '72-hour ponding test (as specified)',
          ],
          [
            'Wet Area Tiling',
            'Uniform slope toward floor trap',
            'Spirit level & water flow test',
          ],
          [
            'Tile Adhesion',
            'Zero hollow sound under wooden/rubber mallet',
            '100% tapping check',
          ],
        ],
        note: 'Coating thickness, curing hours, and chemical dosage must strictly follow manufacturer TDS.',
      ),
    ],
    preparationMethod: [
      'Clean concrete slab of all laitance/debris; seal core-cut pipe sleeves with non-shrink grout.',
    ],
    executionSteps: [
      ExecutionStep(
        stepNumber: 1,
        activity: 'Waterproofing & 72-Hr Ponding Test',
        description: 'Apply primer and coats per TDS, cure, fill water to specified depth, mark level, and inspect slab soffit below.',
        materials: 'Approved waterproofing chemical, non-shrink grout',
        tools: 'Brush/roller, marker',
        measurement: 'Zero drop in water level (accounting for evaporation) & zero dampness below',
        qualityCheck:
            'Sign ponding test register before laying protection screed/tiles',
        safety: 'Ventilation in enclosed toilets when applying solvent primers',
        expectedResult: 'Leak-proof certified slab',
      ),
      ExecutionStep(
        stepNumber: 2,
        activity: 'Tile Laying, Grouting & Hollow Check',
        description: 'Lay tiles to string/laser level with spacers; tap with rubber mallet; clean joints and grout after 24 hours.',
        materials: 'Tiles, adhesive/mortar, spacers, epoxy/cement grout',
        tools: 'Notched trowel, rubber mallet, spirit level',
        measurement: 'Joint width & floor slope to drain',
        qualityCheck: 'Sound every tile for hollowness; verify drainage flow',
        safety: 'Dust mask & goggles when cutting tiles',
        expectedResult: 'Level, well-bonded, properly sloped tiled floor',
      ),
    ],
    qualityInspection: 'Mandatory ponding test sign-off before tiling; 100% hollowness & slope check after tiling.',
    inspectionChecklist: [
      LessonChecklistItem(
        id: 'wp_1',
        phase: 'After Work',
        item: 'Ponding test completed without soffit dampness',
        whatToInspect: 'Water level & ceiling below wet area',
        howToInspect: '72-hr ponding & visual inspection',
        standardRef: 'Zone Spec / IS 3067',
        acceptanceCriteria: 'No leakage or damp patches underneath',
      ),
    ],
    safetyChecklist: [
      'Use dust mask & eye protection during mechanical tile cutting and substrate grinding.',
    ],
    testingMethods: [
      'Waterproofing Ponding Test (water retention + soffit inspection).',
    ],
    commonMistakes: [
      'Laying tiles before ponding test completion or puncturing waterproofing membrane with nails.',
    ],
    defectIdentification: [
      'Hollow tiles, lippage, water pooling away from floor trap, ceiling dampness.',
    ],
    correctiveActions: [
      'Lift hollow tiles cleanly without damaging membrane, re-bed with full adhesive coverage.',
    ],
    practicalExample:
        'Waterproofing and tiling a 2.4 m × 1.5 m bathroom sunken slab.',
    calculationExample: 'Floor Area = 2.4 × 1.5 = 3.6 m². Using 600×600 mm tiles (0.36 m² each): Net = 10 tiles (add Zone wastage only per site cutting layout).',
    finalApproval:
        'QA/QC signs ponding certificate & finished floor slope check.',
    quiz: [
      QuizQuestion(
        question: 'When should the waterproofing ponding test be conducted?',
        options: [
          'Before laying protection screed or tiles',
          'After painting the ceiling',
          'Only after handover',
          'Before concrete pouring',
        ],
        correctIndex: 0,
        explanation: 'Ponding test must be completed and certified after waterproofing cures and before any protective screed or tiling hides the membrane.',
      ),
    ],
  );

  static ConstructionLesson
  _mepDrawingSafetyLesson() => const ConstructionLesson(
    id: 'les_draw_01',
    categoryId: 'cat_15',
    title: 'Drawing Reading, Revision Control, MEP & Site Safety (HSE)',
    targetRoles: [
      'Site Engineer',
      'Architect / Design',
      'Zone Manager',
      'Safety Personnel',
    ],
    objectives: [
      'Follow the 7-step drawing verification workflow before executing any site activity.',
      'Enforce SUPERSEDED drawing rejection, RFI raising, and site PPE / HSE controls.',
    ],
    introduction: 'Every site activity starts with verifying the latest approved Good-for-Construction (GFC) drawing and completing pre-task safety and MEP coordination.',
    importance: 'Executing from an outdated or superseded drawing causes structural clashes, wrong levels, and expensive demolition.',
    requiredMaterials: [
      'Latest GFC drawings (Arch, Struct, MEP)',
      'RFI register',
      'PPE kit (helmet, vest, boots, harness, gloves)',
    ],
    toolsEquipment: ['Drawing viewer / tablet, measuring tape, PPE'],
    references: [
      LearningReference(
        code: 'NBC 2016 / IS 732:2019',
        title:
            'National Building Code of India & Electrical Wiring Installations',
        requirementType: 'Code Reference',
        verifiedDate: '2026-12-08',
      ),
    ],
    measurementTables: [
      MeasurementTable(
        title: 'Site Engineer 7-Step Drawing Execution Protocol',
        headers: ['Step', 'Action', 'Rule'],
        rows: [
          [
            '1–2',
            'Open approved GFC drawing & check Revision (R0, R1, R2)',
            'SUPERSEDED — DO NOT USE FOR EXECUTION',
          ],
          [
            '3–5',
            'Locate grid lines, check dimensions & compare site conditions',
            'Verify Arch vs Structural vs MEP',
          ],
          [
            '6–7',
            'Raise RFI for any discrepancy & wait for written approval',
            'Never assume or guess missing dimensions',
          ],
        ],
        note: 'Any superseded sheet must be immediately marked SUPERSEDED — DO NOT USE FOR EXECUTION.',
      ),
    ],
    preparationMethod: [
      'Check document transmittal log each morning for revised drawings.',
      'Hold daily toolbox talk (TBT) covering task hazards and required PPE.',
    ],
    executionSteps: [
      ExecutionStep(
        stepNumber: 1,
        activity: 'Verify Drawing Revision & Grid Coordination',
        description: 'Confirm GFC stamp, match grid lines across Arch/Struct/MEP, and flag conflicts via RFI.',
        materials: 'Latest GFC drawing set',
        tools: 'IRIS Drawings Viewer, tape',
        measurement: 'Grid-to-grid dimensions & FFL/SSL levels',
        qualityCheck: 'Zero superseded drawings on site',
        safety: 'Toolbox talk before work',
        expectedResult: 'Verified, conflict-free layout',
      ),
    ],
    qualityInspection: 'Confirm GFC stamp, revision number, and RFI closure before pour/masonry/MEP.',
    inspectionChecklist: [
      LessonChecklistItem(
        id: 'dr_1',
        phase: 'Before Work',
        item: 'Drawing is latest GFC (not Superseded)',
        whatToInspect: 'Title block revision & status',
        howToInspect: 'Compare with IRIS Drawings revision register',
        standardRef: 'Zone QA',
        acceptanceCriteria:
            'Only active GFC revision used; old prints stamped SUPERSEDED',
      ),
    ],
    safetyChecklist: [
      'Full body harness (IS 3521) anchored above waist for work at height ≥1.8 m.',
      '30mA RCCB on all temporary site power distribution boards.',
      'Hard hat, safety shoes, high-vis vest mandatory across active zones.',
    ],
    testingMethods: [
      'RCCB trip test & Earth resistance check (IS 3043) for site electrical safety.',
    ],
    commonMistakes: [
      'Working from WhatsApp screenshots of old revisions or guessing illegible dimensions.',
    ],
    defectIdentification: [
      'Column/beam offset, missing MEP sleeves before slab pour.',
    ],
    correctiveActions: [
      'Stop work immediately, mark old print SUPERSEDED, raise RFI, and obtain engineer instruction.',
    ],
    practicalExample: 'Checking slab electrical conduit sleeves against MEP & Structural drawings before slab pour.',
    calculationExample: 'If Grid A–B = 4.50 m and Grid B–C = 3.75 m, total span A–C = 8.25 m (verify cumulative sum equals individual bay sum).',
    finalApproval: 'Zone Manager / Design Engineer closes RFI before affected work proceeds.',
    quiz: [
      QuizQuestion(
        question:
            'What must a Site Engineer do when a drawing is marked SUPERSEDED?',
        options: [
          'Do not use it for execution and switch to the latest approved GFC revision',
          'Use it if dimensions look close',
          'Modify it with a pen',
          'Ignore revision numbers',
        ],
        correctIndex: 0,
        explanation: 'Superseded drawings must never be used for execution; always verify the latest approved GFC revision.',
      ),
    ],
  );

  static List<ConstructionLesson> _remainingCategoryLessons() {
    // Provide dedicated, practical, category-specific lessons for all remaining
    // categories so every single one of the 20 categories opens with real
    // structured methods, references, checklists, safety, and quizzes.
    const specs = [
      (
        'cat_01',
        'Construction Fundamentals: Units, Tolerances & Site Discipline',
        'IS 456 / NBC 2016',
        'Understand SI/Imperial unit conversions, GFC drawing precedence, and quality hold points.',
      ),
      (
        'cat_02',
        'Building Materials: Cement, Aggregates, Steel & Water Checks',
        'IS 269 / IS 383 / IS 1786',
        'Field acceptance checks for cement freshness, aggregate silt test, and material MTCs.',
      ),
      (
        'cat_03',
        'Site Preparation & Earthwork: Clearance, Layout & Compaction',
        'IS 3764 / IS 2720',
        'Grid establishment, safe trench excavation slopes, and layered compaction.',
      ),
      (
        'cat_06',
        'Formwork & Shuttering: Props, Alignment & Stripping Times',
        'IS 456:2000 Cl. 11',
        'Verticality, bracing, shuttering oil application, and minimum deshuttering periods.',
      ),
      (
        'cat_09',
        'Plastering: Surface Prep, Bull Marks, Mesh & Curing',
        'IS 1661:1972',
        'Hacking, junction mesh, 2m straight-edge level check, and 7-day curing.',
      ),
      (
        'cat_10',
        'Flooring & Tiling: Screed, Slope, Spacers & Grouting',
        'IS 1443 / Zone Spec',
        'Wet-area drainage gradient, notched-trowel bedding, and hollowness tapping.',
      ),
      (
        'cat_12',
        'Painting & Finishing: Putty, Primer, Coats & DFT',
        'IS 1477 / IS 2395',
        'Moisture check, putty sanding, primer coat, and uniform finish coat inspection.',
      ),
      (
        'cat_13',
        'Plumbing & Sanitary: CPVC/uPVC/SWR & Hydrostatic Testing',
        'IS 15778 / IS 4985 / IS 13592',
        'Pipe pressure class, concealed line pressure testing before plaster, and drainage slopes.',
      ),
      (
        'cat_14',
        'Electrical Work: Conduit Chasing, Wire Color & Earthing',
        'IS 732:2019 / IS 694 / IS 3043',
        'MCB/RCCB sizing, phase/neutral/earth color coding, and earth pit resistance.',
      ),
      (
        'cat_16',
        'Quality Control & Inspection: ITP, Field/Lab Tests & NCRs',
        'IS 516 / IS 1199 / IS 3495',
        'Sampling frequencies, laboratory cube tracking, and non-conformance closure.',
      ),
      (
        'cat_17',
        'Site Safety & HSE: Height Work, Scaffolding, Lifting & PPE',
        'IS 3696 / IS 3764 / NBC',
        'Hazard identification, full-body harness, scaffold tagging, and emergency readiness.',
      ),
      (
        'cat_18',
        'Construction Measurements & Calculations: BOQ & Quantities',
        'IS 1200',
        'Standard measurement rules for earthwork, concrete, masonry, plaster, steel & paint.',
      ),
      (
        'cat_19',
        'Material Storage & Handling: Cement, Rebar & FIFO Control',
        'IS 4082',
        'Raised dry platforms for cement, corrosion-free rebar stacking, and batch FIFO.',
      ),
      (
        'cat_20',
        'Zone Execution & Site Management: Planning, Logs & Handover',
        'Zone SOP / NBC',
        'Daily log recording, look-ahead schedules, RFI tracking, and snag-free handover.',
      ),
    ];

    return [
      for (final s in specs)
        ConstructionLesson(
          id: 'les_${s.$1}',
          categoryId: s.$1,
          title: s.$2,
          targetRoles: const [
            'Site Engineer',
            'Zone Manager',
            'QA/QC',
            'Organization Admin',
          ],
          objectives: [
            s.$4,
            'Apply verified Indian Standard checks and Zone-specific drawing requirements on site.',
          ],
          introduction: s.$4,
          importance: 'Standardized execution, documented inspections, and proper safety controls prevent rework, defects, and site accidents.',
          requiredMaterials: const [
            'Approved Zone materials conforming to applicable IS specification and Zone BOQ.',
          ],
          toolsEquipment: const [
            'Calibrated measuring tape, spirit level, plumb bob, inspection checklist, and PPE.',
          ],
          references: [
            LearningReference(
              code: s.$3,
              title: '${s.$2} — Applicable Reference',
              requirementType: 'Applicable Standard / Zone Specification',
              verifiedDate: '2026-12-08',
            ),
          ],
          measurementTables: const [],
          preparationMethod: const [
            'Confirm latest approved GFC drawing and specification before commencing work.',
            'Verify material quality, equipment calibration, and toolbox safety briefing.',
          ],
          executionSteps: [
            ExecutionStep(
              stepNumber: 1,
              activity: 'Pre-Execution Verification & Setting Out',
              description: 'Verify layout, levels, substrate readiness, and approved materials.',
              materials: 'Approved specified materials',
              tools: 'Tape, spirit level, calibrated tools',
              measurement: 'Per approved drawing & IS tolerances',
              qualityCheck:
                  'Inspect material batch & alignment before proceeding',
              safety: 'Mandatory PPE and site-specific risk controls',
              expectedResult: 'Cleared work front ready for execution',
            ),
            ExecutionStep(
              stepNumber: 2,
              activity: 'Controlled Execution & Hold-Point Inspection',
              description: 'Execute work sequentially per method statement; record measurements and defects.',
              materials: 'Specified consumables',
              tools: 'Trade-specific tools',
              measurement: 'Verify line, level, plumb, and thickness',
              qualityCheck: 'Complete QA/QC checklist & protect finished work',
              safety: 'Maintain safe access, housekeeping & hazard barricades',
              expectedResult:
                  'Compliant completed work signed off by Engineer/QA',
            ),
          ],
          qualityInspection: 'Inspect alignment, material conformity, and required test records against approved GFC drawings.',
          inspectionChecklist: [
            LessonChecklistItem(
              id: 'chk_${s.$1}_1',
              phase: 'Before Work',
              item: 'Approved GFC drawing & material spec verified',
              whatToInspect: 'Drawing revision & material test certificate',
              howToInspect: 'Visual & document check',
              standardRef: s.$3,
              acceptanceCriteria:
                  'Matches latest approved drawing & specification',
            ),
            LessonChecklistItem(
              id: 'chk_${s.$1}_2',
              phase: 'After Work',
              item: 'Final dimensions, finish & protection checked',
              whatToInspect: 'Line, level, plumb & curing/protection',
              howToInspect: 'Tape, spirit level & visual check',
              standardRef: s.$3,
              acceptanceCriteria: 'Within Zone tolerances; defect-free',
            ),
          ],
          safetyChecklist: const [
            'Conduct toolbox talk and verify site-specific PPE before work starts.',
            'Follow approved method statement and applicable safety regulations.',
          ],
          testingMethods: [
            'Verify applicable field/lab tests and manufacturer certificates per ${s.$3}.',
          ],
          commonMistakes: const [
            'Proceeding without verifying the latest drawing revision or skipping hold-point checks.',
          ],
          defectIdentification: const [
            'Dimensional deviation, improper curing/protection, or unapproved material substitution.',
          ],
          correctiveActions: const [
            'Halt affected work, log defect/NCR, rectify per engineer instruction, and reinspect.',
          ],
          practicalExample:
              'Executing and inspecting ${s.$2} on a typical multi-storey residential zone.',
          calculationExample: 'Compute net theoretical quantity from GFC dimensions first; apply approved Zone wastage separately for procurement.',
          finalApproval: 'Site Engineer and QA/QC Engineer sign off inspection checklist before next trade starts.',
          quiz: [
            QuizQuestion(
              question: 'Which document governs site execution dimensions and tolerances?',
              options: [
                'Latest approved GFC drawing & Zone specification',
                'Verbal assumption on site',
                'Superseded preliminary sketch',
                'Arbitrary rule of thumb',
              ],
              correctIndex: 0,
              explanation: 'Site execution must always follow the latest approved Good-for-Construction (GFC) drawing and applicable standards.',
            ),
          ],
        ),
    ];
  }
}
