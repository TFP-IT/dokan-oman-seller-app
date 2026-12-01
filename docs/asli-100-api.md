# Aasli 100% — Mobile App Implementation Guide (Buyer & Seller APIs)

This guide covers everything mobile developers (Flutter, Android, iOS) need to integrate **Aasli 100%** (Verified Omani Farm-to-Table Provenance, Manufacturing Video Evidence & Scannable QR Passports) on top of the Dokan v2 API — **100% synchronized with the Dokan Web storefront and Seller Panel**.

---

## 1. End-to-End Flow & Approval Gate

```
Producer / Seller App                         Super Admin (Web)                     Buyer / Consumer App
─────────────────────                         ─────────────────                     ────────────────────
1. Check/Submit Application ─────────────────▶ 2. Approve Producer
   POST /v2/seller/asli-100/application           (activates `asli_100` module)

3. Load Category Blueprints
   GET /v2/seller/asli-100/form-config
4. Chunk-Upload Videos & Cover Photo (768 KB)
   POST /v2/seller/asli-100/uploads/chunk
5. Submit Product Batch + Process Steps ─────▶ 6. Inspect Videos & Wash Steps
   POST /v2/seller/asli-100/products              Approve & Publish Live
6b. Preview Generated QR (Pending Status)
   GET /v2/seller/asli-100/products/{id}/qr.png
                                                                                    7. Browse Products + Details + QR
                                                                                       GET /v2/asli-100/products
                                                                                       GET /v2/asli-100/products/{id}
                                                                                       GET /v2/asli-100/products/{id}/qr.png
                                                                                    8. Scan QR / Watch Process Videos
                                                                                       POST /v2/asli-100/passport/verify
```

> **Important Security & Publishing Gate:**
> - Newly submitted or edited seller batches start as **`is_published: false`** (`status: "Pending Verification"`).
> - Public buyer endpoints (`/api/v2/asli-100/...` and web `/asli-100/...`) return **`404 Not Found`** for pending or rejected batches until Super Admin approves them.
> - Authenticated producers **can** view, list, and download/preview their own batch QR PNG/SVG immediately via `/api/v2/seller/asli-100/products/{id}/qr*`.

---

## 2. Base URLs & Required Headers

### Base URLs
- **Buyer / Public Base URL:** `https://YOUR-DOMAIN/api/v2/asli-100`
- **Seller / Producer Base URL:** `https://YOUR-DOMAIN/api/v2/seller/asli-100`
- *(Local development with `php artisan serve`: `http://127.0.0.1:8000/api/v2/...`)*

### Required Headers
All endpoints are mounted under the Laravel `api` middleware group (`EnsureSystemKey` + `AppLanguage`):

| Header | Value | Required | Notes |
|---|---|---|---|
| `System-Key` | `{{SYSTEM_KEY}}` | **Yes** | Matches `.env` `SYSTEM_KEY`. Missing/invalid returns `{"result": false, "message": "Request not found!"}`. |
| `Accept` | `application/json` | **Yes** | Required on JSON endpoints (omit or accept `image/*` on `.qr.png` / `.qr.svg` binary image endpoints). |
| `App-Language` | `en` or `ar` | Recommended | Sets server translation locale. |
| `Authorization` | `Bearer <sanctum_token>` | Auth routes | Token obtained from `POST /api/v2/auth/login`. |

### Detecting Seller Aasli 100% Access After Login
When a seller logs in via `POST /api/v2/auth/login`, check `user.modules.asli_100`:
- Missing / `null`: Seller has not applied yet -> show **Apply as Verified Producer** screen (`POST /application`).
- `"pending"`: Application submitted -> call `GET /application` and show Under Review screen.
- `"rejected"`: Rejected -> call `GET /application` to show `admin_notes` feedback and let seller re-apply.
- `"active"`: Approved -> unlock the full **Aasli 100% Producer Workspace** (`products`, `uploads/chunk`, `profile`, `qr`).

---

## 3. Consumer / Buyer Mobile API Reference (`/api/v2/asli-100/*`)

