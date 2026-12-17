/// Civil Site Checks — five complete educational learning contents for IRIS Lite.
///
/// Educational only: completion does not approve real site work.
/// Numerical limits are stated only as references to applicable project specs / IS codes.
library;

import 'package:flutter/material.dart';

import 'construction_learning_data.dart';

class CivilSiteCheckContent {
  const CivilSiteCheckContent({
    required this.number,
    required this.lesson,
    required this.shortDescription,
    required this.durationMinutes,
    required this.difficulty,
    required this.icon,
    required this.topics,
    required this.learningOutcome,
    required this.commonMistakesExtra,
    required this.safetyNotes,
    required this.procedureSteps,
  });

  final int number;
  final ConstructionLesson lesson;
  final String shortDescription;
  final int durationMinutes;
  final String difficulty; // Beginner | Intermediate | Advanced
  final IconData icon;
  final List<String> topics;
  final String learningOutcome;
  final List<String> commonMistakesExtra;
  final List<String> safetyNotes;
  final List<String> procedureSteps;

  String get id => lesson.id;
  String get title => lesson.title;
  int get checklistCount => lesson.inspectionChecklist.length;
}

class CivilSiteChecksCatalog {
  CivilSiteChecksCatalog._();

  static const String categoryId = 'cat_civil_site_checks';
  static const String categoryTitle = 'Civil Site Checks';
  static const String categorySummary =
      'Step-by-step civil inspection learning for Site Engineers and construction teams.';

  static final List<CivilSiteCheckContent> contents = [
    _content01(),
    _content02(),
    _content03(),
    _content04(),
    _content05(),
  ];

  static CivilSiteCheckContent? byId(String id) {
    for (final c in contents) {
      if (c.id == id) return c;
    }
    return null;
  }

  static List<ConstructionLesson> asLessons() =>
      contents.map((c) => c.lesson).toList();
}

