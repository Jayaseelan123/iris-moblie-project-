import 'construction_learning_data.dart';

/// Official engineering software & mobile apps for construction processes.
class DemoSoftwareRef {
  const DemoSoftwareRef({
    required this.name,
    required this.process,
    required this.purpose,
    required this.practicalExample,
    required this.officialWebsite,
  });

  final String name;
  final String process;
  final String purpose;
  final String practicalExample;
  final String officialWebsite;
}

/// Daily Site Engineer inspection checklist item.
class DailyChecklistTemplateItem {
  const DailyChecklistTemplateItem({
    required this.id,
    required this.discipline, // Civil | Electrical | Plumbing | General
    required this.title,
    required this.whatToVerify,
    required this.standardRef,
  });

  final String id;
  final String discipline;
  final String title;
  final String whatToVerify;
  final String standardRef;
}

/// Failed inspection record for the NCR / re-inspection workflow.
class FailedChecklistActionRecord {
  const FailedChecklistActionRecord({
    required this.itemId,
    required this.observation,
    required this.nonConformity,
    required this.assignedAction,
    required this.targetDate,
    this.completionNotes = '',
    this.reinspectionRequested = false,
    this.verifiedBy = '',
  });

  final String itemId;
  final String observation;
  final String nonConformity;
  final String assignedAction;
  final String targetDate;
  final String completionNotes;
  final bool reinspectionRequested;
  final String verifiedBy;

  Map<String, dynamic> toJson() => {
    'itemId': itemId,
    'observation': observation,
    'nonConformity': nonConformity,
    'assignedAction': assignedAction,
    'targetDate': targetDate,
    'completionNotes': completionNotes,
    'reinspectionRequested': reinspectionRequested,
    'verifiedBy': verifiedBy,
  };

  factory FailedChecklistActionRecord.fromJson(Map<String, dynamic> m) {
    return FailedChecklistActionRecord(
      itemId: '${m['itemId'] ?? ''}',
      observation: '${m['observation'] ?? ''}',
      nonConformity: '${m['nonConformity'] ?? ''}',
      assignedAction: '${m['assignedAction'] ?? ''}',
      targetDate: '${m['targetDate'] ?? ''}',
      completionNotes: '${m['completionNotes'] ?? ''}',
      reinspectionRequested: m['reinspectionRequested'] == true,
      verifiedBy: '${m['verifiedBy'] ?? ''}',
    );
  }
}

class ConstructionLearningExtensions {
  ConstructionLearningExtensions._();

  static const List<String> mainDomains = [
    'All Domains',
    'Civil Engineering',
    'Electrical Engineering',
    'Plumbing Engineering',
    'Structural Engineering',
    'Architectural & Finishing',
    'Site Management',
    'Quality Control',
    'Health, Safety & Environment',
  ];

  static String domainForCategory(String categoryId) {
    return switch (categoryId) {
      'cat_01' ||
      'cat_02' ||
      'cat_03' ||
      'cat_04' ||
      'cat_06' ||
      'cat_07' ||
      'cat_08' => 'Civil Engineering',
      'cat_14' => 'Electrical Engineering',
      'cat_13' => 'Plumbing Engineering',
      'cat_05' || 'cat_15' => 'Structural Engineering',
      'cat_09' ||
      'cat_10' ||
      'cat_11' ||
      'cat_12' => 'Architectural & Finishing',
      'cat_18' || 'cat_19' || 'cat_20' => 'Site Management',
      'cat_16' => 'Quality Control',
      'cat_17' => 'Health, Safety & Environment',
      _ => 'Civil Engineering',
    };
  }