### 3.1 Home Feed
- **GET** `/api/v2/asli-100/home`
- Returns `banner`, `statistics`, `categories`, `featured_vendors`, and `featured_products` (each product card includes `qr_verification_url`, `qr_image_url`, `qr_svg_url`, `web_qr_png_url`, `web_qr_svg_url`).

### 3.2 Categories & Product Listing (Synced with Web Filters)
- **GET** `/api/v2/asli-100/categories`
- **GET** `/api/v2/asli-100/products`
- **GET** `/api/v2/asli-100/categories/{slug}/products`

**Query Parameters on `/products`:**
| Param | Description |
|---|---|
| `category` | Category slug (or `all`) |
| `search` (or `q`) | Keyword matching product name, `passport_id`, `farm_name`, or `location` |
| `vendor_id` | Filter batches belonging to producer ID |
| `wilayat` | Location substring filter |
| `filter_cut` | Cut/name substring filter |
| `per_page` | Items per page (`1`–`50`, default `20`) |

### 3.3 Product Details with QR & Provenance Dossier
- **GET** `/api/v2/asli-100/products/{id}`

**Response `data` Example (`200 OK`, approved/published batch only):**
```json
{
  "result": true,
  "status": 200,
  "message": "Product details",
  "data": {
    "id": 7,
    "title": "Deshi Fresh Beef",
    "passport_tag": "PP-OM-2026-553353",
    "passport_id": "PP-OM-2026-553353",
    "batch_id": "B-2026-1",
    "category_id": "meat",
    "category_name": "Meat",
    "origin": "Nizwa, Al Dakhiliyah",
    "price_omr": 6.5,
    "unit": "/kg",
    "image_url": "https://dokan.om/uploads/all/cover.jpg",
    "has_video": true,
    "events_count": 4,
    "temperature": "0°C - 4°C Chilled",
    "description": "Grass-fed cattle, triple potable washed.",
    "highlights": [
      "Origin Standard: Verified Omani Producer (Slaughter Shop)",
      "Process Steps Documented: 4 preparation stages documented"
    ],
    "specifications": [
      { "label": "Passport ID", "value": "PP-OM-2026-553353" },
      { "label": "Batch ID", "value": "B-2026-1" },
      { "label": "Origin", "value": "Nizwa, Al Dakhiliyah" }
    ],
    "qr_verification_url": "https://dokan.om/asli-100/passport/PP-OM-2026-553353?sig=c915e9ed306b",
    "qr_image_url": "https://dokan.om/api/v2/asli-100/passport/PP-OM-2026-553353/qr.png",
    "qr_svg_url": "https://dokan.om/api/v2/asli-100/passport/PP-OM-2026-553353/qr.svg",
    "web_qr_png_url": "https://dokan.om/asli-100/passport/PP-OM-2026-553353/qr.png",
    "web_qr_svg_url": "https://dokan.om/asli-100/passport/PP-OM-2026-553353/qr.svg",
    "qr_svg": "<svg xmlns=\"http://www.w3.org/2000/svg\" ...>...</svg>",
    "qr": {
      "passport_id": "PP-OM-2026-553353",
      "verification_url": "https://dokan.om/asli-100/passport/PP-OM-2026-553353?sig=c915e9ed306b",
      "png_url": "https://dokan.om/api/v2/asli-100/passport/PP-OM-2026-553353/qr.png",
      "svg_url": "https://dokan.om/api/v2/asli-100/passport/PP-OM-2026-553353/qr.svg",
      "svg": "<svg ...>...</svg>"
    },
    "passport": {
      "passport_id": "PP-OM-2026-553353",
      "status_code": "VERIFIED_GENUINE",
      "media_proofs": [
        {
          "type": "video",
          "title": "Halal Zabiha & Pre-Slaughter Vet Clearance",
          "media_url": "https://dokan.om/uploads/all/step1.mp4",
          "thumbnail": "https://dokan.om/uploads/all/cover.jpg"
        }
      ],
      "chain_events": [
        {
          "step_number": 1,
          "event_id": "EVT-553353-01",
          "title": "Halal Zabiha & Pre-Slaughter Vet Clearance",
          "stage": "HALAL_SLAUGHTER",
          "stage_label": "Halal Slaughter & Vet Check",
          "timestamp": "30 Nov 2026, 06:15 AM",
          "actor": "Certified Zabiha Master",
          "location": "Nizwa Abattoir",
          "description": "Animals inspected and slaughtered per Halal standards.",
          "evidence": {
            "upload_id": "245",
            "media_type": "video",
            "media_url": "https://dokan.om/uploads/all/step1.mp4",
            "wash_cycles": 3,
            "temperature": "6°C Rinse"
          },
          "hash": "..."
        }
      ]
    }
  }
}
```

