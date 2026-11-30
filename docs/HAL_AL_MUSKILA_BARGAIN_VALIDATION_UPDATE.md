# Hal Al Mushkila — Bargain Price Validation Update (Backend Patch)

> **Context:** Update to [HAL_AL_MUSKILA_BARGAIN_QUOTA_API_SPEC.md](./HAL_AL_MUSKILA_BARGAIN_QUOTA_API_SPEC.md) for `PUT /api/v2/seller/muskila/profile` and `GET /api/v2/muskila/pros/{proId}/bargain-options`.

---

## What Changed

Bargain prices are discounted offers **below** the base `visit_price` (Visit Fee). Update the validation rule so `highest` (`Top`) is **less than** `visit_price`:

### Updated Rule (`Visit Fee > Top > Mid > Min`)
1. **`highest.price < visit_price`** *(previously `> visit_price`)*
2. **`highest.price > mid.price > lowest.price`**
3. **`quota >= 0`** (integer for each tier) and at least one tier has `quota > 0`

---

## Updated Request & Error Example (`PUT /api/v2/seller/muskila/profile`)

* **Valid Request Example:**
  ```json
  {
    "visit_price": 200.0,
    "allow_custom_bargain": true,
    "min_custom_price": 170.0,
    "bargain_tiers": [
      { "key": "highest", "label": "Highest", "price": 195.0, "quota": 5 },
      { "key": "mid",     "label": "Mid",     "price": 185.0, "quota": 3 },
      { "key": "lowest",  "label": "Lowest",  "price": 170.0, "quota": 2 }
    ]
  }
  ```

* **Validation Error (`422` when `highest.price >= visit_price`):**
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

## Fallback to Visit Fee When All Quotas Are Exhausted

* If all 3 tiers (`highest`, `mid`, `lowest`) have `remaining_quota == 0`:
  * `GET /api/v2/muskila/pros/{proId}/bargain-options` still returns `200` with `base_price` (the Pro's `visit_price`) and `remaining_quota: 0` on each tier.
  * The User App automatically falls back to standard **Visit Fee** (`base_price`) and submits the booking without `bargain_tier_key` (`source: "direct"`).
  * If a client still submits a `bargain_tier_key` whose `remaining_quota <= 0`, return `422`: `"No quota left for this bargain price."`