  static const List<DemoSoftwareRef> allSoftware = [
    DemoSoftwareRef(
      name: 'AutoCAD',
      process: '2D Drafting & Site Drawing Verification',
      purpose: 'Prepare, open, measure, and check GFC architectural, structural, and MEP drawings.',
      practicalExample: 'Verify grid-to-grid column dimensions and electrical conduit offsets on GFC plans.',
      officialWebsite: 'https://www.autodesk.com/products/autocad',
    ),
    DemoSoftwareRef(
      name: 'Revit',
      process: 'BIM Modelling & MEP Coordination',
      purpose: '3D Building Information Modeling for architectural, structural, and MEP systems.',
      practicalExample: 'Inspect plumbing sleeve clashes through RCC beams before shuttering.',
      officialWebsite: 'https://www.autodesk.com/products/revit',
    ),
    DemoSoftwareRef(
      name: 'Navisworks',
      process: 'Multidisciplinary Clash Detection',
      purpose: 'Aggregate structural, electrical, and plumbing models for clash resolution.',
      practicalExample:
          'Detect conflicts between cable trays and drainage risers in shafts.',
      officialWebsite: 'https://www.autodesk.com/products/navisworks',
    ),
    DemoSoftwareRef(
      name: 'ETABS',
      process: 'Building Structural Analysis & Design',
      purpose: '3D analysis and reinforcement design of multi-storey frames and shear walls.',
      practicalExample: 'Cross-check beam-column joint steel schedules against structural drawings.',
      officialWebsite: 'https://www.csiamerica.com/products/etabs',
    ),
    DemoSoftwareRef(
      name: 'STAAD.Pro',
      process: 'Structural Steel & Concrete Analysis',
      purpose: 'Finite-element and frame structural analysis for buildings and industrial structures.',
      practicalExample: 'Review member forces and support reactions issued by the structural consultant.',
      officialWebsite: 'https://www.bentley.com/software/staad-pro/',
    ),
    DemoSoftwareRef(
      name: 'SAFE',
      process: 'Foundation & Slab Analysis',
      purpose: 'Design of isolated footings, combined rafts, and post-tensioned/RC slabs.',
      practicalExample:
          'Verify slab punching shear reinforcement zones around columns.',
      officialWebsite: 'https://www.csiamerica.com/products/safe',
    ),
    DemoSoftwareRef(
      name: 'Civil 3D',
      process: 'Surveying, Grading & Drainage',
      purpose: 'Topographic surface modeling, road alignment, earthwork cut/fill, and storm drainage.',
      practicalExample: 'Compute road formation levels and external storm-drain invert gradients.',
      officialWebsite: 'https://www.autodesk.com/products/civil-3d',
    ),
    DemoSoftwareRef(
      name: 'Oracle Primavera P6',
      process: 'Project Scheduling & Critical Path',
      purpose:
          'Enterprise CPM scheduling, baseline tracking, and resource loading.',
      practicalExample:
          'Track slab-cycle float and look-ahead procurement milestones.',
      officialWebsite:
          'https://www.oracle.com/construction-engineering/primavera-p6/',
    ),
    DemoSoftwareRef(
      name: 'Microsoft Project',
      process: 'Site Work Scheduling',
      purpose:
          'Gantt scheduling, task dependencies, and weekly progress tracking.',
      practicalExample: 'Sequence masonry, conduit chasing, plastering, and painting per floor.',
      officialWebsite: 'https://www.microsoft.com/en-us/microsoft-365/project/project-management-software',
    ),
    DemoSoftwareRef(
      name: 'Microsoft Excel',
      process: 'BOQ, BBS & Site Reconciliation',
      purpose: 'Bar bending schedules, concrete volume sheets, and cement/steel reconciliation.',
      practicalExample: 'Prepare D²/162 BBS weight tables and 14-day cement consumption sheets.',
      officialWebsite: 'https://www.microsoft.com/en-us/microsoft-365/excel',
    ),
    DemoSoftwareRef(
      name: 'Power BI',
      process: 'Construction Analytics & Reporting',
      purpose: 'Interactive dashboards for multi-site progress, quality, and safety metrics.',
      practicalExample: 'Visualize monthly planned vs actual progress and NCR closure trends.',
      officialWebsite:
          'https://www.microsoft.com/en-us/power-platform/products/power-bi',
    ),
    DemoSoftwareRef(
      name: 'Autodesk Construction Cloud',
      process: 'Document Control, RFIs & Submittals',
      purpose: 'Centralized CDE for approved GFC revisions, RFIs, and site issue tracking.',
      practicalExample: 'Confirm the active slab drawing is the latest approved revision before pour.',
      officialWebsite: 'https://construction.autodesk.com/',
    ),
    DemoSoftwareRef(
      name: 'SafetyCulture',
      process: 'Mobile Site Inspections & HSE Audits',
      purpose: 'Digital field inspection checklists, photo evidence, and corrective action tracking.',
      practicalExample:
          'Log scaffolding and PPE compliance walks with photo evidence.',
      officialWebsite: 'https://safetyculture.com/',
    ),
  ];