### 3.4 Public Binary QR Image Endpoints (Cached PNG / SVG)
- **GET** `/api/v2/asli-100/products/{id}/qr.png?size=512` (`Content-Type: image/png`)
- **GET** `/api/v2/asli-100/products/{id}/qr.svg?size=220` (`Content-Type: image/svg+xml`)
- **GET** `/api/v2/asli-100/passport/{passport_tag}/qr.png?size=512`
- **GET** `/api/v2/asli-100/passport/{passport_tag}/qr.svg?size=220`
- *(Web mirrors also live at `/asli-100/passport/{id}/qr.png`, `/asli-100/passport/{id}/qr.svg`, and `/asli-100/products/{id}`)*

### 3.5 QR Scanner Verification Endpoint
- **POST** `/api/v2/asli-100/passport/verify`
- **Body:** `{ "tag": "<scanned_url_or_PP-OM-YYYY-XXXXXX>" }` *(also accepts `passport_id`)*
- Automatically extracts `PP-OM-YYYY-XXXXXX` from full scanned QR URLs (e.g. `https://dokan.om/asli-100/passport/PP-OM-2026-553353?sig=...`), logs an entry in `asli_scans`, and returns the full `passport` dossier (`media_proofs`, `chain_events` with playable `evidence.media_url` videos).

### 3.6 Verified Vendors
- **GET** `/api/v2/asli-100/vendors`
- **GET** `/api/v2/asli-100/vendors/{id}` (returns vendor card + all `active_products` matched by `producer_id`, `farmer_name`, or `farm_name`)

### 3.7 Customer Bookings, Live Tracker, Receipt & Dispute (`auth:sanctum`)

All customer order endpoints require `System-Key` + `Authorization: Bearer <customer_token>`.

1. **Create Escrow Booking (`POST /api/v2/asli-100/orders/checkout`)** *(throttle: 15/min)*
   ```json
   {
     "product_id": 12,
     "quantity": 2,
     "delivery_partner": "oman_post_cold_chain",
     "recipient_name": "Salim Al Harthy",
     "recipient_phone": "+96891234567",
     "shipping_address_id": 4,
     "shipping_address_text": "Villa 14, Al Mouj Street, Muscat",
     "special_delivery_notes": "Keep refrigerated at 2°C",
     "payment_method": "dokan_wallet"
   }
   ```
   - Deducts `(price_per_unit * quantity) + cold_chain_fee` from Dokan Wallet into `order_escrows` (`status: "held"`). Returns `201 Created` with full `order` + 6-stage `timeline`.

2. **List Customer Bookings (`GET /api/v2/asli-100/orders?status=all&per_page=20`)**
   - Supports `status`: `all` | `active` | `completed` | `disputed` | exact pipeline status.