CivilSiteCheckContent _content01() {
  return CivilSiteCheckContent(
    number: 1,
    durationMinutes: 35,
    difficulty: 'Beginner',
    icon: Icons.map_outlined,
    shortDescription:
        'Inspect site readiness before construction: boundaries, layout, levels, drainage, and initial safety.',
    learningOutcome:
        'The learner should understand how to verify site readiness before construction begins.',
    topics: const [
      'Site boundary verification',
      'Site clearing and preparation',
      'Site access and working space',
      'Site layout and grid marking',
      'Building dimensions verification',
      'Centreline marking',
      'Level and benchmark verification',
      'Site drainage and water management',
      'Material storage arrangements',
      'Initial safety arrangements',
    ],
    procedureSteps: const [
      'Collect approved setting-out / architectural / structural drawings and latest revisions.',
      'Walk the site boundary with reference pegs / survey points from the surveyor.',
      'Confirm setbacks and boundary offsets against approved drawings and local authority conditions.',
      'Verify gridlines, centrelines, and building footprint marking on ground.',
      'Confirm temporary benchmark (TBM) and reference levels with instrument checks.',
      'Inspect access roads, working space, drainage paths, and material storage zones.',
      'Record hazards and confirm initial safety arrangements before mobilisation.',
    ],
    commonMistakesExtra: const [
      'Using superseded drawing revisions for setting out.',
      'Assuming boundary pegs without cross-checking with surveyor coordinates.',
      'Ignoring temporary drainage, causing water ponding in excavation areas.',
      'Storing cement / steel in unprepared areas exposed to moisture.',
    ],
    safetyNotes: const [
      'Wear PPE (helmet, safety shoes, high-visibility vest) during site walkover.',
      'Fence or barricade open pits, wells, and unstable edges before work starts.',
      'Confirm overhead power lines and underground utilities before excavation planning.',
      'Keep access clear for emergency vehicles.',
    ],
    lesson: ConstructionLesson(
      id: 'csc_01_site_prep',
      categoryId: CivilSiteChecksCatalog.categoryId,
      title: 'Site Preparation & Layout Checks',
      targetRoles: const [
        'Site Engineer',
        'Zone Manager',
        'QA/QC',
        'Safety Personnel',
      ],
      objectives: const [
        'Explain why site preparation checks prevent layout and boundary errors.',
        'Verify boundary, setback, grid, centreline, and benchmark against approved drawings.',
        'Identify access, drainage, storage, and initial safety readiness before construction.',
      ],
      introduction:
          'Site preparation and layout checks confirm that the ground is ready and correctly marked before excavation or foundation work. Errors at this stage propagate into every subsequent activity.',
      importance:
          'Incorrect boundaries, grids, or levels can cause encroachment, dimensional disputes, rework, and safety risks. Verification against approved drawings is mandatory before starting construction.',
      requiredMaterials: const [
        'Approved architectural / structural / survey drawings (latest revision)',
        'Setting-out pegs, nails, string lines, lime powder (as used on site)',
        'Measuring tape, ranging rods, and survey instrument as available',
      ],
      toolsEquipment: const [
        'Measuring tape / total station / auto level (as available on site)',
        'Spirit level, plumb bob, chalk line',
        'PPE for walkover inspection',
      ],
      references: const [
        LearningReference(
          code: 'Approved project drawings',
          title: 'Architectural, structural & survey setting-out drawings',
          requirementType: 'Project Spec',
          verifiedDate: '2026-05-04',
        ),
        LearningReference(
          code: 'NBC / Local authority conditions',
          title: 'Setbacks and site development conditions (where applicable)',
          requirementType: 'Mandatory Code (where adopted)',
          verifiedDate: '2026-05-04',
        ),
      ],
      measurementTables: const [
        MeasurementTable(
          title: 'Layout verification references (project-specific)',
          headers: ['Check', 'Reference', 'Action if mismatch'],
          rows: [
            [
              'Boundary / setback',
              'Survey plan + authority conditions',
              'Stop and raise RFI / surveyor review',
            ],
            [
              'Grid / centreline',
              'Approved architectural & structural grids',
              'Re-mark and re-verify before excavation',
            ],
            [
              'Benchmark / levels',
              'Established TBM / GTS as on drawings',
              'Do not excavate until levels confirmed',
            ],
          ],
          note:
              'Do not invent universal setback or level tolerances. Use values on approved drawings and project specifications.',
        ),
      ],
      preparationMethod: const [
        'Confirm latest drawing revision numbers before visiting site.',
        'Coordinate with surveyor for control points and TBM.',
        'Plan walkover route covering boundary, access, drainage, and storage areas.',
      ],
      executionSteps: const [
        ExecutionStep(
          stepNumber: 1,
          activity: 'Drawing & survey check',
          description:
              'Verify you hold the latest approved setting-out drawings and survey notes.',
          materials: 'Approved drawings, revision log',
          tools: 'Drawing register / soft copy viewer',
          measurement: 'Revision number matches issue for construction',
          qualityCheck: 'No superseded sheets in use',
          safety: 'N/A',
          expectedResult: 'Correct drawing set confirmed',
        ),
        ExecutionStep(
          stepNumber: 2,
          activity: 'Boundary & setback verification',
          description:
              'Walk boundary pegs and measure setbacks against approved plans.',
          materials: 'Pegs / markers as existing',
          tools: 'Tape / survey instrument',
          measurement: 'As per approved drawings',
          qualityCheck: 'No encroachment or missing markers',
          safety: 'Watch uneven ground and open edges',
          expectedResult: 'Boundary and setbacks verified or deviations recorded',
        ),
        ExecutionStep(
          stepNumber: 3,
          activity: 'Grid, centreline & level checks',
          description:
              'Confirm gridlines, building centrelines, and TBM levels before excavation.',
          materials: 'Lime / string lines',
          tools: 'Auto level / total station',
          measurement: 'Against drawing grids and TBM',
          qualityCheck: 'Markings clear and cross-checked',
          safety: 'Keep clear of traffic and plant',
          expectedResult: 'Layout ready for excavation',
        ),
      ],
      qualityInspection:
          'Compare every critical dimension and level to approved drawings. Photograph control points and record any deviation before work proceeds.',
      inspectionChecklist: const [
        LessonChecklistItem(
          id: 'csc01_c1',
          phase: 'Before Work',
          item: 'Verify approved site drawings',
          whatToInspect: 'Latest architectural, structural, and survey drawings',
          howToInspect:
              'Check revision cloud / issue date against drawing register',
          standardRef: 'Approved project drawings',
          acceptanceCriteria:
              'Only current IFC / approved revision is used for setting out',
        ),
        LessonChecklistItem(
          id: 'csc01_c2',
          phase: 'Before Work',
          item: 'Check boundary and setback measurements',
          whatToInspect: 'Boundary pegs and setback distances',
          howToInspect: 'Measure from fixed survey points / walls as marked',
          standardRef: 'Survey plan / authority setback conditions',
          acceptanceCriteria:
              'Matches approved plan; deviations logged and escalated',
        ),
        LessonChecklistItem(
          id: 'csc01_c3',
          phase: 'Before Work',
          item: 'Check gridline markings',
          whatToInspect: 'Grid / centreline marks on ground',
          howToInspect: 'Trace grids and cross-check intersections',
          standardRef: 'Approved structural/architectural grids',
          acceptanceCriteria: 'Grid intersections match drawing layout',
        ),
        LessonChecklistItem(
          id: 'csc01_c4',
          phase: 'Before Work',
          item: 'Verify dimensions against drawings',
          whatToInspect: 'Overall building footprint dimensions',
          howToInspect: 'Measure critical lengths and offsets',
          standardRef: 'Approved drawings',
          acceptanceCriteria: 'Within project-specified setting-out tolerance',
        ),
        LessonChecklistItem(
          id: 'csc01_c5',
          phase: 'Before Work',
          item: 'Check benchmark and reference levels',
          whatToInspect: 'Temporary benchmark and reference levels',
          howToInspect: 'Instrument check against established TBM',
          standardRef: 'Survey notes / drawings',
          acceptanceCriteria: 'TBM intact and levels confirmed',
        ),
        LessonChecklistItem(
          id: 'csc01_c6',
          phase: 'Before Work',
          item: 'Check site accessibility',
          whatToInspect: 'Access roads and working space',
          howToInspect: 'Walk access routes for plant and materials',
          standardRef: 'Site logistics plan (if any)',
          acceptanceCriteria: 'Safe access available for planned activities',
        ),
        LessonChecklistItem(
          id: 'csc01_c7',
          phase: 'Before Work',
          item: 'Confirm material storage locations',
          whatToInspect: 'Cement, steel, aggregate storage areas',
          howToInspect: 'Inspect platforms, cover, drainage, segregation',
          standardRef: 'Project material handling requirements',
          acceptanceCriteria: 'Storage areas prepared and protected',
        ),
        LessonChecklistItem(
          id: 'csc01_c8',
          phase: 'Safety',
          item: 'Identify potential site hazards',
          whatToInspect: 'Open pits, utilities, unstable slopes, live services',
          howToInspect: 'Walkover hazard spotting with site team',
          standardRef: 'Site HSE plan',
          acceptanceCriteria: 'Hazards listed with controls before mobilisation',
        ),
      ],
      safetyChecklist: const [
        'PPE worn during inspection',
        'Open edges / pits barricaded',
        'Underground / overhead utilities identified',
        'Emergency access kept clear',
      ],
      testingMethods: const [
        'Instrument verification of TBM and critical levels',
        'Tape / survey re-measurement of setbacks and grids',
      ],
      commonMistakes: const [
        'Setting out from outdated drawings',
        'Skipping surveyor cross-check of control points',
        'Poor drainage planning before excavation',
      ],
      defectIdentification: const [
        'Missing or disturbed boundary pegs',
        'Grid marks offset from drawing intersections',
        'Water ponding in proposed foundation zones',
      ],
      correctiveActions: const [
        'Stop work and request surveyor re-establishment of control',
        'Re-issue correct drawing revision to site team',
        'Provide temporary drainage before excavation',
      ],
      practicalExample:
          'Before excavation for a residential footing grid, the Site Engineer verifies A1–D4 grids against the structural GA, confirms the TBM with an auto level, and photographs setback measurements from the east boundary wall.',
      calculationExample:
          'Dimension checks are comparison checks against approved drawings. Do not invent a universal ±mm tolerance — use the project specification or surveyor instruction.',
      finalApproval:
          'Educational completion only. Actual site work proceeds only after authorized site inspection / surveyor confirmation as per project ITP.',
      quiz: const [
        QuizQuestion(
          question:
              'What should you do first before verifying grid markings on site?',
          options: [
            'Start excavation to save time',
            'Confirm you have the latest approved drawings',
            'Ask labour to mark grids from memory',
            'Ignore survey pegs if walls look correct',
          ],
          correctIndex: 1,
          explanation:
              'Layout checks must always start from the current approved drawing set and survey control.',
        ),
        QuizQuestion(
          question:
              'Why is temporary benchmark (TBM) verification important?',
          options: [
            'It only matters for painting',
            'It controls reference levels for excavation and foundations',
            'It replaces structural drawings',
            'It is optional if the ground looks flat',
          ],
          correctIndex: 1,
          explanation:
              'All excavation and foundation levels relate to established benchmarks. Unverified TBMs cause depth and level errors.',
        ),
        QuizQuestion(
          question:
              'If setback measurements disagree with the approved plan, you should:',
          options: [
            'Continue and adjust later',
            'Stop and escalate for surveyor / design review',
            'Average the two values',
            'Move the boundary peg quietly',
          ],
          correctIndex: 1,
          explanation:
              'Boundary and setback mismatches can create legal and structural issues. Work must not proceed until resolved.',
        ),
      ],
    ),
  );
}