  static List<DemoSoftwareRef> softwareForCategory(String categoryId) {
    final domain = domainForCategory(categoryId);
    return switch (domain) {
      'Electrical Engineering' => [
        allSoftware[0], // AutoCAD
        allSoftware[1], // Revit
        allSoftware[2], // Navisworks
        allSoftware[9], // Excel
        allSoftware[11], // ACC
      ],
      'Plumbing Engineering' => [
        allSoftware[0], // AutoCAD
        allSoftware[1], // Revit
        allSoftware[2], // Navisworks
        allSoftware[6], // Civil 3D
        allSoftware[11], // ACC
      ],
      'Structural Engineering' => [
        allSoftware[0], // AutoCAD
        allSoftware[3], // ETABS
        allSoftware[4], // STAAD.Pro
        allSoftware[5], // SAFE
        allSoftware[9], // Excel
      ],
      'Quality Control' || 'Health, Safety & Environment' => [
        allSoftware[12], // SafetyCulture
        allSoftware[11], // ACC
        allSoftware[9], // Excel
        allSoftware[10], // Power BI
      ],
      'Site Management' => [
        allSoftware[7], // Primavera P6
        allSoftware[8], // MS Project
        allSoftware[9], // Excel
        allSoftware[10], // Power BI
        allSoftware[11], // ACC
      ],
      _ => [
        allSoftware[0], // AutoCAD
        allSoftware[1], // Revit
        allSoftware[6], // Civil 3D
        allSoftware[9], // Excel
        allSoftware[11], // ACC
      ],
    };
  }

  static List<String> drawingReferencesForCategory(String categoryId) {
    final domain = domainForCategory(categoryId);
    return [
      'Latest approved Good-for-Construction (GFC) revision — verify revision number & issue date in title block.',
      if (domain == 'Civil Engineering' || domain == 'Structural Engineering') 'Structural Drawings: Grid layout, foundation/column/beam/slab schedules, bar bending schedules (BBS), cover notes.',
      if (domain == 'Architectural & Finishing') 'Architectural Drawings: Floor plans, FFL/SSL levels, door/window schedules, wall finish & tiling layouts.',
      if (domain == 'Electrical Engineering') 'Electrical Drawings: Conduit/lighting/power layouts, single-line diagram (SLD), DB load schedules & earthing detail.',
      if (domain == 'Plumbing Engineering') 'Plumbing Drawings: Water supply risers, drainage invert & slope schedules, trap locations & shaft shop drawings.',
      'Coordination Check: Cross-check Structural, Architectural & MEP shop drawings before chasing or pouring; raise RFI for conflicts.',
      'WARNING: Never execute site work from superseded or "For Information Only" drawings.',
    ];
  }