3. **Live 6-Stage Delivery & Escrow Tracker (`GET /api/v2/asli-100/orders/{order_id}/tracker`)**
   ```json
   {
     "result": true,
     "status": 200,
     "message": "Order tracking details",
     "data": {
       "order_id": 108,
       "order_code": "ASLI-20261130180000-412",
       "passport_tag": "PP-OM-2026-553353",
       "product_title": "Deshi Fresh Beef",
       "quantity": 2,
       "unit": "/kg",
       "item_total_omr": 17.0,
       "delivery_fee_omr": 1.5,
       "total_escrow_omr": 18.5,
       "oman_post_tracking_id": "OM-COLD-108",
       "status": "delivered",
       "status_label": "Delivered to Recipient",
       "escrow_status": "held",
       "progress_percent": 83,
       "can_confirm_receipt": true,
       "can_dispute": true,
       "producer": {
         "id": 9,
         "farm_name": "Slaughter Shop",
         "farmer_name": "Ahmed",
         "governorate": "Muscat",
         "wilayat": "Nizwa"
       },
       "qr": {
         "passport_id": "PP-OM-2026-553353",
         "verification_url": "https://dokan.om/asli-100/passport/PP-OM-2026-553353",
         "png_url": "https://dokan.om/api/v2/asli-100/passport/PP-OM-2026-553353/qr.png",
         "svg_url": "https://dokan.om/api/v2/asli-100/passport/PP-OM-2026-553353/qr.svg"
       },
       "timeline": [
         {"step": 1, "status": "escrow_held", "title": "Escrow Held in Dokan Vault", "is_completed": true, "is_current": false},
         {"step": 2, "status": "producer_authenticated", "title": "Asli 100% Sealed & Verified", "is_completed": true, "is_current": false},
         {"step": 3, "status": "oman_post_pickedUp", "title": "Oman Post Cold-Chain Pickup", "is_completed": true, "is_current": false},
         {"step": 4, "status": "in_transit", "title": "In Transit to Destination", "is_completed": true, "is_current": false},
         {"step": 5, "status": "delivered", "title": "Delivered to Recipient", "is_completed": true, "is_current": true},
         {"step": 6, "status": "escrow_released", "title": "Receipt Confirmed & Escrow Released", "is_completed": false, "is_current": false}
       ],
       "branch_event": null
     }
   }
   ```

4. **Confirm Physical Delivery & Release Escrow (`POST /api/v2/asli-100/orders/{order_id}/confirm-receipt`)**
   - Allowed **only** when `status == "delivered"` (`can_confirm_receipt == true`).
   - Optional body: `{ "rating": 5, "feedback": "Arrived at 2°C with intact QR seal." }`
   - Releases escrow funds to the producer's wallet, marks step 6 `escrow_released` complete, and returns updated tracker payload.

5. **Freeze Escrow & Open Dispute (`POST /api/v2/asli-100/orders/{order_id}/dispute`)**
   - Allowed across active escrow statuses (`can_dispute == true`).
   - Body:
     ```json
     {
       "reason": "broken_seal",
       "description": "Tamper sticker on tray #2 appeared broken on arrival.",
       "photos": ["https://your-cdn/dispute-photo-1.jpg"]
     }
     ```
   - Valid `reason` keys: `broken_seal` | `temperature_breach` | `late_delivery` | `quality_issue` | `other`.
   - Sets order status to `dispute_opened` and populates `branch_event` & `latest_dispute` until Super Admin arbitrates (`refund` or `release`).

---

## 4. Seller / Producer Mobile API Reference (`/api/v2/seller/asli-100/*`)

All seller endpoints require `System-Key` + `Authorization: Bearer <seller_token>`.

### 4.1 Producer Application (Seller Account Required)
- **GET** `/api/v2/seller/asli-100/application`
  - Returns `has_applied`, `can_apply`, `status` (`not_applied` | `pending` | `approved` | `rejected`), `application` (including `admin_notes` if rejected), `defaults`, valid Oman `governorates`, and `categories`.
- **POST** `/api/v2/seller/asli-100/application` (`throttle: 10/min`)
  - **Content-Type:** `multipart/form-data`
  - **Fields:** `farmer_name`, `farm_name`, `phone`, `email`, `governorate` *(must match list from GET)*, `wilayat`, `category_ids[]` *(min 1)*, `product_tags` *(comma-separated)*, `license_number`, `license_document` *(JPG/PNG/WEBP/PDF <= 5 MB)*, `farm_photo` *(JPG/PNG/WEBP <= 5 MB)*, `since`, `notes`.
  - Sets `vendor_modules.status = 'pending'`.

### 4.2 Farm Profile (Requires Active `asli_100` Module)
- **GET** `/api/v2/seller/asli-100/profile`
- **PUT / POST** `/api/v2/seller/asli-100/profile` (`multipart/form-data` supported on `POST`, throttled `15/min`)
  - Fields: `name`, `farmer_name`, `governorate`, `wilayat`, `phone`, `tags` *(comma string or array)*, `since`, `avatar_file`.