CivilSiteCheckContent _content02() {
  return CivilSiteCheckContent(
    number: 2,
    durationMinutes: 40,
    difficulty: 'Intermediate',
    icon: Icons.foundation_outlined,
    shortDescription:
        'Inspect excavation dimensions, soil conditions, PCC, footing steel, cover, and formwork before concrete.',
    learningOutcome:
        'The learner should understand foundation inspection and the importance of approval before concrete placement.',
    topics: const [
      'Excavation dimensions',
      'Excavation depth',
      'Foundation layout',
      'Soil condition observation',
      'Excavation bottom-level verification',
      'Dewatering and water accumulation',
      'Foundation PCC preparation',
      'Footing reinforcement inspection',
      'Cover block placement',
      'Foundation formwork inspection',
      'Pre-concrete approval checks',
    ],
    procedureSteps: const [
      'Confirm foundation layout and excavation limits from approved structural drawings.',
      'Measure length, width, and depth of excavation against drawings.',
      'Observe soil condition; report unexpected soft spots, water, or filled ground.',
      'Verify excavation bottom level relative to TBM / drawing levels.',
      'Ensure dewatering and no standing water before PCC.',
      'Inspect PCC thickness and surface readiness.',
      'Inspect footing reinforcement, cover blocks, and formwork.',
      'Record observations and obtain required pre-concrete approval per project ITP.',
    ],
    commonMistakesExtra: const [
      'Pouring concrete with water standing in excavation.',
      'Skipping cover blocks under footing mesh.',
      'Accepting excavation depth “by eye” without level check.',
      'Ignoring soil changes that need engineer review.',
    ],
    safetyNotes: const [
      'Provide safe access into excavation; never jump into pits.',
      'Shore or batter sides as required by depth and soil conditions.',
      'Keep spoil heaps clear of excavation edges.',
      'Barricade open excavations and provide lighting if needed.',
    ],
    lesson: ConstructionLesson(
      id: 'csc_02_excavation_foundation',
      categoryId: CivilSiteChecksCatalog.categoryId,
      title: 'Excavation & Foundation Checks',
      targetRoles: const ['Site Engineer', 'QA/QC', 'Safety Personnel'],
      objectives: const [
        'Inspect excavation geometry and bottom level against approved drawings.',
        'Observe soil and water conditions that may affect foundations.',
        'Complete pre-concrete checks for PCC, rebar, cover, and formwork.',
      ],
      introduction:
          'Excavation and foundation checks protect structural performance. Concrete must not be placed until geometry, levels, soil conditions, reinforcement, and formwork are verified.',
      importance:
          'Undersized footings, incorrect depth, poor cover, or wet bases reduce foundation capacity and durability. Pre-pour approval is a critical hold point.',
      requiredMaterials: const [
        'Approved foundation drawings and bar bending schedule (if issued)',
        'PCC materials as specified',
        'Cover blocks of specified cover',
      ],
      toolsEquipment: const [
        'Measuring tape, auto level / staff',
        'Rebar gauge / scale',
        'PPE and excavation access ladder',
      ],
      references: const [
        LearningReference(
          code: 'IS 456:2000',
          title: 'Plain and Reinforced Concrete — cover and concreting practice',
          requirementType: 'Mandatory Code (where adopted by Zone spec)',
          verifiedDate: '2026-05-04',
        ),
        LearningReference(
          code: 'Approved structural drawings',
          title: 'Foundation layout, sizes, levels, reinforcement',
          requirementType: 'Project Spec',
          verifiedDate: '2026-05-04',
        ),
      ],
      measurementTables: const [
        MeasurementTable(
          title: 'Foundation inspection references',
          headers: ['Item', 'Check against', 'Note'],
          rows: [
            [
              'Excavation L×W×D',
              'Structural foundation drawing',
              'Use drawing values only',
            ],
            [
              'PCC thickness',
              'Specification / drawing note',
              'Do not invent thickness',
            ],
            [
              'Clear cover',
              'IS 456 / structural drawing (as adopted)',
              'Use specified cover blocks',
            ],
          ],
          note:
              'Cover, PCC thickness, and footing sizes must match project drawings and specifications.',
        ),
      ],
      preparationMethod: const [
        'Confirm foundation mark-out matches grid and centreline.',
        'Ensure excavation method and safety controls are in place.',
        'Plan inspection before PCC and again before RCC pour.',
      ],
      executionSteps: const [
        ExecutionStep(
          stepNumber: 1,
          activity: 'Excavation geometry check',
          description: 'Measure excavation location, length, width, and depth.',
          materials: 'N/A',
          tools: 'Tape, level',
          measurement: 'As per foundation drawing',
          qualityCheck: 'Bottom level and plan dimensions verified',
          safety: 'Safe access into excavation',
          expectedResult: 'Geometry accepted or corrected',
        ),
        ExecutionStep(
          stepNumber: 2,
          activity: 'Soil & water observation',
          description:
              'Inspect bottom soil and standing water; arrange dewatering if needed.',
          materials: 'Dewatering pump if required',
          tools: 'Visual / probe as instructed',
          measurement: 'Bottom dry and level as required',
          qualityCheck: 'Unexpected soil conditions reported',
          safety: 'Watch collapse / water hazards',
          expectedResult: 'Base ready for PCC or hold for engineer review',
        ),
        ExecutionStep(
          stepNumber: 3,
          activity: 'PCC, rebar, cover & formwork',
          description:
              'Verify PCC, footing steel, cover blocks, and formwork before concrete.',
          materials: 'Cover blocks, formwork',
          tools: 'Rebar gauge, tape',
          measurement: 'Dia, spacing, cover per drawings',
          qualityCheck: 'Pre-concrete checklist complete',
          safety: 'Formwork stable; edges protected',
          expectedResult: 'Ready for authorized pour approval',
        ),
      ],
      qualityInspection:
          'Foundation hold points typically include excavation acceptance, PCC acceptance, and reinforcement/formwork acceptance before concrete. Follow the project ITP.',
      inspectionChecklist: const [
        LessonChecklistItem(
          id: 'csc02_c1',
          phase: 'Before Work',
          item: 'Verify excavation location',
          whatToInspect: 'Position relative to grids / centreline',
          howToInspect: 'Measure offsets from marked grids',
          standardRef: 'Foundation drawing',
          acceptanceCriteria: 'Location matches approved layout',
        ),
        LessonChecklistItem(
          id: 'csc02_c2',
          phase: 'During Work',
          item: 'Check length, width, and depth against drawings',
          whatToInspect: 'Excavation dimensions',
          howToInspect: 'Tape and level measurement',
          standardRef: 'Approved structural drawings',
          acceptanceCriteria: 'Within project-specified tolerances',
        ),
        LessonChecklistItem(
          id: 'csc02_c3',
          phase: 'During Work',
          item: 'Check soil conditions and report unexpected changes',
          whatToInspect: 'Bottom soil type / firmness / fill',
          howToInspect: 'Visual inspection; escalate soft spots',
          standardRef: 'Geotechnical / structural instruction',
          acceptanceCriteria: 'Unexpected conditions recorded and reviewed',
        ),
        LessonChecklistItem(
          id: 'csc02_c4',
          phase: 'During Work',
          item: 'Verify bottom level',
          whatToInspect: 'Excavation invert level',
          howToInspect: 'Level from TBM / drawing RL',
          standardRef: 'Foundation levels on drawings',
          acceptanceCriteria: 'Bottom level confirmed before PCC',
        ),
        LessonChecklistItem(
          id: 'csc02_c5',
          phase: 'During Work',
          item: 'Check water accumulation',
          whatToInspect: 'Standing water / seepage',
          howToInspect: 'Visual check of pit bottom',
          standardRef: 'Project concreting requirements',
          acceptanceCriteria: 'No standing water at pour time',
        ),
        LessonChecklistItem(
          id: 'csc02_c6',
          phase: 'During Work',
          item: 'Verify PCC thickness against specifications',
          whatToInspect: 'PCC bed thickness and surface',
          howToInspect: 'Spot thickness checks after casting',
          standardRef: 'Drawing / specification',
          acceptanceCriteria: 'Matches specified PCC thickness',
        ),
        LessonChecklistItem(
          id: 'csc02_c7',
          phase: 'Before Work',
          item: 'Check reinforcement diameter, spacing, and arrangement',
          whatToInspect: 'Footing mesh / bars',
          howToInspect: 'Count bars, measure spacing, check diameter',
          standardRef: 'Structural drawing / BBS',
          acceptanceCriteria: 'Matches approved reinforcement details',
        ),
        LessonChecklistItem(
          id: 'csc02_c8',
          phase: 'Before Work',
          item: 'Verify cover blocks and formwork',
          whatToInspect: 'Cover blocks, shutters, supports',
          howToInspect: 'Confirm cover size and formwork alignment',
          standardRef: 'IS 456 / drawing cover notes',
          acceptanceCriteria: 'Specified cover and stable formwork',
        ),
        LessonChecklistItem(
          id: 'csc02_c9',
          phase: 'Before Work',
          item: 'Record inspection observations before concrete placement',
          whatToInspect: 'Checklist completion and photos',
          howToInspect: 'Fill educational checklist / site format as required',
          standardRef: 'Project ITP',
          acceptanceCriteria:
              'Hold-point observations recorded (educational here)',
        ),
      ],
      safetyChecklist: const [
        'Excavation access ladder / steps provided',
        'Edges barricaded',
        'Spoil kept away from edges',
        'Shoring / battering as required',
      ],
      testingMethods: const [
        'Level verification of excavation bottom',
        'Rebar diameter and spacing checks before pour',
      ],
      commonMistakes: const [
        'Concreting with water in pit',
        'Missing bottom cover blocks',
        'Incorrect excavation depth',
      ],
      defectIdentification: const [
        'Soft / filled soil at foundation base',
        'Rebar resting on soil without cover',
        'Formwork bulging or misaligned',
      ],
      correctiveActions: const [
        'Dewater and clean base before PCC / concrete',
        'Replace missing cover blocks; re-tie steel',
        'Hold pour until engineer reviews soil change',
      ],
      practicalExample:
          'Before footing concrete, the Site Engineer measures pit depth from TBM, confirms no water, checks footing mesh spacing against the structural detail, and verifies cover blocks on all sides.',
      calculationExample:
          'Compare measured excavation depth to drawing foundation level. Do not assume a standard depth for all footings.',
      finalApproval:
          'Educational only. Real concrete placement requires authorized inspection clearance under the project ITP.',
      quiz: const [
        QuizQuestion(
          question:
              'Standing water in an excavation before foundation concrete should be:',
          options: [
            'Ignored if less than 50 mm',
            'Removed; base must be suitable before concreting',
            'Covered with extra cement',
            'Accepted if PCC was cast earlier',
          ],
          correctIndex: 1,
          explanation:
              'Water at the base affects concrete quality and foundation integrity. Dewater and prepare the base as required.',
        ),
        QuizQuestion(
          question: 'Cover blocks under footing reinforcement are used to:',
          options: [
            'Increase steel weight',
            'Maintain specified concrete cover',
            'Replace formwork',
            'Mark gridlines',
          ],
          correctIndex: 1,
          explanation:
              'Cover blocks maintain the clear cover specified on drawings / IS 456 practice adopted by the project.',
        ),
        QuizQuestion(
          question:
              'Unexpected soft soil at excavation bottom should be:',
          options: [
            'Filled with brick bats without record',
            'Reported for engineer / geotech review',
            'Ignored if the pit looks large enough',
            'Covered with plastic sheet only',
          ],
          correctIndex: 1,
          explanation:
              'Soil conditions affect foundation design. Unexpected conditions must be escalated before concreting.',
        ),
      ],
    ),
  );
}