  static MeasurementTable standardHeightsForCategory(String categoryId) {
    final domain = domainForCategory(categoryId);
    if (domain == 'Electrical Engineering') {
      return const MeasurementTable(
        title: 'Standard Heights & Measurements — Electrical',
        headers: [
          'Measurement Name',
          'Typical Reference',
          'Unit',
          'Ref Level',
          'Condition',
          'Source',
          'Project Variation',
          'Inspection Method',
        ],
        rows: [
          [
            'Switchboard / Switch Mounting Height',
            'Project-specific – Refer to approved drawings (typically 1200–1350)',
            'mm',
            'FFL',
            'General rooms',
            'IS 732 / Approved Electrical Drawing',
            'Accessible/hospital rooms may specify 900–1100 mm',
            'Laser level / steel tape from FFL',
          ],
          [
            'General Power Socket Height',
            'Project-specific – Refer to approved drawings (typically 300–450)',
            'mm',
            'FFL',
            'Dry areas',
            'IS 732 / NBC Part 8',
            'Kitchen counter/wet zones follow elevation drawing',
            'Measuring tape & spirit level',
          ],
          [
            'Distribution Board (DB) Mounting',
            'Project-specific – Refer to approved drawings',
            'mm',
            'FFL',
            'Accessible dry wall',
            'IS 732 / Manufacturer spec',
            'Height adjusted for clear front operating space',
            'Tape + front clearance check',
          ],
          [
            'Conduit Chasing Cover Depth',
            'Minimum 20 (before plaster)',
            'mm',
            'Wall face',
            'Brick/block masonry',
            'CPWD Electrical Specs / IS 732',
            'Verify structural cover; do not chase RCC columns',
            'Depth gauge before plastering',
          ],
        ],
        note: 'Do not treat typical heights as universal law. Always verify against approved project drawings and accessibility requirements.',
      );
    }
    if (domain == 'Plumbing Engineering') {
      return const MeasurementTable(
        title: 'Standard Heights & Measurements — Plumbing',
        headers: [
          'Measurement Name',
          'Typical Reference',
          'Unit',
          'Ref Level',
          'Condition',
          'Source',
          'Project Variation',
          'Inspection Method',
        ],
        rows: [
          [
            'Wash Basin Rim Height',
            'Project-specific – Refer to approved drawings (typically 800–850)',
            'mm',
            'FFL',
            'Standard adult toilet',
            'Approved Plumbing Drawing / Manufacturer',
            'Kids/accessible toilets follow NBC accessibility norms',
            'Steel tape from finished floor',
          ],
          [
            'Shower Mixer / Concealed Valve',
            'Project-specific – Refer to approved drawings (typically 1050–1150)',
            'mm',
            'FFL',
            'Shower area',
            'Approved Plumbing Drawing',
            'Follow tile module & manufacturer rough-in depth',
            'Tape + spirit level before tiling',
          ],
          [
            'Shower Head Outlet',
            'Project-specific – Refer to approved drawings (typically 2000–2100)',
            'mm',
            'FFL',
            'Shower area',
            'Approved Plumbing Drawing',
            'Adjusted for false ceiling height',
            'Measuring tape from FFL',
          ],
          [
            'Drainage Pipe Slope (SWR)',
            'Minimum 1:40 to 1:60 (verified per pipe diameter)',
            'gradient',
            'Invert',
            'Horizontal waste/soil lines',
            'IS 1742 / NBC Part 9',
            'Follow hydraulic invert schedule on drawings',
            'Spirit level / dumpy level + flow test',
          ],
        ],
        note: 'Fixture heights vary by occupancy (residential, accessible, school). Confirm rough-in levels from approved plumbing shop drawings.',
      );
    }
    return const MeasurementTable(
      title: 'Standard Heights & Measurements — Civil & Structural',
      headers: [
        'Measurement Name',
        'Typical Reference',
        'Unit',
        'Ref Level',
        'Condition',
        'Source',
        'Project Variation',
        'Inspection Method',
      ],
      rows: [
        [
          'Nominal Concrete Cover (Footing / Column / Beam / Slab)',
          '50 / 40 / 25 / 20 (mild exposure)',
          'mm',
          'Formwork face',
          'IS 456 Table 16 exposure',
          'IS 456:2000 (Mandatory Code)',
          'Increases for moderate/severe/marine exposure',
          'Cover block size & spacer check pre-pour',
        ],
        [
          'DPC Thickness & Plinth Level',
          'Project-specific (DPC commonly 40 mm above GL)',
          'mm',
          'GL / FFL',
          'Ground-floor perimeter',
          'CPWD / Approved Architectural Drawing',
          'Plinth height depends on road & flood level',
          'Auto-level & tape check',
        ],
        [
          'Sill & Lintel Level',
          'Project-specific – Refer to approved drawings',
          'mm',
          'FFL',
          'Door/window openings',
          'Approved Architectural Drawing',
          'Varies by facade & window schedule',
          'Water tube / laser level',
        ],
        [
          'Staircase Riser & Tread',
          'Project-specific (residential/public norms per NBC)',
          'mm',
          'FFL',
          'Stair flight',
          'NBC Part 3 / Approved Structural Drawing',
          'Public/escape stairs follow stricter NBC limits',
          'Tape across all steps for uniformity',
        ],
      ],
      note: 'IS 456 nominal cover is a mandatory code baseline; architectural levels (plinth, sill, lintel, stair) must match approved drawings.',
    );
  }