### 4.3 Form Blueprints & Upload Rules
- **GET** `/api/v2/seller/asli-100/form-config`
  - Returns:
    - `categories[]` (each with category-specific `template_steps[]`, e.g., Meat loads *Halal Slaughter*, *Multi-Cycle Carcass Washing*, *Blast Chilling*, *Vacuum Sealing & QR Stamping*)
    - `process_stages[]` (`key` + localized `label`)
    - `upload_limits` (`chunk_bytes: 786432`, `video_max_mb: 50`, `image_max_mb: 5`)

### 4.4 Chunked Video & Image Upload (`768 KB` Chunks — Recommended for Mobile)
- **POST** `/api/v2/seller/asli-100/uploads/chunk` (`multipart/form-data`, throttle `600/min`)
- Avoids server `post_max_size` (`8M`) / slow cellular timeouts when uploading process videos (`up to 50 MB`) or cover images (`up to 5 MB`).
- **Fields per chunk request:**
  - `file_id`: client-generated alphanumeric ID for this file (`^[A-Za-z0-9_-]+$`)
  - `chunk_index`: zero-based index (`0`, `1`, ..., `total_chunks - 1`)
  - `total_chunks`: total chunk count (`>= 1`)
  - `original_name`: e.g. `slaughter_wash.mp4` or `cover.jpg`
  - `media_kind`: `video` or `image`
  - `chunk`: binary file slice (`<= 2 MB`, send `768 KB` per slice)
- **Intermediate Chunk Response (`200 OK`):** `{ "result": true, "ok": true, "complete": false, "chunk_index": 0 }`
- **Final Chunk Response (`200 OK`):**
  ```json
  {
    "result": true,
    "status": 200,
    "message": "Upload complete",
    "ok": true,
    "complete": true,
    "upload_id": "250",
    "media_type": "video",
    "url": "https://dokan.om/uploads/all/step1.mp4",
    "data": { "ok": true, "complete": true, "upload_id": "250", "media_type": "video", "url": "..." }
  }
  ```

### 4.5 Seller Batch / Product Listing
- **GET** `/api/v2/seller/asli-100/products?status=all&per_page=20`
  - Optional `status`: `all` | `pending` | `published` | `rejected` (`changes_requested`)
  - Returns `kpis` (`total`, `live`, `pending`, `changes_requested`), `products[]` (each containing `status`, `approval_state`, `is_published`, `admin_notes`, `qr.png_url`, `qr.svg_url`, `qr.verification_url`), and `pagination`.

### 4.6 Create / Show / Update Product Batch
- **POST** `/api/v2/seller/asli-100/products` (`201 Created`, throttle `20/min`)
- **GET** `/api/v2/seller/asli-100/products/{id}` (full batch details + saved `steps[]` + `qr.svg`)
- **PUT / POST** `/api/v2/seller/asli-100/products/{id}` (update draft/rejected batch; resets `status` to `Pending Verification`; returns `403` once published)

**JSON Request Body Using Pre-Uploaded Chunk `upload_id`s (Fastest & Most Reliable):**
```json
{
  "asli_category_id": 2,
  "name": "Fresh Omani Beef Tenderloin",
  "name_ar": "لحم بقري عماني طازج",
  "batch_id": "B-2026-105",
  "weight": "1 kg cut",
  "location": "Nizwa, Al Dakhiliyah",
  "harvest_date": "30 Nov 2026",
  "packed_date": "30 Nov 2026",
  "expiry_date": "05 Dec 2026",
  "price": "OMR 8.500",
  "unit": "/kg",
  "temperature": "0°C - 4°C Chilled",
  "purity_notes": "Grass-fed cattle, municipality vet certified & triple potable washed.",
  "existing_image_upload_id": "249",
  "steps": [
    {
      "stage": "HALAL_SLAUGHTER",
      "title": "Halal Zabiha & Vet Check",
      "occurred_at": "30 Nov 2026, 06:30 AM",
      "actor": "Certified Zabiha Master",
      "location": "Nizwa Abattoir",
      "step_temp": "Ambient Hygienic Hall",
      "duration": "0:35",
      "description": "Slaughtered manually per Halal requirements after vet clearance.",
      "existing_upload_id": "245"
    },
    {
      "stage": "WASHING_CYCLES",
      "title": "Triple Potable Carcass Washing",
      "occurred_at": "30 Nov 2026, 06:50 AM",
      "wash_cycles": 3,
      "step_temp": "6°C Filtered Water",
      "description": "Carcass rinsed thoroughly 3 times with chilled potable water.",
      "existing_upload_id": "246"
    }
  ]
}
```
*(You may also pass direct multipart `image_file` and `steps[i][media_file]` instead of `existing_image_upload_id` / `existing_upload_id` for small files.)*

