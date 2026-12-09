# Hal-Al Mushkila — Mobile App Category & Subcategory Integration Guide

**Applies to:** `dokan-app` (Customer) & `dokan-seller-app` (Provider / Specialist)  
**Backend:** `dokan-oman-web` (`/api/v2/muskila/*` & `/api/v2/seller/muskila/*`)

---

## 1. Do You Need to Change the Mobile App?

- **Backward Compatibility:** **No breaking changes.** All existing fields (`category_id`, `category_name`, `data.main_categories`, `data.categories[].sub_categories`) are preserved.
- **Recommended Updates (Yes, if you want full category + subcategory support):**
  1. Fetch categories & subcategories directly from `/api/v2/muskila/categories` (Customer) or `/api/v2/seller/muskila/categories` (Seller) — or `/categories/{id_or_slug}/subcategories`.
  2. Read the new `category` and `sub_category` objects (and `sub_category_id` / `sub_category_name`) on services, posts, and bookings so the UI can show **Parent Category → Subcategory** instead of a single flat label.

---

## 2. Endpoints Available

| App | Method | Endpoint | Auth | Purpose |
|---|---|---|---|---|
| Customer | `GET` | `/api/v2/muskila/categories` | Public | All top-level categories with nested `subcategories` / `sub_categories` |
| Customer | `GET` | `/api/v2/muskila/categories?flat=1` | Public | Flat list of all service categories & subcategories (`parent_id`, `level`) |
| Customer | `GET` | `/api/v2/muskila/categories/{id_or_slug}/subcategories` | Public | Subcategories for a parent category (accepts numeric `83` or slug `ac-cooling`) |
| Customer | `GET` | `/api/v2/muskila/meta` | Public | `main_categories` + `categories[].sub_categories` (uses `slug` as `id`, `numeric_id` on sub_categories) |
| Seller | `GET` | `/api/v2/seller/muskila/categories` | Bearer (`muskila_pro_account`) | Categories + subcategories for service creation / profile skills |
| Seller | `GET` | `/api/v2/seller/muskila/categories/{id_or_slug}/subcategories` | Bearer (`muskila_pro_account`) | Subcategories for a parent category |

> Note: `/api/v2/service/categories` and `/api/v2/service/categories/{id}/subcategories` also remain active and return the same payload.

---

## 3. Response Payloads

### 3.1 `GET /categories`
```json
{
  "result": true,
  "data": [
    {
      "id": 83,
      "parent_id": 0,
      "name": "AC & Cooling",
      "slug": "ac-cooling",
      "level": 0,
      "order_level": 1,
      "icon": "226",
      "banner": "226",
      "subcategories": [
        {
          "id": 89,
          "parent_id": 83,
          "parent_name": "AC & Cooling",
          "name": "Split AC Maintenance & Gas Refill",
          "slug": "split-ac-gas-refill",
          "level": 1,
          "order_level": 1,
          "icon": null,
          "banner": null
        }
      ],
      "sub_categories": [ "..." ]
    }
  ]
}
```

### 3.2 `GET /categories/{id_or_slug}/subcategories`
Accepts either `/categories/83/subcategories` or `/categories/ac-cooling/subcategories`:
```json
{
  "result": true,
  "category": {
    "id": 83,
    "name": "AC & Cooling",
    "slug": "ac-cooling"
  },
  "data": [
    {
      "id": 89,
      "parent_id": 83,
      "parent_name": "AC & Cooling",
      "name": "Split AC Maintenance & Gas Refill",
      "slug": "split-ac-gas-refill",
      "level": 1,
      "order_level": 1,
      "icon": null,
      "banner": null
    }
  ]
}
```

### 3.3 Services, Posts & Bookings (`category` + `sub_category`)
Returned by `GET /muskila/posts`, `GET /muskila/services`, `GET /muskila/bookings`, `GET /seller/muskila/services`, and `GET /seller/muskila/bookings`:
```json
{
  "category_id": "split-ac-gas-refill",
  "category_name": "Split AC Maintenance & Gas Refill",
  "sub_category_id": "split-ac-gas-refill",
  "sub_category_name": "Split AC Maintenance & Gas Refill",
  "category": {
    "id": 83,
    "name": "AC & Cooling",
    "slug": "ac-cooling"
  },
  "sub_category": {
    "id": 89,
    "name": "Split AC Maintenance & Gas Refill",
    "slug": "split-ac-gas-refill"
  }
}
```
- When an item is assigned directly to a top-level category, `sub_category` and `sub_category_id` / `sub_category_name` are `null`.

---

## 4. Flutter / Dart Changes Needed

### 4.1 Model Parsing (`ServiceCategory`, `ServicePost`, `Booking`)
1. **Parse nested subcategories** safely using either key:
   ```dart
   final rawSubs = json['sub_categories'] ?? json['subcategories'] ?? [];
   ```
2. **Parse `category` and `sub_category` on Services / Posts / Bookings:**
   ```dart
   class CategoryRef {
     final int id;
     final String name;
     final String slug;
     CategoryRef({required this.id, required this.name, required this.slug});

     factory CategoryRef.fromJson(Map<String, dynamic> json) => CategoryRef(
       id: (json['id'] as num).toInt(),
       name: json['name']?.toString() ?? '',
       slug: json['slug']?.toString() ?? '',
     );
   }
   ```
   In your service/post/booking `fromJson`:
   ```dart
   final categoryObj = json['category'] is Map<String, dynamic>
       ? CategoryRef.fromJson(json['category'])
       : null;
   final subCategoryObj = json['sub_category'] is Map<String, dynamic>
       ? CategoryRef.fromJson(json['sub_category'])
       : null;
   ```
   Display helper:
   ```dart
   String get categoryBreadcrumb => subCategoryObj != null && categoryObj != null
       ? '${categoryObj.name} · ${subCategoryObj.name}'
       : (categoryObj?.name ?? categoryName);
   ```

### 4.2 Seller App (`dokan-seller-app`) — Service Creation / Editing
- Load categories from `GET /api/v2/seller/muskila/categories` (or `/categories/{parentId}/subcategories` when a parent category is picked).
- When creating/updating a service (`POST /api/v2/seller/muskila/services`), send the selected subcategory's numeric `id` (e.g. `89`) as `category_id` if a subcategory is chosen, otherwise the parent category's numeric `id` (e.g. `83`).

### 4.3 Customer App (`dokan-app`) — Filtering Posts & Pros
- **Parent Category filter:** `GET /api/v2/muskila/posts?author_type=expert&main_category_id=83` (or `ac-cooling`) returns services in `83` **and** all its subcategories (`89`, `90`, ...).
- **Subcategory filter:** `GET /api/v2/muskila/posts?author_type=expert&category_id=89` (or `split-ac-gas-refill`).
- **Providers filter:** `GET /api/v2/muskila/pros?category_id=83` (or `ac-cooling` / `89`).