CivilSiteCheckContent _content03() {
  return CivilSiteCheckContent(
    number: 3,
    durationMinutes: 45,
    difficulty: 'Intermediate',
    icon: Icons.grid_on_outlined,
    shortDescription:
        'Inspect RCC reinforcement, formwork, and concrete placement, compaction, and curing stages.',
    learningOutcome:
        'The learner should understand the important inspection stages of RCC construction.',
    topics: const [
      'Reinforcement bar diameter',
      'Reinforcement spacing',
      'Bar bending and placement',
      'Lap length and development length',
      'Concrete cover',
      'Stirrup and tie arrangement',
      'Formwork alignment',
      'Formwork stability and supports',
      'Embedded items and openings',
      'Concrete grade verification',
      'Concrete workability and slump testing as specified',
      'Concrete placement and compaction',
      'Curing arrangements',
    ],
    procedureSteps: const [
      'Review approved structural drawings and BBS for the member to be cast.',
      'Inspect bar diameter, spacing, laps, stirrups/ties, and cover blocks.',
      'Check formwork line, level, plumb, supports, and release agent if specified.',
      'Confirm embedded items, sleeves, and openings before pouring.',
      'Verify concrete grade / delivery ticket and required tests (e.g. slump).',
      'Monitor placement, vibration/compaction, and finishing.',
      'Confirm curing method and start time after finishing.',
    ],
    commonMistakesExtra: const [
      'Insufficient cover or displaced cover blocks during pouring.',
      'Laps clustered in the same section without stagger where required.',
      'Inadequate formwork bracing causing bulging.',
      'Adding water on site without authorized mix adjustment.',
    ],
    safetyNotes: const [
      'Secure formwork access platforms and edge protection.',
      'Keep clear of unsupported formwork during stripping.',
      'Use PPE around vibrators and concrete pumps.',
      'Do not stand under suspended concrete buckets.',
    ],
    lesson: ConstructionLesson(
      id: 'csc_03_rcc_checks',
      categoryId: CivilSiteChecksCatalog.categoryId,
      title: 'Reinforcement, Formwork & Concrete Checks',
      targetRoles: const ['Site Engineer', 'QA/QC', 'Zone Manager'],
      objectives: const [
        'Inspect reinforcement and formwork before concrete placement.',
        'Verify concrete grade, workability tests, placement, and compaction.',
        'Confirm curing arrangements after casting.',
      ],
      introduction:
          'RCC quality depends on correct steel, stable formwork, controlled concrete, and proper curing. Inspections happen before, during, and after placement.',
      importance:
          'Errors in cover, laps, compaction, or curing permanently reduce strength and durability of structural members.',
      requiredMaterials: const [
        'TMT reinforcement as per approved grade (e.g. IS 1786 where adopted)',
        'Cover blocks, binding wire, formwork materials',
        'Concrete of approved grade',
      ],
      toolsEquipment: const [
        'Rebar gauge, tape, plumb bob / spirit level',
        'Slump cone & tamping rod (when specified)',
        'Needle vibrator with standby',
      ],
      references: const [
        LearningReference(
          code: 'IS 456:2000',
          title: 'Plain and Reinforced Concrete — Code of Practice',
          requirementType: 'Mandatory Code (where adopted by Zone spec)',
          verifiedDate: '2026-05-04',
        ),
        LearningReference(
          code: 'IS 1786 / SP 34',
          title: 'Reinforcement detailing references (where adopted)',
          requirementType: 'Mandatory Code (where adopted)',
          verifiedDate: '2026-05-04',
        ),
        LearningReference(
          code: 'Approved structural drawings / BBS',
          title: 'Member sizes, bars, cover, concrete grade',
          requirementType: 'Project Spec',
          verifiedDate: '2026-05-04',
        ),
      ],
      measurementTables: const [
        MeasurementTable(
          title: 'RCC inspection references',
          headers: ['Check', 'Reference source', 'Note'],
          rows: [
            ['Bar dia & spacing', 'Structural drawing / BBS', 'Measure on site'],
            [
              'Lap / development',
              'Drawing notes / IS practice adopted',
              'Do not invent lap multiples',
            ],
            [
              'Slump / grade',
              'Mix design / delivery ticket / IS 1199 if specified',
              'Follow project ITP',
            ],
          ],
          note:
              'Use drawing and specification values for cover, laps, and slump. Do not apply universal numbers from memory.',
        ),
      ],
      preparationMethod: const [
        'Clean formwork and verify dimensions before steel fixing completes.',
        'Keep approved drawings at the pour location.',
        'Arrange cube moulds / slump kit if testing is required that day.',
      ],
      executionSteps: const [
        ExecutionStep(
          stepNumber: 1,
          activity: 'Reinforcement inspection',
          description:
              'Check diameter, spacing, bends, laps, stirrups/ties, and cover.',
          materials: 'Cover blocks, binding wire',
          tools: 'Rebar gauge, tape',
          measurement: 'As per drawing / BBS',
          qualityCheck: 'Steel matches approved details',
          safety: 'Watch protruding bars; cap ends if required',
          expectedResult: 'Steel accepted or corrected before pour',
        ),
        ExecutionStep(
          stepNumber: 2,
          activity: 'Formwork & embeds',
          description:
              'Verify alignment, supports, openings, and embedded conduits.',
          materials: 'Formwork / props',
          tools: 'Level, plumb',
          measurement: 'Member size per drawing',
          qualityCheck: 'No gaps, stable supports',
          safety: 'Platforms and bracing secure',
          expectedResult: 'Formwork ready for concrete',
        ),
        ExecutionStep(
          stepNumber: 3,
          activity: 'Concrete place, compact, cure',
          description:
              'Confirm grade/tests, place and vibrate properly, start curing.',
          materials: 'Approved concrete, curing water/compound',
          tools: 'Vibrator, slump kit',
          measurement: 'Slump / cubes as specified',
          qualityCheck: 'No cold joints; adequate compaction',
          safety: 'Pump / bucket exclusion zones',
          expectedResult: 'Member cast and curing started',
        ),
      ],
      qualityInspection:
          'Hold points typically include steel+formwork inspection, concrete acceptance tests, and post-pour curing verification per ITP.',
      inspectionChecklist: const [
        LessonChecklistItem(
          id: 'csc03_c1',
          phase: 'Before Work',
          item: 'Verify reinforcement against approved structural drawings',
          whatToInspect: 'Bar layout for the member',
          howToInspect: 'Compare site steel to drawing / BBS',
          standardRef: 'Structural drawings / BBS',
          acceptanceCriteria: 'Matches approved reinforcement details',
        ),
        LessonChecklistItem(
          id: 'csc03_c2',
          phase: 'Before Work',
          item: 'Check bar diameter and spacing',
          whatToInspect: 'Dia marks and clear spacing',
          howToInspect: 'Gauge diameter; measure centres',
          standardRef: 'Drawing / BBS',
          acceptanceCriteria: 'Dia and spacing as specified',
        ),
        LessonChecklistItem(
          id: 'csc03_c3',
          phase: 'Before Work',
          item: 'Check laps, anchorage, and development requirements',
          whatToInspect: 'Lap locations and lengths',
          howToInspect: 'Measure laps; check stagger if required',
          standardRef: 'Drawing notes / adopted IS practice',
          acceptanceCriteria: 'As specified on drawings / project rules',
        ),
        LessonChecklistItem(
          id: 'csc03_c4',
          phase: 'Before Work',
          item: 'Verify cover blocks',
          whatToInspect: 'Side and bottom cover',
          howToInspect: 'Confirm block size and placement density',
          standardRef: 'IS 456 / drawing cover',
          acceptanceCriteria: 'Specified cover maintained',
        ),
        LessonChecklistItem(
          id: 'csc03_c5',
          phase: 'Before Work',
          item: 'Check shuttering dimensions and alignment',
          whatToInspect: 'Formwork line, level, plumb',
          howToInspect: 'Measure member size; check plumb/level',
          standardRef: 'Structural member sizes',
          acceptanceCriteria: 'Within project formwork tolerances',
        ),
        LessonChecklistItem(
          id: 'csc03_c6',
          phase: 'Before Work',
          item: 'Inspect supports and formwork stability',
          whatToInspect: 'Props, ties, bracing',
          howToInspect: 'Visual + push/stability check of supports',
          standardRef: 'Formwork method statement',
          acceptanceCriteria: 'Stable under pour loads',
        ),
        LessonChecklistItem(
          id: 'csc03_c7',
          phase: 'Before Work',
          item: 'Confirm embedded conduits and openings',
          whatToInspect: 'Sleeves, boxes, openings',
          howToInspect: 'Match MEP / architectural opening marks',
          standardRef: 'Coordinated drawings',
          acceptanceCriteria: 'Embeds correct before pouring',
        ),
        LessonChecklistItem(
          id: 'csc03_c8',
          phase: 'During Work',
          item: 'Verify approved concrete grade and delivery details',
          whatToInspect: 'Grade, mix ID, delivery ticket time',
          howToInspect: 'Check ticket against pour card',
          standardRef: 'Approved mix / pour plan',
          acceptanceCriteria: 'Correct grade within allowed discharge time',
        ),
        LessonChecklistItem(
          id: 'csc03_c9',
          phase: 'During Work',
          item: 'Check concrete testing requirements',
          whatToInspect: 'Slump / cubes as required by ITP',
          howToInspect: 'Perform or witness specified tests',
          standardRef: 'IS 1199 / IS 516 where adopted; project ITP',
          acceptanceCriteria: 'Required tests done and recorded',
        ),
        LessonChecklistItem(
          id: 'csc03_c10',
          phase: 'During Work',
          item: 'Monitor placement and vibration',
          whatToInspect: 'Layer thickness, vibration coverage',
          howToInspect: 'Observe pour; avoid over/under vibration',
          standardRef: 'IS 456 practice / method statement',
          acceptanceCriteria: 'Adequate compaction without segregation',
        ),
        LessonChecklistItem(
          id: 'csc03_c11',
          phase: 'After Work',
          item: 'Record curing arrangements',
          whatToInspect: 'Curing method and start',
          howToInspect: 'Confirm water ponding / wet hessian / compound',
          standardRef: 'IS 456 curing guidance / project spec',
          acceptanceCriteria: 'Curing started as specified',
        ),
      ],
      safetyChecklist: const [
        'Edge protection on formwork platforms',
        'Protruding bars capped where required',
        'Exclusion zone under concrete handling',
        'Electrical safety for vibrators',
      ],
      testingMethods: const [
        'Slump test when specified (IS 1199)',
        'Cube sampling when specified (IS 516)',
      ],
      commonMistakes: const [
        'Displaced cover during vibration',
        'Honeycombing from poor compaction',
        'Late or inadequate curing',
      ],
      defectIdentification: const [
        'Exposed reinforcement',
        'Honeycombs / voids',
        'Formwork bulging',
      ],
      correctiveActions: const [
        'Stop pour if steel/formwork fails inspection',
        'Repair honeycombs only as directed by engineer',
        'Extend curing if interrupted',
      ],
      practicalExample:
          'Before slab pouring, the Site Engineer checks bottom cover, stirrup hooks at beams, formwork props, sleeve positions, and witnesses the slump test from the first transit mixer.',
      calculationExample:
          'Compare measured bar spacing to drawing centres. Lap lengths must follow the structural drawing or adopted code rules — do not invent a fixed “50d” rule unless the drawing/spec states it.',
      finalApproval:
          'Educational completion is not pour approval. Real pours require authorized clearance.',
      quiz: const [
        QuizQuestion(
          question:
              'Before placing concrete, reinforcement should be checked against:',
          options: [
            'Labour experience only',
            'Approved structural drawings / BBS',
            'Previous building on another site',
            'Cement bag labels',
          ],
          correctIndex: 1,
          explanation:
              'Steel must match the approved structural details for that member.',
        ),
        QuizQuestion(
          question: 'Adding water to concrete on site without authorization:',
          options: [
            'Improves strength',
            'May reduce strength and durability',
            'Is always required for pumps',
            'Replaces vibration',
          ],
          correctIndex: 1,
          explanation:
              'Unauthorized water addition increases w/c ratio and can weaken concrete.',
        ),
        QuizQuestion(
          question: 'Curing after concrete placement is important because it:',
          options: [
            'Only improves colour',
            'Supports hydration and strength/durability development',
            'Is optional for columns',
            'Replaces cover blocks',
          ],
          correctIndex: 1,
          explanation:
              'Proper curing supports cement hydration and long-term performance.',
        ),
      ],
    ),
  );
}

