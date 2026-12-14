# 06 — Document Upload & AI Verification Flow

## Implementation Observed
- **Upload Method:** `ApiService.uploadZoneDocument` (`lib/core/services/api_service.dart`)
- **UI Caller:** `ZoneDetailsScreen` (`lib/features/Zones/Zone_details_screen.dart`)

```mermaid
flowchart TD
    Pick["1. Select Drawing File (FilePicker)"] --> Validate["2. Validate Extension & File Size"]
    Validate --> Hash["3. Compute Real SHA-256 Digest (crypto sha256.convert)"]
    Hash --> Upload["4. Multipart POST /api/v1/Zones/{id}/documents"]
    Upload --> Saved{"Upload Saved?"}
    Saved -- "No" --> ShowErr["Show Backend Error & Abort"]
    Saved -- "Yes" --> AI["5. POST /api/v1/ai/query (verifyDrawingDocumentWithAi, module: documents)"]
    AI --> Refresh["6. AppState.fetchLiveData(force: true)"]
    Refresh --> Review["7. Show Drawing upload result Dialog (AI output or Manual Review)"]
```

## Key Verified Behaviors
- **Real Checksum:** Uses `sha256.convert(bytes).toString()` and explicitly rejects `sha256-mock-hash`.
- **Upload Persisted Independently of AI:** Even when `POST /api/v1/ai/query` fails (e.g., upstream `OPENAI_API_KEY` `401`), the drawing upload itself succeeds, refreshes via `fetchLiveData(force: true)`, and prompts the user for manual review without auto-approving the drawing.