  static const List<DailyChecklistTemplateItem> dailySiteChecklist = [
    // Daily Civil Checklist
    DailyChecklistTemplateItem(
      id: 'dc_1',
      discipline: 'Civil',
      title: 'Approved GFC drawings & latest revision available on site',
      whatToVerify: 'Confirm drawing revision number matches document register; no superseded sheets in use.',
      standardRef: 'Site QA SOP',
    ),
    DailyChecklistTemplateItem(
      id: 'dc_2',
      discipline: 'Civil',
      title: 'Dimensions, levels, material quality & workmanship checked',
      whatToVerify: 'Verify shuttering plumb, concrete cover, masonry line/plumb, curing, and defect log.',
      standardRef: 'IS 456:2000 / CPWD',
    ),
    // Daily Electrical Checklist
    DailyChecklistTemplateItem(
      id: 'de_1',
      discipline: 'Electrical',
      title: 'Conduit routes, cable specs, DB & earthing verified',
      whatToVerify: 'Check approved electrical drawing, conduit depth, protective MCB/RCCB ratings, and earthing continuity.',
      standardRef: 'IS 732:2019 / IS 694',
    ),
    DailyChecklistTemplateItem(
      id: 'de_2',
      discipline: 'Electrical',
      title: 'Electrical isolation & test records maintained',
      whatToVerify: 'Ensure authorized personnel only, lockout/tagout before testing, and IR/polarity logs.',
      standardRef: 'CEA Safety Regs',
    ),
    // Daily Plumbing Checklist
    DailyChecklistTemplateItem(
      id: 'dp_1',
      discipline: 'Plumbing',
      title: 'Pipe material, diameter, slope, joints & supports checked',
      whatToVerify: 'Verify CPVC/uPVC/SWR pressure class, 1:40–1:60 drain slope, solvent joints & clamp spacing.',
      standardRef: 'IS 1742 / NBC Part 9',
    ),
    DailyChecklistTemplateItem(
      id: 'dp_2',
      discipline: 'Plumbing',
      title: 'Hydrostatic pressure & leakage tests logged',
      whatToVerify: 'Inspect fixture positions, traps, sleeves, and pressure hold test before concealing.',
      standardRef: 'Approved Plumbing Spec',
    ),
    // General Site Checklist
    DailyChecklistTemplateItem(
      id: 'dg_1',
      discipline: 'General',
      title: 'Labour headcount, materials, housekeeping & PPE compliance',
      whatToVerify: 'Verify helmets/shoes/harnesses, work-at-height guardrails, excavation shoring, photos & daily diary.',
      standardRef: 'NBC Part 7 / HSE Plan',
    ),
  ];