### 4.7 Seller Generated QR Code Endpoints (Available Immediately After Submission)
- **GET** `/api/v2/seller/asli-100/products/{id}/qr` — JSON metadata (`approval_state`, `is_published`, `admin_notes`, `qr.png_url`, `qr.svg_url`, `qr.svg`, `qr.verification_url`)
- **GET** `/api/v2/seller/asli-100/products/{id}/qr.png?size=512` — Protected binary `image/png` (requires seller Bearer token + `System-Key`)
- **GET** `/api/v2/seller/asli-100/products/{id}/qr.svg?size=220` — Protected `image/svg+xml`

### 4.8 Seller Bookings, Cold-Chain Fulfillment & Pre-Dispatch Cancel
All endpoints require `System-Key` + `Authorization: Bearer <approved_seller_token>`.

1. **List Producer Bookings & KPIs (`GET /api/v2/seller/asli-100/orders?status=all&per_page=20`)**
   - Status filter options: `all` | `action_required` | `in_transit` | `delivered` | `escrow_released` | `disputed`.
   - Returns `kpis` (`total`, `action_required`, `in_transit`, `delivered`, `completed`, `disputed`, `refunded`, `earned_omr`), `orders[]`, and `pagination`.
   - Each order includes `next_action` (`null` or `{ "action": "...", "label": "...", "next_status": "...", "requires_tracking": bool }`) so the seller app can render a dynamic **1-Tap Next Fulfillment Button**.

2. **Get Single Producer Booking Detail (`GET /api/v2/seller/asli-100/orders/{order_id}`)**
   - Returns full recipient info, escrow status, 6-stage `timeline`, `next_action`, `can_seller_cancel`, and any `latest_dispute`.

3. **Advance Booking Along Cold-Chain Pipeline (`POST /api/v2/seller/asli-100/orders/{order_id}/advance`)** *(throttle: 30/min)*
   - Enforces the strict ordered progression:
     | Current Status | `action` | New Status | Notes |
     |---|---|---|---|
     | `escrow_held` | `"authenticate"` | `producer_authenticated` | Producer verifies & tamper-seals batch |
     | `producer_authenticated` | `"handover"` | `oman_post_pickedUp` | Handed to cold-chain driver (optional `tracking_id`) |
     | `oman_post_pickedUp` | `"in_transit"` | `in_transit` | Refrigerated shipment en route |
     | `in_transit` | `"deliver"` | `delivered` | Marks delivered so customer can confirm receipt |
   - Request payload:
     ```json
     {
       "action": "handover",
       "tracking_id": "OM-POST-998877",
       "note": "Chilled container sealed at 2.1°C and collected by cold-chain courier."
     }
     ```
   - Returns updated booking JSON + next `next_action`.

4. **Cancel Pre-Dispatch Booking & Refund Buyer (`POST /api/v2/seller/asli-100/orders/{order_id}/cancel`)** *(throttle: 20/min)*
   - Permitted **only** at `escrow_held` or `producer_authenticated` (`can_seller_cancel == true`).
   - Body: `{ "reason": "Cold room maintenance postponed batch dispatch." }`
   - Atomically refunds full OMR total back to buyer's Dokan Wallet, marks escrow `"refunded"`, and logs immutable refund event.

---

## 5. Flutter / Dart Mobile Implementation Examples

### 5.1 Shared Dio Client Configuration
```dart
final dio = Dio(BaseOptions(
  baseUrl: 'https://YOUR-DOMAIN/api/v2',
  headers: {
    'System-Key': const String.fromEnvironment('DOKAN_SYSTEM_KEY'),
    'Accept': 'application/json',
    'App-Language': currentLocale, // 'en' or 'ar'
  },
));
```