CivilSiteCheckContent _content04() {
  return CivilSiteCheckContent(
    number: 4,
    durationMinutes: 35,
    difficulty: 'Beginner',
    icon: Icons.home_work_outlined,
    shortDescription:
        'Inspect brick/block quality, mortar, wall alignment, openings, plaster thickness, and finish.',
    learningOutcome:
        'The learner should understand how to inspect masonry and plastering quality before accepting the work.',
    topics: const [
      'Brick and block quality',
      'Material storage',
      'Mortar preparation',
      'Mortar mix requirements',
      'Wall alignment',
      'Wall verticality and level',
      'Joint thickness',
      'Door and window opening dimensions',
      'Lintel and sill arrangements',
      'Wall junctions',
      'Plaster surface preparation',
      'Plaster thickness',
      'Surface finishing',
      'Curing and crack inspection',
    ],
    procedureSteps: const [
      'Verify brick/block type and storage conditions.',
      'Confirm mortar mix as specified for the work.',
      'Check wall line, level, and plumb as work proceeds.',
      'Inspect joint thickness, bonding, and junctions.',
      'Verify openings, lintels, and sills against drawings.',
      'Inspect plaster preparation, thickness, finish, and curing.',
      'Record defects such as cracks, hollowness, or uneven surfaces.',
    ],
    commonMistakesExtra: const [
      'Using dry bricks without wetting when required by practice/spec.',
      'Thick or irregular mortar joints.',
      'Out-of-plumb walls accepted without correction.',
      'Plastering on dusty / unprepared surfaces.',
    ],
    safetyNotes: const [
      'Scaffolding must be stable with guardrails for height work.',
      'Do not overload working platforms with bricks.',
      'Wear eye protection during chipping / hacking.',
      'Keep openings protected to prevent falls.',
    ],
    lesson: ConstructionLesson(
      id: 'csc_04_masonry_plaster',
      categoryId: CivilSiteChecksCatalog.categoryId,
      title: 'Brickwork, Blockwork & Plastering Checks',
      targetRoles: const ['Site Engineer', 'QA/QC', 'Architect / Design'],
      objectives: const [
        'Inspect masonry materials, mortar, alignment, and openings.',
        'Verify plaster preparation, thickness, finish, and curing.',
        'Identify defects requiring correction before acceptance.',
      ],
      introduction:
          'Masonry and plastering define room accuracy and finish quality. Systematic checks prevent rework in flooring, doors, and painting.',
      importance:
          'Out-of-plumb walls, wrong openings, and poor plaster create costly finishing defects and functional issues.',
      requiredMaterials: const [
        'Approved bricks/blocks',
        'Cement, sand, water for specified mortar/plaster',
        'Chicken mesh at junctions if specified',
      ],
      toolsEquipment: const [
        'Spirit level, plumb bob, mason line, tape',
        'Right angle / wooden squaring tool',
        'Hacking tools for plaster preparation',
      ],
      references: const [
        LearningReference(
          code: 'IS 2212 / IS 2572 (as applicable)',
          title: 'Brickwork / masonry practice references where adopted',
          requirementType: 'Mandatory Code (where adopted)',
          verifiedDate: '2026-05-04',
        ),
        LearningReference(
          code: 'Approved architectural drawings',
          title: 'Wall thicknesses, openings, finishes',
          requirementType: 'Project Spec',
          verifiedDate: '2026-05-04',
        ),
      ],
      measurementTables: const [
        MeasurementTable(
          title: 'Masonry & plaster check references',
          headers: ['Item', 'Reference', 'Note'],
          rows: [
            [
              'Wall thickness / openings',
              'Architectural drawings',
              'Measure on site',
            ],
            [
              'Mortar / plaster mix',
              'Project specification',
              'Do not invent mix ratios',
            ],
            [
              'Plaster thickness',
              'Specification / finish schedule',
              'Spot-check thickness',
            ],
          ],
          note:
              'Joint thickness, mix ratios, and plaster thickness must follow the project specification.',
        ),
      ],
      preparationMethod: const [
        'Soak / wet bricks if required by specification or approved practice.',
        'Set end profiles / bull marks for plaster where used.',
        'Protect completed masonry from rain and impact.',
      ],
      executionSteps: const [
        ExecutionStep(
          stepNumber: 1,
          activity: 'Material & mortar checks',
          description: 'Confirm brick/block quality and mortar preparation.',
          materials: 'Bricks/blocks, mortar materials',
          tools: 'Visual inspection',
          measurement: 'As per approved material submittal',
          qualityCheck: 'No broken / underburnt bricks in structural walls',
          safety: 'Safe stacking height',
          expectedResult: 'Materials accepted for use',
        ),
        ExecutionStep(
          stepNumber: 2,
          activity: 'Wall alignment & openings',
          description: 'Check line, level, plumb, joints, openings, lintels.',
          materials: 'N/A',
          tools: 'Level, plumb, tape',
          measurement: 'Opening sizes per drawing',
          qualityCheck: 'Wall within project alignment tolerances',
          safety: 'Scaffold safe',
          expectedResult: 'Masonry ready for plaster or correction list',
        ),
        ExecutionStep(
          stepNumber: 3,
          activity: 'Plaster checks',
          description:
              'Inspect surface prep, thickness, finish, curing, cracks.',
          materials: 'Plaster mortar',
          tools: 'Thickness gauge / tape spots',
          measurement: 'Thickness per specification',
          qualityCheck: 'No hollow / cracked finish',
          safety: 'Eye protection during hacking',
          expectedResult: 'Plaster accepted or defects listed',
        ),
      ],
      qualityInspection:
          'Accept masonry and plaster only after alignment, openings, thickness, and surface quality checks. Record defects before painting.',
      inspectionChecklist: const [
        LessonChecklistItem(
          id: 'csc04_c1',
          phase: 'Before Work',
          item: 'Verify material quality and approved specifications',
          whatToInspect: 'Brick/block type and condition',
          howToInspect: 'Visual check; confirm approved sample/submittal',
          standardRef: 'Material specification',
          acceptanceCriteria: 'Matches approved materials',
        ),
        LessonChecklistItem(
          id: 'csc04_c2',
          phase: 'During Work',
          item: 'Check mortar preparation',
          whatToInspect: 'Mix proportions and workability',
          howToInspect: 'Observe batching against specified mix',
          standardRef: 'Project specification',
          acceptanceCriteria: 'Mortar prepared as specified',
        ),
        LessonChecklistItem(
          id: 'csc04_c3',
          phase: 'During Work',
          item: 'Check wall dimensions',
          whatToInspect: 'Length / thickness of walls',
          howToInspect: 'Tape measurement',
          standardRef: 'Architectural drawings',
          acceptanceCriteria: 'Matches drawing wall schedule',
        ),
        LessonChecklistItem(
          id: 'csc04_c4',
          phase: 'During Work',
          item: 'Verify line, level, and plumb',
          whatToInspect: 'Wall alignment and verticality',
          howToInspect: 'Spirit level / plumb bob / line',
          standardRef: 'Project workmanship tolerances',
          acceptanceCriteria: 'Within specified tolerances',
        ),
        LessonChecklistItem(
          id: 'csc04_c5',
          phase: 'During Work',
          item: 'Inspect joints and bonding',
          whatToInspect: 'Joint thickness and bond pattern',
          howToInspect: 'Visual + spot measurement of joints',
          standardRef: 'Specification / approved practice',
          acceptanceCriteria: 'Uniform joints and correct bonding',
        ),
        LessonChecklistItem(
          id: 'csc04_c6',
          phase: 'During Work',
          item: 'Verify openings and lintel positions',
          whatToInspect: 'Door/window openings and lintels',
          howToInspect: 'Measure opening sizes and lintel bearing',
          standardRef: 'Door/window schedules & structural lintel details',
          acceptanceCriteria: 'Openings and lintels as drawn',
        ),
        LessonChecklistItem(
          id: 'csc04_c7',
          phase: 'Before Work',
          item: 'Check plaster surface preparation',
          whatToInspect: 'Hacking, cleaning, wetting, mesh if specified',
          howToInspect: 'Visual inspection before plaster',
          standardRef: 'Plaster specification',
          acceptanceCriteria: 'Surface prepared as specified',
        ),
        LessonChecklistItem(
          id: 'csc04_c8',
          phase: 'During Work',
          item: 'Verify plaster thickness against specifications',
          whatToInspect: 'Plaster thickness',
          howToInspect: 'Spot thickness checks',
          standardRef: 'Finish specification',
          acceptanceCriteria: 'Thickness as specified',
        ),
        LessonChecklistItem(
          id: 'csc04_c9',
          phase: 'After Work',
          item: 'Inspect cracks, hollowness, and uneven surfaces',
          whatToInspect: 'Finished plaster surface',
          howToInspect: 'Visual + tapping for hollow spots',
          standardRef: 'Workmanship acceptance criteria',
          acceptanceCriteria: 'Defects listed for rectification',
        ),
        LessonChecklistItem(
          id: 'csc04_c10',
          phase: 'After Work',
          item: 'Record defects requiring correction',
          whatToInspect: 'Snag items for masonry/plaster',
          howToInspect: 'Mark and photograph defects',
          standardRef: 'QA snag process',
          acceptanceCriteria: 'Defect list complete before acceptance',
        ),
      ],
      safetyChecklist: const [
        'Scaffold guardrails in place',
        'Openings protected',
        'Safe material hoisting',
        'PPE for chipping/hacking',
      ],
      testingMethods: const [
        'Plumb and level checks',
        'Hollow-tap check on plaster',
      ],
      commonMistakes: const [
        'Irregular joint thickness',
        'Plaster on unprepared surfaces',
        'Incorrect opening sizes',
      ],
      defectIdentification: const [
        'Out-of-plumb walls',
        'Hollow plaster',
        'Shrinkage cracks',
      ],
      correctiveActions: const [
        'Rebuild / straighten masonry before plaster',
        'Hack and re-plaster hollow areas',
        'Correct openings before frame fixing',
      ],
      practicalExample:
          'During first-floor brickwork, the Site Engineer checks every door opening width against the schedule, verifies lintel bearing, and rejects a wall panel that is out of plumb before plaster starts.',
      calculationExample:
          'Opening width check is a direct comparison to the door schedule. Do not assume “standard” door sizes.',
      finalApproval:
          'Educational only. Site acceptance of masonry/plaster follows project QA procedures.',
      quiz: const [
        QuizQuestion(
          question: 'Before plastering, masonry surfaces should be:',
          options: [
            'Painted first',
            'Prepared as specified (clean / hacked / wetted as required)',
            'Left dusty to improve bond',
            'Covered with plastic permanently',
          ],
          correctIndex: 1,
          explanation:
              'Surface preparation is essential for plaster bond and finish quality.',
        ),
        QuizQuestion(
          question: 'Door and window openings should be verified against:',
          options: [
            'Nearby buildings',
            'Approved door/window schedules and drawings',
            'Scaffold bay sizes',
            'Painter preference',
          ],
          correctIndex: 1,
          explanation:
              'Opening sizes must match the approved architectural schedules.',
        ),
        QuizQuestion(
          question: 'Hollow-sounding plaster usually indicates:',
          options: [
            'Extra strength',
            'Poor bond / defect needing investigation',
            'Correct curing only',
            'Correct thickness always',
          ],
          correctIndex: 1,
          explanation:
              'Hollow plaster often means debonding and should be marked for rectification.',
        ),
      ],
    ),
  );
}