  /// Additional domain-complete lessons covering Electrical, Plumbing, Structural,
  /// Architectural/Finishing, Site Management, Quality Control & HSE.
  static List<ConstructionLesson> extendedDomainLessons() => [
    const ConstructionLesson(
      id: 'lesson_electrical_full',
      categoryId: 'cat_14',
      title: 'Electrical Execution: Conduits, Wiring, DB, Earthing & Commissioning',
      targetRoles: ['Site Engineer', 'Safety Personnel', 'Zone Manager'],
      objectives: [
        'Execute 9-step electrical installation from drawing verification to commissioning.',
        'Verify conduit routing, cable sizing, DB protection (MCB/RCCB), and earthing continuity.',
        'Enforce electrical isolation and authorized-personnel testing.',
      ],
      introduction: 'Covers concealed & surface conduit installation, cable tray/laying, distribution board termination, earthing, lighting/switches, and statutory testing.',
      importance: 'Faulty polarity, undersized wires, or missing RCCB/earthing cause fire and electrocution hazards.',
      requiredMaterials: [
        'FRLS PVC/GI conduits, bends & junction boxes (IS 9537)',
        'IS 694 copper FRLS cables (Red/Yellow/Blue phase, Black neutral, Green earth)',
        'DB enclosure with MCB, MCCB, and 30mA RCCB/RCBO',
        'Earthing electrode, GI/copper strip & backfill compound (IS 3043)',
      ],
      toolsEquipment: [
        '500V/1000V Megger (Insulation Resistance tester)',
        'Earth resistance tester, multimeter, clamp meter & phase/polarity tester',
        'Wall chaser, insulated hand tools & lockout/tagout kit',
      ],
      references: [
        LearningReference(
          code: 'IS 732:2019',
          title: 'Code of Practice for Electrical Wiring Installations',
          requirementType: 'Applicable Indian Standard',
          verifiedDate: '2026-12-08',
        ),
        LearningReference(
          code: 'IS 3043:2018',
          title: 'Code of Practice for Earthing',
          requirementType: 'Applicable Indian Standard',
          verifiedDate: '2026-12-08',
        ),
      ],
      measurementTables: [
        MeasurementTable(
          title: 'Circuit Sizing & Protection (230V Single-Phase Reference)',
          headers: ['Circuit', 'Copper Wire', 'MCB Rating', 'Earth Wire'],
          rows: [
            [
              'Lighting & Fans',
              '1.5 sq.mm',
              '6A / 10A Type B',
              '1.0 sq.mm Green',
            ],
            ['6A Sockets', '1.5 sq.mm', '10A Type B', '1.5 sq.mm Green'],
            [
              '16A Power / Geyser',
              '2.5 sq.mm',
              '16A Type C',
              '1.5 sq.mm Green',
            ],
            [
              'Split AC (1.5–2T)',
              '4.0 sq.mm',
              '20A / 25A Type C',
              '2.5 sq.mm Green',
            ],
          ],
          note: 'Verify exact cable size and breaker curve against approved electrical load schedule.',
        ),
      ],
      preparationMethod: [
        'Verify latest approved electrical SLD, layout, and load schedule.',
        'Coordinate wall chases and slab conduit drops with structural drawings (do not chase RCC columns).',
      ],
      executionSteps: [
        ExecutionStep(
          stepNumber: 1,
          activity: 'Drawing Verification',
          description: 'Verify electrical layout, circuit schedule, load schedule, and architectural/structural coordination.',
          materials: 'Approved GFC electrical drawings',
          tools: 'Drawing set & scale',
          measurement: 'Grid & room dimensions',
          qualityCheck: 'Latest revision stamped',
          safety: 'Identify existing live services',
          expectedResult: 'Zero clashes with RCC members or plumbing shafts',
        ),
        ExecutionStep(
          stepNumber: 2,
          activity: 'Site Marking & Conduit Installation',
          description: 'Mark switchboards, sockets, DBs and light points; chase masonry and fix concealed conduits before plaster.',
          materials: 'FRLS PVC conduit, saddles, GI boxes',
          tools: 'Wall chaser, laser level, tape',
          measurement:
              'Mounting heights per drawing; min 20 mm cover before plaster',
          qualityCheck: 'Continuous conduit, smooth bends, sealed boxes',
          safety: 'Dust mask, goggles, ear protection',
          expectedResult: 'Conduits aligned and secured prior to plastering',
        ),
        ExecutionStep(
          stepNumber: 3,
          activity: 'Cable Laying, DB & Earthing',
          description: 'Draw colour-coded cables, terminate DB with MCB/RCCB, and bond earthing conductors.',
          materials: 'IS 694 FRLS wire, ferrules, DB, RCCB',
          tools: 'Crimping tool, torque screwdriver',
          measurement: 'Tightness & circuit ferrule labels',
          qualityCheck: 'Correct phase-neutral-earth colour coding & polarity',
          safety: 'Lockout/tagout; no live work',
          expectedResult:
              'Labeled circuits with 30mA RCCB & verified earth bond',
        ),
        ExecutionStep(
          stepNumber: 4,
          activity: 'Electrical Testing & Commissioning',
          description: 'Conduct IR (Megger), continuity, polarity, earth resistance & RCCB trip tests by authorized engineer.',
          materials: 'Test log sheets',
          tools: 'Megger, earth tester, RCD tester',
          measurement: 'IR, earth continuity & trip time per IS 732 / CEA',
          qualityCheck: 'All circuits pass IR, polarity & RCCB functional trip',
          safety: 'Authorized personnel only; clear area before energization',
          expectedResult: 'Signed commissioning certificate & panel directory',
        ),
      ],
      qualityInspection: 'Check conduit continuity pre-plaster, wire colour/size, DB ferruling, IR test, polarity, and RCCB trip.',
      inspectionChecklist: [
        LessonChecklistItem(
          id: 'el_1',
          phase: 'Before Work',
          item: 'Conduit depth & RCC protection',
          whatToInspect: 'Ensure no horizontal chases in RCC columns/beams and >=20 mm cover.',
          howToInspect: 'Visual + depth check before plaster',
          standardRef: 'IS 732 / Structural Notes',
          acceptanceCriteria: 'No structural members cut',
        ),
        LessonChecklistItem(
          id: 'el_2',
          phase: 'After Work',
          item: 'IR, polarity & RCCB functional test',
          whatToInspect:
              'Verify phase on switch, earth continuity, and 30mA RCCB trip.',
          howToInspect: 'Megger & RCD tester log',
          standardRef: 'IS 732:2019',
          acceptanceCriteria: 'Recorded pass before energization',
        ),
      ],
      safetyChecklist: [
        'Apply Lockout/Tagout (LOTO) before any termination or testing.',
        'Use insulated tools, rubber mats, and arc-rated PPE where applicable.',
        'Never energize incomplete or untested circuits.',
      ],
      testingMethods: [
        'Insulation Resistance (Megger) test',
        'Continuity & Polarity test',
        'Earth continuity & Earth resistance test',
        'RCCB/RCBO functional trip test',
      ],
      commonMistakes: [
        'Chasing structural columns/beams horizontally for conduits.',
        'Swapping neutral/phase polarity or omitting green earth continuity wire.',
      ],
      defectIdentification: [
        'Loose DB lugs causing overheating',
        'Unlabeled circuits or missing RCCB protection',
      ],
      correctiveActions: [
        'Re-terminate with proper lugs & ferrules; re-test IR/polarity before re-inspection.',
      ],
      practicalExample: 'Single-phase 230V lighting + socket circuit verification before false-ceiling closure.',
      calculationExample: 'Educational Example (verify against electrical design): Connected load P = 2,300 W at 230 V, PF = 0.9 => I = 2300 / (230 × 0.9) = 11.1 A. Select circuit breaker & cable per approved load schedule (not a substitute for engineer design).',
      finalApproval: 'Qualified Electrical Engineer signs test & commissioning sheet prior to energization.',
      quiz: [
        QuizQuestion(
          question: 'Who is permitted to conduct electrical Megger & energization testing?',
          options: [
            'Any helper on site',
            'Qualified and authorized electrical personnel only',
            'Plumbing subcontractor',
          ],
          correctIndex: 1,
          explanation: 'Electrical testing and energization must only be performed by qualified, authorized personnel under LOTO.',
        ),
      ],
    ),
    const ConstructionLesson(
      id: 'lesson_plumbing_full',
      categoryId: 'cat_13',
      title: 'Plumbing Execution: Water Supply, Drainage Slopes, Fixtures & Testing',
      targetRoles: ['Site Engineer', 'QA/QC', 'Zone Manager'],
      objectives: [
        'Execute 8-step plumbing installation from layout marking to commissioning.',
        'Verify pipe material/pressure class, drainage slopes, traps, and fixture rough-ins.',
        'Perform hydrostatic pressure and drainage flow testing before concealing pipes.',
      ],
      introduction: 'Covers cold/hot water supply (CPVC/uPVC), SWR soil/waste & rainwater drainage, floor/gully traps, manholes, tanks, pumps, and sanitary fixtures.',
      importance: 'Concealed pipe leaks or reverse drainage slopes require breaking finished tiles and waterproofing.',
      requiredMaterials: [
        'CPVC SDR-11/13.5 hot & cold water pipes & solvent cement',
        'uPVC / SWR Type A & Type B drainage pipes & rubber ring/solvent joints',
        'Floor traps (nahani traps), gully traps & CI/RCC manhole covers',
      ],
      toolsEquipment: [
        'Hand-operated hydrostatic pressure test pump with calibrated gauge',
        'Spirit level, laser level, pipe cutter & chamfering tool',
      ],
      references: [
        LearningReference(
          code: 'IS 1742 / NBC Part 9',
          title: 'Building Drainage & Plumbing Services',
          requirementType: 'Applicable Indian Standard',
          verifiedDate: '2026-12-08',
        ),
      ],
      measurementTables: [
        MeasurementTable(
          title: 'Plumbing Slopes & Testing Reference',
          headers: ['Parameter', 'Typical Reference', 'Inspection Method'],
          rows: [
            [
              'SWR Drain Slope',
              '1:40 to 1:60 (per approved invert drawing)',
              'Spirit level + water flow test',
            ],
            [
              'Hydrostatic Pressure Test',
              'Per approved spec / 1.5× working pressure (hold without drop)',
              'Calibrated pressure gauge',
            ],
            [
              'Fixture Rough-in Heights',
              'Project-specific – Refer to approved plumbing drawing',
              'Steel tape from FFL',
            ],
          ],
          note: 'Always perform hydrostatic pressure test before wall chasing closure or sunken slab filling.',
        ),
      ],
      preparationMethod: [
        'Check pipe material submittals, pressure rating, and sleeve positions in RCC beams/slabs.',
      ],
      executionSteps: [
        ExecutionStep(
          stepNumber: 1,
          activity: 'Drawing Verification & Site Marking',
          description: 'Verify water supply & drainage layouts; mark fixture points, sleeves, and invert levels.',
          materials: 'Approved GFC plumbing drawings',
          tools: 'Chalk line, laser level, tape',
          measurement: 'FFL & invert levels',
          qualityCheck: 'Matches architectural fixture layout',
          safety: 'Safe shaft & trench access',
          expectedResult: 'Clear sleeve & chase markings',
        ),
        ExecutionStep(
          stepNumber: 2,
          activity: 'Supply & Drainage Pipe Installation',
          description: 'Install CPVC supply & SWR drain lines with proper clamp spacing, traps, cleanouts, and vents.',
          materials: 'CPVC/SWR pipes, solvent, clamps',
          tools: 'Pipe cutter, spirit level',
          measurement: 'Slope 1:40–1:60; clamp spacing per manufacturer',
          qualityCheck: 'Clean chamfered solvent joints; no reverse slope',
          safety: 'Ventilation when using solvent cement; hot-work permit if needed',
          expectedResult: 'Supported, leak-free piping',
        ),
        ExecutionStep(
          stepNumber: 3,
          activity: 'Pressure, Flow & Fixture Commissioning',
          description: 'Hydro-test supply lines, flood-test drains & traps, install sanitary fixtures, and verify zero leaks.',
          materials: 'Water, sanitary fixtures, sealant',
          tools: 'Hydrostatic test pump & gauge',
          measurement: 'Zero gauge pressure drop over specified hold duration',
          qualityCheck:
              'No weeping joints; smooth drainage flow & trap water seal',
          safety: 'Bleed air safely before pressurizing',
          expectedResult: 'Signed plumbing pressure & flow test record',
        ),
      ],
      qualityInspection: 'Verify pressure class, drain gradient, trap seals, sleeve waterproofing, and hydrostatic test hold.',
      inspectionChecklist: [
        LessonChecklistItem(
          id: 'pl_1',
          phase: 'During Work',
          item: 'Drainage invert slope & trap seal',
          whatToInspect: 'Confirm continuous downward slope toward stack/manhole and >=50 mm water seal in traps.',
          howToInspect: 'Spirit level + bucket flow test',
          standardRef: 'NBC Part 9',
          acceptanceCriteria: 'Zero ponding or backflow',
        ),
        LessonChecklistItem(
          id: 'pl_2',
          phase: 'After Work',
          item: 'Hydrostatic pressure test before concealment',
          whatToInspect: 'Pressurize supply lines and monitor gauge for leaks before plaster/tiling.',
          howToInspect: 'Calibrated gauge observation',
          standardRef: 'Approved Plumbing Spec',
          acceptanceCriteria: 'Zero pressure drop & zero joint leaks',
        ),
      ],
      safetyChecklist: [
        'Maintain safe access/barricading around plumbing shafts and deep trenches.',
        'Store solvent cements away from sparks/open flames with adequate ventilation.',
      ],
      testingMethods: [
        'Hydrostatic pressure test for water supply',
        'Drainage flow & ball/mirror test where specified',
        'Trap & fixture leakage test',
      ],
      commonMistakes: [
        'Concealing CPVC joints before pressure testing.',
        'Using 90° sharp elbows on horizontal soil lines instead of Y-junctions/45° bends.',
      ],
      defectIdentification: [
        'Weeping solvent joints',
        'Foul odour due to missing trap seal or vent',
      ],
      correctiveActions: [
        'Cut out leaking section, re-joint with fresh fittings, and repeat hydrostatic pressure test.',
      ],
      practicalExample: 'Bathroom rough-in and hydrostatic test prior to sunken-slab waterproofing.',
      calculationExample: 'Educational Example: For a 12 m horizontal 110 mm SWR run at 1:60 slope => fall = 12,000 / 60 = 200 mm difference between start and outlet invert. Verify actual hydraulic sizing with MEP consultant.',
      finalApproval: 'QA/QC & MEP Engineer sign pressure/flow test sheet prior to concealment.',
      quiz: [
        QuizQuestion(
          question: 'When must hydrostatic pressure testing be completed for concealed CPVC lines?',
          options: [
            'After tiling is finished',
            'Before plastering or concealing pipes',
            'Only after building handover',
          ],
          correctIndex: 1,
          explanation: 'All concealed supply lines must pass hydrostatic pressure testing before closing walls or floors.',
        ),
      ],
    ),
  ];
}
