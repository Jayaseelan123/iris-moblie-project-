import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/api/iris_api.dart';
import 'package:fudho_app/core/errors/app_failure.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/models/overview_records.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/core/services/api_service.dart';
import 'package:fudho_app/features/materials/materials_screen.dart';
import 'package:fudho_app/features/Zones/Zone_details_screen.dart';
import 'package:fudho_app/shared/components/drawing_viewer_sheet.dart';
import 'package:provider/provider.dart';

class _CapturingIrisApi extends IrisApi {
  String? lastPath;
  String? lastMethod;
  FormData? lastFormData;
  Object? nextResult;
  AppFailure? nextFailure;

  @override
  Future<Object?> send(String method, String path, [Json? body]) async {
    lastMethod = method;
    lastPath = path;
    if (nextFailure != null) throw nextFailure!;
    return nextResult;
  }

  Map<String, String>? lastExtraHeaders;
  Map<String, dynamic>? lastQueryParameters;

  @override
  Future<Object?> uploadMultipart(
    String path,
    FormData formData, {
    Map<String, String> extraHeaders = const {},
    Map<String, dynamic>? queryParameters,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    lastPath = path;
    lastFormData = formData;
    lastExtraHeaders = Map<String, String>.from(extraHeaders);
    lastQueryParameters =
        queryParameters == null ? null : Map<String, dynamic>.from(queryParameters);
    if (nextFailure != null) throw nextFailure!;
    return nextResult;
  }
}

void main() {
  testWidgets('DrawingViewerSheet shows revision history, CAD/PDF notice, and download control',
      (tester) async {
    final state = AppState()..switchRole(UserRole.organizationAdmin);
    const doc1 = ZoneArtifact(
      id: 'doc-1',
      ZoneId: 'proj-1',
      title: 'Foundation Plan',
      documentNumber: 'DWG-STR-001',
      category: 'Structural',
      revision: 'Rev A',
      status: 'superseded',
      fileName: 'foundation_rev_a.dwg',
      fileType: 'DWG',
      fileUrl: 'https://example.com/foundation_rev_a.dwg',
    );
    const doc2 = ZoneArtifact(
      id: 'doc-2',
      ZoneId: 'proj-1',
      title: 'Foundation Plan',
      documentNumber: 'DWG-STR-001',
      category: 'Structural',
      revision: 'Rev B',
      status: 'approved',
      fileName: 'foundation_rev_b.dwg',
      fileType: 'DWG',
      fileUrl: 'https://example.com/foundation_rev_b.dwg',
    );
    state.seedForTest(documents: const [doc1, doc2]);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showDrawingViewerSheet(ctx, document: doc2),
                child: const Text('Open Drawing'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open Drawing'));
    await tester.pumpAndSettle();

    expect(find.text('Foundation Plan'), findsOneWidget);
    expect(find.text('Revision History (2)'), findsOneWidget);
    expect(find.textContaining('CAD files (DWG/DXF)'), findsOneWidget);
    expect(find.text('Download'), findsOneWidget);
  });

  testWidgets('MaterialsScreen (Catalogue) links to drawing documents', (tester) async {
    final state = AppState()..switchRole(UserRole.organizationAdmin);
    state.seedForTest(
      materials: [
        MaterialItem(
          id: 'mat-1',
          name: 'TMT Steel 16mm',
          quantity: '25',
          unit: 'tons',
          status: 'In Stock',
          category: 'Steel',
          lastUpdated: 'Today',
        ),
      ],
      documents: const [
        ZoneArtifact(
          id: 'doc-1',
          ZoneId: 'proj-1',
          title: 'Rebar Schedule',
          documentNumber: 'DWG-STR-009',
          revision: 'Rev B',
          status: 'approved',
          fileName: 'rebar.pdf',
          fileType: 'PDF',
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: MaterialsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('TMT Steel 16mm'), findsOneWidget);
    expect(find.text('View Drawing'), findsOneWidget);

    await tester.tap(find.text('View Drawing'));
    await tester.pumpAndSettle();
    expect(find.text('Rebar Schedule'), findsOneWidget);
  });

  testWidgets('ZoneDetailsScreen Upload Drawing Sheet modal renders cleanly on mobile and validates',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState()..switchRole(UserRole.organizationAdmin);
    final proj = Zone(
      id: 'proj-1',
      name: 'jayaseelan',
      location: 'Chennai',
      status: 'Active',
      progress: 0.25,
      startDate: 'Not set',
      endDate: 'Not set',
      value: 'Not recorded',
      manager: 'Admin',
      description: 'Structural plan Zone',
    );
    state.seedForTest(Zones: [proj]);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(home: ZoneDetailsScreen(Zone: proj)),
      ),
    );
    await tester.pumpAndSettle();

    final uploadBtn = find.widgetWithText(ElevatedButton, 'Upload Drawing Sheet');
    await tester.ensureVisible(uploadBtn);
    await tester.tap(uploadBtn);
    await tester.pumpAndSettle();

    expect(find.text('Upload Drawing Sheet'), findsWidgets);
    expect(find.text('Drawing Sheet Title *'), findsOneWidget);
    expect(find.text('Drawing Sheet Number *'), findsOneWidget);
    expect(find.text('Discipline'), findsOneWidget);
    expect(find.text('Drawing File (PDF or Image) *'), findsOneWidget);

    final submitBtn = find.widgetWithText(ElevatedButton, 'Upload Drawing Sheet').last;
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(find.text('Please select a drawing PDF or image file'), findsOneWidget);
  });

  test('buildDrawingMultipartBody embeds checksum field in wire bytes', () {
    const checksum =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    final body = ApiService.buildDrawingMultipartBody(
      boundary: 'iris-test-bound',
      fields: {
        'checksum': checksum,
        'title': 'Plan',
      },
      fileFieldName: 'file',
      fileName: 'drawing.jpg',
      mimeType: 'image/jpeg',
      fileBytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0x00]),
    );
    final text = utf8.decode(body, allowMalformed: true);
    expect(text.contains('name="checksum"'), isTrue);
    expect(text.contains(checksum), isTrue);
    expect(text.contains('sha256-mock-hash'), isFalse);
    expect(text.contains('filename="drawing.jpg"'), isTrue);
  });

  test('computeDrawingFileChecksum returns real hex and never mock placeholder', () {
    final bytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4]);
    final checksum = ApiService.computeDrawingFileChecksum(bytes);
    expect(checksum, sha256.convert(bytes).toString());
    expect(checksum, isNot('sha256-mock-hash'));
    expect(RegExp(r'^[0-9a-f]{64}$').hasMatch(checksum), isTrue);
    expect(
      () => ApiService.computeDrawingFileChecksum(const []),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('mapDocumentUploadError hides mock checksum internals', () {
    expect(
      ApiService.mapDocumentUploadError(
        'Mock checksum "sha256-mock-hash" is prohibited in production.',
      ),
      contains('checksum was missing or invalid'),
    );
    expect(
      ApiService.mapDocumentUploadError('Checksum mismatch between client and server'),
      contains('checksum mismatch'),
    );
    expect(
      ApiService.mapDocumentUploadError('duplicate drawing already exists'),
      'This drawing file was already uploaded. Choose a different file or revision.',
    );
    expect(
      ApiService.mapDocumentUploadError('Storage bucket write failed'),
      'Could not store the drawing file. Please try again in a moment.',
    );
    expect(
      ApiService.mapDocumentUploadError('denied', statusCode: 401),
      'Your session has expired. Please sign in again and retry the upload.',
    );
    expect(
      ApiService.mapDocumentUploadError('denied', statusCode: 403),
      'You do not have permission to upload drawings for this Zone.',
    );
  });

  test('uploadZoneDocument sends real SHA-256 checksum and parses response or error', () async {
    final api = ApiService();
    final originalIris = api.iris;
    final fakeIris = _CapturingIrisApi();
    api.iris = fakeIris;
    addTearDown(() => api.iris = originalIris);

    final bytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4]);
    final expectedChecksum = sha256.convert(bytes).toString();

    fakeIris.nextResult = {
      'document': {
        'id': 'doc-99',
        'ZoneId': 'proj-1',
        'title': 'jayaseelan Structural Plan',
        'documentNumber': 'DWG-STR-002',
        'category': 'Structural',
        'revision': 'Rev B',
        'status': 'submitted',
        'fileName': 'plan.jpeg',
      },
    };

    final doc = await api.uploadZoneDocument(
      'proj-1',
      title: 'jayaseelan Structural Plan',
      documentNumber: 'DWG-STR-002',
      category: 'Structural',
      revision: 'Rev B',
      fileName: 'plan.jpeg',
      bytes: bytes,
    );

    expect(doc, isNotNull);
    expect(doc!.id, 'doc-99');
    expect(fakeIris.lastPath, '/Zones/proj-1/documents');
    final fields = Map<String, String>.fromEntries(fakeIris.lastFormData!.fields);
    expect(fields['checksum'], expectedChecksum);
    expect(fields['checksum'], isNot('sha256-mock-hash'));
    expect(RegExp(r'^[0-9a-f]{64}$').hasMatch(fields['checksum']!), isTrue);
    expect(fields['fileSize'], '${bytes.length}');
    expect(fields['title'], 'jayaseelan Structural Plan');
    expect(fields['documentNumber'], 'DWG-STR-002');
    expect(fields['category'], 'Structural');
    expect(fakeIris.lastFormData!.files.single.key, 'file');
    expect(fakeIris.lastFormData!.files.single.value.contentType?.mimeType, 'image/jpeg');
    expect(fakeIris.lastQueryParameters?['checksum'], expectedChecksum);
    expect(fakeIris.lastExtraHeaders?['X-File-SHA256'], expectedChecksum);
    expect(fakeIris.lastExtraHeaders?['X-Checksum'], expectedChecksum);

    fakeIris.nextFailure = const UnknownFailure(
      'Mock checksum "sha256-mock-hash" is prohibited in production.',
    );
    final failed = await api.uploadZoneDocument(
      'proj-1',
      title: 'jayaseelan Structural Plan',
      documentNumber: 'DWG-STR-002',
      category: 'Structural',
      revision: 'Rev B',
      fileName: 'plan.jpeg',
      bytes: bytes,
    );
    expect(failed, isNull);
    expect(api.lastMutationError, contains('checksum was missing or invalid'));

    fakeIris.nextFailure = const ValidationFailure(
      'Checksum mismatch between client and server',
      statusCode: 422,
      code: 'CHECKSUM_MISMATCH',
    );
    final mismatch = await api.uploadZoneDocument(
      'proj-1',
      title: 'jayaseelan Structural Plan',
      documentNumber: 'DWG-STR-002',
      category: 'Structural',
      revision: 'Rev B',
      fileName: 'plan.jpeg',
      bytes: bytes,
    );
    expect(mismatch, isNull);
    expect(api.lastMutationError, contains('checksum mismatch'));

    fakeIris.nextFailure = const UnauthorizedFailure(
      'Unauthorized',
      statusCode: 401,
      code: 'UNAUTHORIZED',
    );
    final unauthorized = await api.uploadZoneDocument(
      'proj-1',
      title: 'jayaseelan Structural Plan',
      documentNumber: 'DWG-STR-002',
      category: 'Structural',
      revision: 'Rev B',
      fileName: 'plan.jpeg',
      bytes: bytes,
    );
    expect(unauthorized, isNull);
    expect(
      api.lastMutationError,
      'Your session has expired. Please sign in again and retry the upload.',
    );

    final emptyFailed = await api.uploadZoneDocument(
      'proj-1',
      title: 'jayaseelan Structural Plan',
      documentNumber: 'DWG-STR-002',
      category: 'Structural',
      revision: 'Rev B',
      fileName: 'plan.jpeg',
      bytes: const [],
    );
    expect(emptyFailed, isNull);
    expect(
      api.lastMutationError,
      'Selected file is empty. Please pick another file.',
    );

    // Valid PDF & PNG signatures succeed
    fakeIris.nextFailure = null;
    final pdfBytes = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x34]);
    final pdfDoc = await api.uploadZoneDocument(
      'proj-1',
      title: 'PDF Plan',
      documentNumber: 'DWG-PDF-001',
      category: 'Structural',
      revision: 'Rev A',
      fileName: 'plan.pdf',
      bytes: pdfBytes,
    );
    expect(pdfDoc, isNotNull);
    final pdfFields = Map<String, String>.fromEntries(fakeIris.lastFormData!.fields);
    expect(pdfFields['checksum'], sha256.convert(pdfBytes).toString());
    expect(pdfFields['checksum'], isNot('sha256-mock-hash'));
    expect(fakeIris.lastFormData!.files.single.value.contentType?.mimeType, 'application/pdf');

    final pngBytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
    final pngOk = ApiService.validateDrawingFileBytes('plan.png', pngBytes);
    expect(pngOk.valid, isTrue);
    expect(pngOk.detectedExt, 'png');
    expect(pngOk.mimeType, 'image/png');
    expect(
      ApiService.computeDrawingFileChecksum(pngBytes),
      sha256.convert(pngBytes).toString(),
    );

    // JPEG renamed as .pdf → detected as JPEG (correct MIME), not rejected.
    final jpegBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4]);
    final renamed = ApiService.validateDrawingFileBytes('photo.pdf', jpegBytes);
    expect(renamed.valid, isTrue);
    expect(renamed.formatLabel, 'JPEG');
    expect(renamed.detectedExt, 'jpeg');
    expect(renamed.mimeType, 'image/jpeg');

    // WEBP signature
    final webpBytes = Uint8List.fromList([
      0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x45, 0x42, 0x50,
    ]);
    final webpOk = ApiService.validateDrawingFileBytes('shot.webp', webpBytes);
    expect(webpOk.valid, isTrue);
    expect(webpOk.detectedExt, 'webp');
    expect(webpOk.mimeType, 'image/webp');

    // Empty / garbage / oversized rejected
    expect(ApiService.validateDrawingFileBytes('empty.pdf', const []).valid, isFalse);
    final fakePdf = Uint8List.fromList('not a real pdf'.codeUnits);
    expect(ApiService.validateDrawingFileBytes('fake.pdf', fakePdf).valid, isFalse);
    expect(ApiService.validateDrawingFileBytes('corrupt.jpg', [1, 2, 3]).valid, isFalse);
    expect(
      ApiService.validateDrawingFileBytes(
        'huge.pdf',
        Uint8List(ApiService.maxDrawingFileBytes + 1),
      ).valid,
      isFalse,
    );

    // Safe upload name uses detected ext
    expect(ApiService.safeMultipartFileName('jpeg'), contains('.jpeg'));
    expect(ApiService.safeMultipartFileName('pdf'), contains('.pdf'));
  });

  test('deleteZoneDocument and documentDownloadUrl fallback match backend routes', () async {
    final api = ApiService();
    final originalIris = api.iris;
    final fakeIris = _CapturingIrisApi()..nextResult = {'deleted': true};
    api.iris = fakeIris;
    addTearDown(() => api.iris = originalIris);

    final deleted = await api.deleteZoneDocument('proj-1', 'doc-99');
    expect(deleted, isTrue);
    expect(fakeIris.lastMethod, 'DELETE');
    expect(fakeIris.lastPath, '/Zones/proj-1/documents/doc-99');

    const docWithoutUrl = ZoneArtifact(
      id: 'doc-99',
      ZoneId: 'proj-1',
      title: 'Structural Plan',
      fileName: 'plan.pdf',
      fileType: 'PDF',
    );
    expect(
      api.documentDownloadUrl(docWithoutUrl),
      endsWith('/api/v1/Zones/proj-1/documents/doc-99/download'),
    );
  });
}