CivilSiteCheckContent _content05() {
  return CivilSiteCheckContent(
    number: 5,
    durationMinutes: 40,
    difficulty: 'Intermediate',
    icon: Icons.verified_outlined,
    shortDescription:
        'Inspect waterproofing, finishes, MEP visible works, snags, and final quality before handover.',
    learningOutcome:
        'The learner should understand how to conduct final quality checks and prepare a professional snag list.',
    topics: const [
      'Waterproofing surface preparation',
      'Waterproofing application',
      'Waterproofing protection',
      'Ponding test, where specified',
      'Flooring level and slope',
      'Tile alignment and joint spacing',
      'Door and window installation',
      'Plumbing fixture inspection',
      'Electrical installation inspection',
      'Painting surface preparation',
      'Paint finishing',
      'Crack and leakage inspection',
      'Snag list preparation',
      'Final quality inspection',
      'Handover documentation',
    ],
    procedureSteps: const [
      'Verify waterproofing system against approved specifications and method statement.',
      'Inspect surface preparation, application coats, and protection layers.',
      'Record ponding test results where the specification requires them.',
      'Check flooring levels/slopes and tile quality (alignment, hollows).',
      'Inspect doors, windows, visible plumbing, and electrical fittings.',
      'Inspect paint preparation and finish; look for cracks and leaks.',
      'Prepare a photographic snag list and verify rectification before acceptance.',
    ],
    commonMistakesExtra: const [
      'Skipping ponding test where specified for wet areas.',
      'Protecting waterproofing too late, causing punctures.',
      'Closing snags without photographic evidence of rectification.',
      'Ignoring reverse slopes that cause water ponding on floors.',
    ],
    safetyNotes: const [
      'Use caution on wet ponding-test areas — slip hazard.',
      'Isolate electrical circuits before inspecting live boards if required.',
      'Ventilate painted areas; follow material SDS guidance.',
      'Secure unfinished balustrades and openings during snag walks.',
    ],
    lesson: ConstructionLesson(
      id: 'csc_05_finishing_handover',
      categoryId: CivilSiteChecksCatalog.categoryId,
      title: 'Waterproofing, Finishing & Final Site Quality Checks',
      targetRoles: const [
        'Site Engineer',
        'QA/QC',
        'Architect / Design',
        'Organization Admin',
      ],
      objectives: const [
        'Inspect waterproofing and finishing works against specifications.',
        'Identify defects across flooring, joinery, MEP, and paint.',
        'Prepare and close a professional snag list before handover.',
      ],
      introduction:
          'Final quality checks protect the client from defects at handover. Waterproofing failures and unfinished snags are among the costliest post-handover issues.',
      importance:
          'A structured snagging process with photos and re-inspection ensures defects are corrected before acceptance — educational completion does not itself mean the site is approved.',
      requiredMaterials: const [
        'Approved waterproofing materials / system',
        'Flooring / paint materials as specified',
        'Snag register / camera for records',
      ],
      toolsEquipment: const [
        'Spirit level / slope check tools',
        'Tape, torch for visual MEP checks',
        'Camera / mobile for snag photos',
      ],
      references: const [
        LearningReference(
          code: 'Approved waterproofing specification',
          title: 'System, coats, protection, testing requirements',
          requirementType: 'Project Spec',
          verifiedDate: '2026-05-04',
        ),
        LearningReference(
          code: 'Finish schedules & handover checklist',
          title: 'Flooring, paint, joinery, MEP visible works',
          requirementType: 'Project Spec',
          verifiedDate: '2026-05-04',
        ),
      ],
      measurementTables: const [
        MeasurementTable(
          title: 'Final quality check references',
          headers: ['Area', 'What to verify', 'Evidence'],
          rows: [
            [
              'Waterproofing',
              'Prep, coats, protection, ponding if specified',
              'Photos + test record',
            ],
            [
              'Flooring',
              'Level, slope to drain, tile alignment',
              'Photos + markups',
            ],
            [
              'Snags',
              'Defect description, location, recheck',
              'Snag list with closure notes',
            ],
          ],
          note:
              'Ponding duration and acceptance criteria must follow the project waterproofing specification.',
        ),
      ],
      preparationMethod: const [
        'Collect finish schedules and previous inspection records.',
        'Plan room-by-room snag walk with consistent numbering.',
        'Ensure wet areas are ready for specified waterproofing tests.',
      ],
      executionSteps: const [
        ExecutionStep(
          stepNumber: 1,
          activity: 'Waterproofing inspection',
          description:
              'Check preparation, application, protection, and tests if specified.',
          materials: 'Approved WP system',
          tools: 'Visual + ponding setup if required',
          measurement: 'As per WP specification',
          qualityCheck: 'No punctures; test passed if required',
          safety: 'Slippery wet surfaces',
          expectedResult: 'WP accepted or defects listed',
        ),
        ExecutionStep(
          stepNumber: 2,
          activity: 'Finishes & MEP visual checks',
          description:
              'Inspect floors, tiles, doors/windows, plumbing, electrical, paint.',
          materials: 'N/A',
          tools: 'Level, torch, tape',
          measurement: 'Against finish schedules',
          qualityCheck: 'Defects photographed',
          safety: 'Live electrical caution',
          expectedResult: 'Room-wise snag observations',
        ),
        ExecutionStep(
          stepNumber: 3,
          activity: 'Snag list & handover docs',
          description:
              'Compile snags, verify rectification, assemble handover documents.',
          materials: 'Snag register',
          tools: 'Camera / checklist',
          measurement: 'Closure of each snag item',
          qualityCheck: 'Open critical snags remain open',
          safety: 'Safe access during re-inspection',
          expectedResult: 'Educational snag exercise completed',
        ),
      ],
      qualityInspection:
          'Final acceptance is based on closed snags and required tests. This learning module trains the method; it does not approve real handover.',
      inspectionChecklist: const [
        LessonChecklistItem(
          id: 'csc05_c1',
          phase: 'Before Work',
          item: 'Verify waterproofing system against approved specifications',
          whatToInspect: 'Product system and method statement',
          howToInspect: 'Compare site materials to approved submittal',
          standardRef: 'WP specification',
          acceptanceCriteria: 'Correct approved system in use',
        ),
        LessonChecklistItem(
          id: 'csc05_c2',
          phase: 'Before Work',
          item: 'Check surface preparation',
          whatToInspect: 'Clean, dry, primed substrate as specified',
          howToInspect: 'Visual inspection before coats',
          standardRef: 'WP method statement',
          acceptanceCriteria: 'Surface prepared as specified',
        ),
        LessonChecklistItem(
          id: 'csc05_c3',
          phase: 'During Work',
          item: 'Inspect application and protection',
          whatToInspect: 'Coats, overlaps, protection screed/board',
          howToInspect: 'Visual check during/after application',
          standardRef: 'WP specification',
          acceptanceCriteria: 'Application and protection complete',
        ),
        LessonChecklistItem(
          id: 'csc05_c4',
          phase: 'After Work',
          item: 'Record ponding test results where required',
          whatToInspect: 'Ponding test setup and outcome',
          howToInspect: 'Follow specified duration and acceptance',
          standardRef: 'Project WP testing clause',
          acceptanceCriteria: 'Pass recorded or leaks marked for repair',
        ),
        LessonChecklistItem(
          id: 'csc05_c5',
          phase: 'After Work',
          item: 'Verify flooring levels and slopes',
          whatToInspect: 'Level and fall to drains',
          howToInspect: 'Level / water test observation',
          standardRef: 'Flooring drawings / wet area details',
          acceptanceCriteria: 'Falls toward drains as designed',
        ),
        LessonChecklistItem(
          id: 'csc05_c6',
          phase: 'After Work',
          item: 'Check tile alignment and hollow-sounding areas',
          whatToInspect: 'Joint alignment and bond',
          howToInspect: 'Visual + tap test',
          standardRef: 'Flooring specification',
          acceptanceCriteria: 'Hollow / misaligned tiles listed',
        ),
        LessonChecklistItem(
          id: 'csc05_c7',
          phase: 'After Work',
          item: 'Inspect doors and windows',
          whatToInspect: 'Fit, operation, seals, hardware',
          howToInspect: 'Operate each leaf; check gaps',
          standardRef: 'Joinery schedule',
          acceptanceCriteria: 'Defects listed for correction',
        ),
        LessonChecklistItem(
          id: 'csc05_c8',
          phase: 'After Work',
          item: 'Check visible plumbing and electrical installations',
          whatToInspect: 'Fixtures, covers, labeling, leaks',
          howToInspect: 'Visual inspection; note incomplete works',
          standardRef: 'MEP drawings / finish checklist',
          acceptanceCriteria: 'Visible defects recorded',
        ),
        LessonChecklistItem(
          id: 'csc05_c9',
          phase: 'After Work',
          item: 'Inspect painting and finishing',
          whatToInspect: 'Surface prep marks, coat uniformity',
          howToInspect: 'Visual under good light',
          standardRef: 'Paint specification',
          acceptanceCriteria: 'Touch-ups listed where needed',
        ),
        LessonChecklistItem(
          id: 'csc05_c10',
          phase: 'After Work',
          item: 'Record defects with photographs',
          whatToInspect: 'Each snag location',
          howToInspect: 'Photo + description + room reference',
          standardRef: 'QA snag procedure',
          acceptanceCriteria: 'Traceable snag evidence created',
        ),
        LessonChecklistItem(
          id: 'csc05_c11',
          phase: 'After Work',
          item: 'Create a snag list',
          whatToInspect: 'Consolidated defect register',
          howToInspect: 'Numbered list with priority',
          standardRef: 'Handover process',
          acceptanceCriteria: 'Complete snag list prepared',
        ),
        LessonChecklistItem(
          id: 'csc05_c12',
          phase: 'After Work',
          item: 'Verify rectification before final acceptance',
          whatToInspect: 'Closed snag items',
          howToInspect: 'Re-inspect and attach closure evidence',
          standardRef: 'Handover checklist',
          acceptanceCriteria:
              'Critical snags closed (educational exercise here)',
        ),
      ],
      safetyChecklist: const [
        'Slip caution on ponding areas',
        'Electrical isolation awareness',
        'Ventilation during painting inspection',
        'Unfinished openings secured',
      ],
      testingMethods: const [
        'Ponding test where specified',
        'Tile hollow tap test',
        'Visual MEP and finish walkthrough',
      ],
      commonMistakes: const [
        'Skipping specified waterproofing tests',
        'Closing snags without re-inspection',
        'Ignoring reverse floor slopes',
      ],
      defectIdentification: const [
        'Leakage / damp patches',
        'Hollow tiles',
        'Incomplete fixtures / paint defects',
      ],
      correctiveActions: const [
        'Repair WP and re-test as specified',
        'Replace hollow tiles',
        'Re-open snag until evidence of closure',
      ],
      practicalExample:
          'During a pre-handover walk, the Site Engineer ponds a toilet for the specified period, photographs two hollow floor tiles, lists a sticking door, and refuses closure until re-inspection photos are attached.',
      calculationExample:
          'Snag closure rate = closed items / total items. Educational tracking only — real handover uses the project QA register.',
      finalApproval:
          'Marking this lesson complete does not approve handover. Actual acceptance follows authorized project procedures.',
      quiz: const [
        QuizQuestion(
          question:
              'A ponding test for waterproofing should be performed:',
          options: [
            'Only if the client asks casually',
            'When required by the approved waterproofing specification',
            'After painting is fully complete always',
            'Instead of surface preparation',
          ],
          correctIndex: 1,
          explanation:
              'Ponding is a specified test where the project WP specification requires it.',
        ),
        QuizQuestion(
          question: 'A professional snag list should include:',
          options: [
            'Only verbal comments',
            'Location, description, evidence, and recheck status',
            'Only paint colour opinions',
            'Labour attendance only',
          ],
          correctIndex: 1,
          explanation:
              'Traceable snags need location, description, evidence, and closure verification.',
        ),
        QuizQuestion(
          question:
              'Completing this learning checklist means:',
          options: [
            'The building is officially handed over',
            'The learner practiced inspection method — not site approval',
            'Waterproofing is automatically certified',
            'No further site inspections are needed',
          ],
          correctIndex: 1,
          explanation:
              'This is an educational checklist. Real site approval requires authorized project inspections.',
        ),
      ],
    ),
  );
}

