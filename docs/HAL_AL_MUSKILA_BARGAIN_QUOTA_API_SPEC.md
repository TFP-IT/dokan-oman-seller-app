# Hal Al Mushkila — Bargain Tiers & Quota Backend API Specification

> **Purpose:** Complete backend API contract for Seller-configured Bargain Tiers (`highest` / `mid` / `lowest`) with booking quotas and User App bargain option selection & checkout enforcement.

---

## 1. Seller App Endpoints

### 1.1 Save Bargain Tiers & Quotas
* **Endpoint:** `PUT /api/v2/seller/muskila/profile`
* **Auth:** Seller Bearer Token + `System-Key`
* **Request Body:**
  ```json
  {
    "visit_price": 30.0,
    "allow_custom_bargain": true,
    "min_custom_price": 15.0,
    "bargain_tiers": [
      { "key": "highest", "label": "Highest", "price": 25.0, "quota": 5 },
      { "key": "mid",     "label": "Mid",     "price": 20.0, "quota": 3 },
      { "key": "lowest",  "label": "Lowest",  "price": 15.0, "quota": 2 }
    ]
  }
  ```

#### Backend Validation Rules (`422 Unprocessable Entity`)
When `allow_custom_bargain` is `true` and `bargain_tiers` is provided:
1. `highest.price < visit_price`
2. `highest.price > mid.price > lowest.price`
3. Every tier `quota` must be an integer `>= 0`
4. At least one tier must have `quota > 0`

* **Validation Error Example (`422`):**
  ```json
  {
    "result": false,
    "success": false,
    "status": 422,
    "message": "Top price must be less than Visit Fee.",
    "errors": {
      "bargain_tiers": ["Top price must be less than Visit Fee."]
    }
  }
  ```

---

### 1.2 Get Seller Profile (with Quotas)
* **Endpoint:** `GET /api/v2/seller/muskila/profile`
* **Response (`200`):** Include `bargain_tiers` inside `data`:
  ```json
  {
    "result": true,
    "success": true,
    "status": 200,
    "data": {
      "id": "11",
      "name": "Mohammad Sazzad",
      "visit_price": 10.0,
      "allow_custom_bargain": true,
      "min_custom_price": 15.0,
      "bargain_tiers": [
        { "key": "highest", "label": "Highest", "price": 25.0, "quota": 5, "remaining_quota": 4 },
        { "key": "mid",     "label": "Mid",     "price": 20.0, "quota": 3, "remaining_quota": 2 },
        { "key": "lowest",  "label": "Lowest",  "price": 15.0, "quota": 2, "remaining_quota": 0 }
      ]
    }
  }
  ```

---

## 2. User App Endpoints

### 2.1 Get Bargain Options for a Pro
* **Endpoint:** `GET /api/v2/muskila/pros/{proId}/bargain-options`
* **Auth:** Customer Bearer Token + `System-Key`
* **Query Parameters (optional):**
  * `base_price` (double)
  * `quote_id` (string)
* **Response (`200`):**
  ```json
  {
    "result": true,
    "success": true,
    "status": 200,
    "data": {
      "base_price": 10.0,
      "allow_custom": true,
      "min_custom_price": 15.0,
      "tiers": [
        {
          "key": "highest",
          "label": "Highest",
          "badge": "TOP",
          "discount_text": "Priority",
          "discount_percent": 0,
          "price": 25.0,
          "quota": 5,
          "remaining_quota": 4,
          "is_default": false
        },
        {
          "key": "mid",
          "label": "Mid",
          "badge": "POPULAR",
          "discount_text": "Balanced",
          "discount_percent": 10,
          "price": 20.0,
          "quota": 3,
          "remaining_quota": 2,
          "is_default": true
        },
        {
          "key": "lowest",
          "label": "Lowest",
          "badge": "MIN",
          "discount_text": "Best deal",
          "discount_percent": 20,
          "price": 15.0,
          "quota": 2,
          "remaining_quota": 0,
          "is_default": false
        }
      ]
    }
  }
  ```

---

### 2.2 Booking Preview & Create with Bargain Tier Quota Check
* **Endpoints:**
  * `POST /api/v2/muskila/bookings/preview`
  * `POST /api/v2/muskila/bookings`
* **Request Fields (when user applies a tier):**
  * `pro_id`: string
  * `source`: `"bargain"`
  * `bargain_tier_key`: `"highest"` | `"mid"` | `"lowest"` (or `custom_price` if custom offer)
* **Business Rules:**
  1. Check that the selected tier on the Pro has `remaining_quota > 0`.
  2. If `remaining_quota <= 0`, return **`422`**:
     ```json
     {
       "result": false,
       "success": false,
       "status": 422,
       "message": "No quota left for this bargain price."
     }
     ```
  3. On `POST /api/v2/muskila/bookings` success, **atomically decrement** `remaining_quota` by `1` for that Pro's selected tier (`DB::transaction` / row lock `lockForUpdate()`).
  4. *(Optional)* If a booking is cancelled or rejected before work starts, restore `remaining_quota` by `1` (capped at `quota`).