### 5.2 Rendering the QR Code on Buyer or Seller Screens
**Option A — PNG Image (`Image.network`):**
```dart
// For public/web <img> tags without custom headers, use `web_qr_png_url`
// (`/asli-100/passport/{id}/qr.png`). For `/api/v2/...` routes, include `System-Key`.
Image.network(
  qrPngUrl, // Buyer: product['qr']['png_url'] | Seller preview: sellerBatch['qr']['png_url']
  width: 220,
  height: 220,
  headers: {
    'System-Key': systemKey,
    if (isSellerPreview) 'Authorization': 'Bearer $sellerToken',
  },
)
```
**Option B — Instant Offline-Ready Vector SVG (`flutter_svg` using inline `qr_svg`):**
```dart
SvgPicture.string(
  productData['qr']['svg'] as String,
  width: 220,
  height: 220,
)
```
> Only show **"Verified & Live"** badge when `is_published == true` (`approval_state == 'approved'`). When `approval_state == 'pending'`, display a **"Waiting for Super Admin Approval"** banner alongside the QR preview.

### 5.3 Scanning a Buyer QR Code (`mobile_scanner`)
```dart
Future<void> onQrDetected(String rawBarcodeValue) async {
  // Works whether rawBarcodeValue is "PP-OM-2026-553353" or full URL
  final res = await dio.post('/asli-100/passport/verify', data: {
    'tag': rawBarcodeValue,
  });
  final passport = res.data['data']['passport'];
  // Render passport['chain_events'] timeline and play evidence['media_url'] videos
}
```

### 5.4 Seller Chunked Video Uploader (`768 KB` slices)
```dart
Future<String> uploadMediaInChunks({
  required Dio dio,
  required String sellerToken,
  required File file,
  required String mediaKind, // 'video' or 'image'
}) async {
  const int chunkBytes = 768 * 1024;
  final bytes = await file.readAsBytes();
  final int totalChunks = (bytes.length / chunkBytes).ceil().clamp(1, 500);
  final String fileId = 'mob_${DateTime.now().millisecondsSinceEpoch}';
  final String fileName = file.path.split('/').last;

  for (int i = 0; i < totalChunks; i++) {
    final start = i * chunkBytes;
    final end = (start + chunkBytes > bytes.length) ? bytes.length : start + chunkBytes;
    final slice = bytes.sublist(start, end);

    final formData = FormData.fromMap({
      'file_id': fileId,
      'chunk_index': i,
      'total_chunks': totalChunks,
      'original_name': fileName,
      'media_kind': mediaKind,
      'chunk': MultipartFile.fromBytes(slice, filename: fileName),
    });

    final resp = await dio.post(
      '/seller/asli-100/uploads/chunk',
      data: formData,
      options: Options(headers: {'Authorization': 'Bearer $sellerToken'}),
    );

    if (resp.data['complete'] == true) {
      return resp.data['upload_id'].toString();
    }
  }
  throw Exception('Chunk upload did not complete');
}
```

### 5.5 Customer App: Wallet Escrow Checkout, Live 6-Stage Tracker & Receipt Confirmation
```dart
class AsliCustomerOrderRepository {
  final Dio dio;
  final String customerToken;

  AsliCustomerOrderRepository(this.dio, this.customerToken);

  Options get _auth => Options(headers: {'Authorization': 'Bearer $customerToken'});

  Future<Map<String, dynamic>> bookBatch({
    required int productId,
    required double quantity,
    required String recipientName,
    required String recipientPhone,
    required String shippingAddress,
    String? notes,
  }) async {
    final res = await dio.post('/asli-100/orders/checkout', data: {
      'product_id': productId,
      'quantity': quantity,
      'delivery_partner': 'oman_post_cold_chain',
      'recipient_name': recipientName,
      'recipient_phone': recipientPhone,
      'shipping_address_text': shippingAddress,
      'special_delivery_notes': notes,
      'payment_method': 'dokan_wallet',
    }, options: _auth);
    return Map<String, dynamic>.from(res.data['data']);
  }

  Future<Map<String, dynamic>> fetchTracker(int orderId) async {
    final res = await dio.get('/asli-100/orders/$orderId/tracker', options: _auth);
    return Map<String, dynamic>.from(res.data['data']);
  }

  Future<Map<String, dynamic>> confirmReceipt(int orderId, {int rating = 5, String? feedback}) async {
    final res = await dio.post('/asli-100/orders/$orderId/confirm-receipt', data: {
      'rating': rating,
      if (feedback != null && feedback.isNotEmpty) 'feedback': feedback,
    }, options: _auth);
    return Map<String, dynamic>.from(res.data['data']);
  }

  Future<void> openDispute(int orderId, {required String reason, required String description, List<String>? photos}) async {
    await dio.post('/asli-100/orders/$orderId/dispute', data: {
      'reason': reason,
      'description': description,
      if (photos != null && photos.isNotEmpty) 'photos': photos,
    }, options: _auth);
  }
}

// Inside Customer Tracker Screen build():
// - Render 6 milestones from data['timeline'] checking step['is_completed'] & step['is_current']
// - If data['branch_event'] != null show disputed / refunded alert banner
// - Enable "Confirm Received & Release Payment" CTA strictly when data['can_confirm_receipt'] == true
// - Show "Open Escrow Dispute" CTA when data['can_dispute'] == true
```

### 5.6 Seller App: Bookings Queue & 1-Tap Cold-Chain Action Bar
```dart
class AsliSellerOrderRepository {
  final Dio dio;
  final String sellerToken;

  AsliSellerOrderRepository(this.dio, this.sellerToken);

  Options get _auth => Options(headers: {'Authorization': 'Bearer $sellerToken'});

  Future<Map<String, dynamic>> listBookings({String status = 'all', int page = 1}) async {
    final res = await dio.get('/seller/asli-100/orders', queryParameters: {
      'status': status,
      'page': page,
    }, options: _auth);
    return Map<String, dynamic>.from(res.data['data']);
  }

  Future<Map<String, dynamic>> advanceOrder(int orderId, {
    required String action, // 'authenticate' | 'handover' | 'in_transit' | 'deliver'
    String? trackingId,
    String? note,
  }) async {
    final res = await dio.post('/seller/asli-100/orders/$orderId/advance', data: {
      'action': action,
      if (trackingId != null && trackingId.isNotEmpty) 'tracking_id': trackingId,
      if (note != null && note.isNotEmpty) 'note': note,
    }, options: _auth);
    return Map<String, dynamic>.from(res.data['data']);
  }

  Future<Map<String, dynamic>> cancelOrder(int orderId, String reason) async {
    final res = await dio.post('/seller/asli-100/orders/$orderId/cancel', data: {
      'reason': reason,
    }, options: _auth);
    return Map<String, dynamic>.from(res.data['data']);
  }
}

// Inside Seller Booking Detail UI:
// final nextAction = booking['next_action'];
// if (nextAction != null) {
//   ElevatedButton(
//     onPressed: () => repo.advanceOrder(
//       booking['order_id'],
//       action: nextAction['action'],
//       trackingId: nextAction['requires_tracking'] ? trackingCtrl.text : null,
//     ),
//     child: Text(nextAction['label']),
//   );
// }
```

---

## 6. Error Handling Reference

| HTTP Status | Meaning | Mobile Action |
|---|---|---|
| `200` / `201` | Success | Parse `data` |
| `401` | Missing/expired Sanctum Bearer token | Prompt login |
| `403` | Not a seller, `asli_100` module pending/inactive, buyer/seller ownership violation, or editing a published/locked batch | Direct to `/application` status or show lock notice |
| `404` | Unknown product/passport/booking, unpublished batch accessed on buyer routes, or batch/booking owned by another seller | Show unavailable notice |
| `422` | Insufficient wallet balance, invalid fulfillment transition step, premature confirm-receipt before `delivered`, cancellation after courier pickup, or missing required proof/fields | Highlight validation errors from `errors` map |
| `429` | Rate limit reached (`600/min` chunks, `30/min` order advances, `20/min` batch/cancel actions, `15/min` bookings) | Exponential backoff & retry |
