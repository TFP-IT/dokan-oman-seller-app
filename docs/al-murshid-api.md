# Al Murshid API (mobile app)

Written for: mobile app developers integrating the Al Murshid (verified driver for your own car) booking screens.

This guide matches the API as it is built. Endpoints that are only proposed are listed in section 9.

---

## 1. Base URL and headers

```
https://YOUR-DOMAIN/api/v2/al-murshid
```

Every request must send these headers:

| Header | Value | Required | Notes |
|---|---|---|---|
| `System-Key` | the app's system key (from the server `.env`, `SYSTEM_KEY`) | Yes | Without it every call returns `200` with `{"result": false, "message": "Request not found!"}`. Ask the backend team for the key. |
| `Accept` | `application/json` | Yes | |
| `App-Language` | `en` or `ar` | Recommended | Sets the language for translated text. |
| `Content-Type` | `application/json` | For POST | |
| `Authorization` | `Bearer <access_token>` | Optional | Send it for logged-in customers. Bookings are then linked to the account. |

The customer login is the core login API: `POST /api/v2/auth/login` (see section 3.1).

---

## 2. Responses and errors

**Success**

```json
{ "result": true, "data": { ... } }
```

Booking creation returns `201` with a `message`.

**Error**

```json
{ "result": false, "message": "The pick-up location field is required.", "errors": { "pickup": ["The Pick-up location field is required."] } }
```

- `errors` is present for validation (`422`) only.
- Show `message` to the user. For `422`, `errors` lists each field.

| HTTP status | Meaning | Example `message` |
|---|---|---|
| 200 | OK | |
| 201 | Booking created | |
| 400 | Action not allowed in the current state | "This booking is already cancelled." |
| 401 | Login or booking phone verification needed | "Please log in to continue." |
| 403 | Not authorized or phone does not match the booking | "Phone number does not match this booking." |
| 404 | Not found, or module switched off | "Not found." / "Al Murshid is not available" |
| 422 | Validation or a business rule failed | "The service field is required." |
| 429 | Too many requests | (rate limit: 15 booking requests per minute) |
| 500 | Server error | "Something went wrong. Please try again." |

When the module is switched off in the admin, every endpoint returns `404` with `"Al Murshid is not available"`. Check `config.enabled` before showing the module.

---

## 3. Endpoints

Use the Postman collection in `docs/al-murshid.postman_collection.json` to try each one.

### 3.1 Log in (for logged-in bookings)

`POST /api/v2/auth/login`

Email login:

```json
{ "login_by": "email", "email": "customer@example.com", "password": "secret123" }
```

Phone login:

```json
{ "login_by": "phone", "email": "96891234567", "password": "secret123" }
```

Response includes `access_token`. Send it as `Authorization: Bearer <access_token>` on later calls.

Booking as a guest is also allowed, so login is optional.

---

### 3.2 Config (load this first)

`GET /config`

Loads everything the home screen needs in one call.

```json
{
  "result": true,
  "data": {
    "enabled": true,
    "lead_time_hours": 1,
    "cancellation_hours": 6,
    "support_phone": "+968 9123 4567",
    "hero": {
      "kicker": "Car & driver booking",
      "title": "Al Murshid",
      "tagline": "Your car, our driver",
      "lead": "Book a verified driver to take the wheel of your own car, ...",
      "image": "https://YOUR-DOMAIN/assets/img/al_murshid/hero-cars.jpg"
    },
    "stats": { "drivers": 6, "available": 3, "rating": "4.8", "trips": 1857 },
    "long_trip": {
      "from": "Muscat", "to": "Salalah", "distance": "1,000 km", "duration": "10–12 hours",
      "stops": ["Adam", "Haima", "Thumrait"],
      "points": ["...", "...", "..."]
    },
    "features": [ { "icon": "las la-id-card", "title": "Licence and ID verified", "desc": "..." } ],
    "steps":    [ { "icon": "las la-map-marked-alt", "title": "Tell us the trip", "desc": "..." } ],
    "faqs":     [ { "q": "Whose car is used?", "a": "..." } ]
  }
}
```

Use `enabled` to hide the module, `lead_time_hours` to block bookings that are too soon, and `cancellation_hours` for the cancel window.

---

### 3.3 Services

`GET /services`

Returns the active services. The keys are fixed: `hourly`, `daily`, `transfer`, `long`.

```json
{
  "result": true,
  "data": [
    {
      "id": 1, "key": "hourly", "title": "Driver by the hour", "short_title": "Hourly",
      "description": "...", "icon": "las la-clock", "pricing": "per_hour",
      "rate": 4, "formatted_rate": "OMR 4.000",
      "from_rate": 3.5, "min_rate": 2, "max_rate": 8,
      "min_hours": 3, "max_hours": 12, "unit": "hour",
      "is_from": false, "needs_dropoff": false
    }
  ]
}
```

> **Changed: drivers set their own prices.** Each driver has a rate per service (`driver.rates`), inside the admin's `min_rate`–`max_rate`. `rate` is only the suggested rate. Show `from_rate` (the cheapest listed driver) as the service's starting price.

Fare rules, which the app uses for its live estimate (`r` = the chosen driver's `rates[service]`, or `from_rate` for "best available"):

| `pricing` | Fare |
|---|---|
| `per_hour` | `r × hours`, where `hours` is between `min_hours` and `max_hours` |
| `flat` | `r` |

**Hourly trips are charged for the time actually driven.** When the trip ends: `final_fare = billed_minutes × unit_rate / 60`, where `billed_minutes` is the time from Start to End (from the pick-up time if nobody pressed Start), at least `min_hours`. `unit_rate` is the driver's hourly rate at booking time. `estimated_fare` (booked hours × rate) is only the estimate. Flat services (`daily`, `transfer`, `long`) keep their fixed fare.

A "best available" booking (`driver: "any"`) is an estimate: `fare_is_estimate: true`, shown as "From". It becomes the assigned driver's rate when Al Murshid assigns one.

The server calculates the official fare when the booking is created (`estimated_fare` in the response). Show that value on the confirmation screen.

---

### 3.4 Drivers

`GET /drivers`

Lists drivers like products. **Search mode:** send `service`, `date` and `time` (Oman time) and the list holds only drivers who can take that trip (available, offer the service, can drive the gearbox, no overlapping booking), best match first, each with `trip_fare`.

Optional query parameters:

| Parameter | Example | Effect |
|---|---|---|
| `service` | `hourly` | Only drivers who offer this service; `trip_fare` is their price for it |
| `date` + `time` | `2026-12-05` + `09:00` | Only drivers free for that slot (send both) |
| `hours` | `3` | Hours for hourly trips (affects `trip_fare` and the slot length) |
| `transmission` | `manual` | `manual` hides automatic-only drivers |
| `pickup` | `Al Khuwair, Muscat` | Drivers whose area appears in it rank first (`near_pickup: true`) |
| `language` | `English` | Speaks this language |
| `min_rating` | `4.5` | Rating at least this |
| `sort` | `best` | `best` (default), `price_asc`, `price_desc`, `rating`, `experience` |
| `available_only` | `1` | Only drivers with status `available` |
| `status` | `busy` | Only drivers with this status |
| `manual` | `1` | Only drivers who can drive a manual car |
| `area` | `Muscat` | Drivers whose area contains this text |

```json
{
  "result": true,
  "data": [
    {
      "id": 1, "slug": "hamed", "name": "Hamed Al Balushi", "initials": "HB",
      "photo": "https://YOUR-DOMAIN/assets/img/al_murshid/drivers/hamed.jpg",
      "status": "available", "is_available": true, "away_until": null,
      "rating": 4.9, "reviews": 212, "trips": 350, "years": 9,
      "area": "Muscat",
      "latitude": 23.588,
      "longitude": 58.3829,
      "languages": ["Arabic", "English"], "manual": true,
      "bio": "9 years driving in Muscat.",
      "rates": { "hourly": 4.5, "transfer": 9 },
      "from_rate": 4.5,
      "trip_fare": 13.5,
      "near_pickup": true
    }
  ]
}
```

`trip_fare` and `near_pickup` appear only in search mode. A service missing from `rates` is one the driver does not offer; booking that driver for it returns `422` on `driver`.

Time off: drivers block the days they do not work.

- A search with `date` and `time` leaves out drivers who are off on any day of that trip.
- `available_only=1` without a date leaves out drivers who are off today.
- `away_until` (`YYYY-MM-DD`) is set while a driver is off today. They can still be booked for later dates.
- Booking a named driver for a day they are off returns `422` on `driver`.

Driver status values:

| `status` | Label to show | Can be booked? |
|---|---|---|
| `available` | Available | Yes |
| `busy` | On a trip | No |
| `offline` | Offline | No |

`photo` is always a URL. If the driver has no photo, it points to a placeholder image, so you can show it directly. `initials` is there if the app wants its own fallback.

`latitude` and `longitude` are floating-point numbers (or `null` if coordinates are not configured in Admin) for rendering driver markers on OpenStreetMap.

`GET /drivers/{slugOrId}`

Returns one driver. Use the `slug` (for example `hamed`) or the numeric `id`. Unknown drivers return `404`.

---

### 3.5 Create a booking

`POST /bookings`

Throttle: 15 requests per minute.

Request body:

```json
{
  "service": "hourly",
  "pickup": "Al Khuwair, Muscat",
  "dropoff": null,
  "date": "2026-12-01",
  "time": "10:00",
  "hours": 3,
  "driver": "any",
  "car_model": "Toyota Camry 2020",
  "transmission": "automatic",
  "contact_name": "Ahmed",
  "contact_phone": "+968 9123 4567",
  "notes": "Please call before arriving"
}
```

Field rules:

| Field | Required | Rule |
|---|---|---|
| `service` | Yes | One of `hourly`, `daily`, `transfer`, `long` |
| `pickup` | Yes | Text, up to 150 characters |
| `dropoff` | Only for `transfer` and `long` | Text, up to 150 characters |
| `date` | Yes | `YYYY-MM-DD` |
| `time` | Yes | `HH:MM` (24-hour) |
| `hours` | Only for `hourly` | Whole number from 3 to 12 |
| `driver` | Yes | `any` (best available) or the slug of an **available** driver |
| `car_model` | No | Up to 80 characters |
| `transmission` | Yes | `automatic` or `manual` |
| `contact_name` | Yes | Up to 100 characters |
| `contact_phone` | Yes | 7 to 30 characters: digits, spaces, `+`, `(`, `)`, `-` |
| `notes` | No | Up to 500 characters |

Business rules:

- The pick-up time must be at least `lead_time_hours` (1 hour) from now. Otherwise `422` on `time`.
- A `manual` car needs a driver who drives manual (`manual: true`). Otherwise `422` on `driver`.
- A driver that is no longer available returns `422` on `driver`. Ask the user to choose again.

Success (`201`):

```json
{
  "result": true,
  "message": "Booking request received successfully. We will contact you soon to confirm.",
  "data": {
    "id": 12,
    "reference": "AM-K3J9QX",
    "status": "pending",
    "status_label": "Pending",
    "service": "hourly",
    "service_title": "Driver by the hour",
    "pickup": "Al Khuwair, Muscat",
    "dropoff": null,
    "pickup_at": "2026-12-01T10:00:00+04:00",
    "formatted_pickup_at": "Tue 1 Dec 2026, 10:00 AM",
    "hours": 3,
    "car_model": "Toyota Camry 2020",
    "transmission": "automatic",
    "estimated_fare": 12,
    "formatted_estimated_fare": "OMR 12.000",
    "contact_name": "Ahmed",
    "contact_phone": "+968 9123 4567",
    "notes": "Please call before arriving",
    "driver": null,
    "driver_slug": null,
    "confirmed_at": null,
    "cancelled_reason": null,
    "created_at": "2026-11-09T12:00:00+04:00"
  }
}
```

`driver` is `null` when the customer chose "any". After Al Murshid assigns a driver it becomes a driver object.

New booking fields:

| Field | Meaning |
|---|---|
| `stage_label` | Plain status for customers: "Waiting for the driver to accept", "Finding a driver", or the status label |
| `fare_is_estimate` | `true` until a driver is assigned; show the fare as "From" |
| `driver_phone` | The driver's phone, only after they accept (`confirmed` / `completed`), else `null` |
| `declined_reason` | Why the chosen driver turned the trip down, while Al Murshid finds another; else `null` |
| `can_start` | Whether to show the customer's Start trip button (section 3.9) |
| `unit_rate` | Agreed price per hour (hourly) or per trip (flat) |
| `time_billed` / `minimum_minutes` | `true` for hourly trips, and the minimum charged |
| `fare_so_far` / `minutes_so_far` | Live fare and time while `in_progress` (hourly), else `null` |
| `final_fare` / `billed_minutes` | Set when the trip ends |
| `payable_fare` | What to show as the price: `final_fare` once ended, else `estimated_fare` |
| `started_at` / `completed_at` | When the trip started and ended, or `null` |

Status flow: `pending` (driver assigned → waiting for them to accept; no driver → Al Murshid assigns one) → `confirmed` (driver accepted) → `in_progress` (customer pressed Start) → `completed` (driver pressed End). The booking is not paid online. Show "No payment now. Your driver confirms the trip."

---

### 3.6 List my bookings

`GET /bookings`

Returns the user's bookings (ordered newest first) as an array of booking objects (same shape as section 3.5).

Requires `Authorization: Bearer <access_token>`. Returns that customer's bookings (up to 100).

> **Changed:** listing by `?phone=` was removed. Anyone who knew a phone number could read and cancel that person's bookings. Guests now open one booking at a time with its reference plus phone (section 3.7). Store the reference on the device after a guest booking.

Optional query parameter:
- `status`: filter by booking status (`pending`, `confirmed`, `completed`, `cancelled`).

```
GET /bookings
GET /bookings?status=pending
```

Returns `401` without a token (also when `phone` is sent), and `422` if `status` is invalid.

```json
{
  "result": true,
  "data": [
    {
      "id": 12,
      "reference": "AM-K3J9QX",
      "status": "pending",
      "status_label": "Pending",
      "service": "hourly",
      "service_title": "Driver by the hour",
      "pickup": "Al Khuwair, Muscat",
      "dropoff": null,
      "pickup_at": "2026-12-01T10:00:00+04:00",
      "formatted_pickup_at": "Tue 1 Dec 2026, 10:00 AM",
      "can_cancel": true,
      "cancel_deadline": "2026-12-01T04:00:00+04:00",
      "hours": 3,
      "car_model": "Toyota Camry 2020",
      "transmission": "automatic",
      "estimated_fare": 12,
      "formatted_estimated_fare": "OMR 12.000",
      "contact_name": "Ahmed",
      "contact_phone": "+968 9123 4567",
      "notes": "Please call before arriving",
      "driver": null,
      "driver_slug": null,
      "confirmed_at": null,
      "cancelled_reason": null,
      "created_at": "2026-11-09T12:00:00+04:00"
    }
  ]
}
```

---

### 3.7 Get a booking

`GET /bookings/{reference}`

Requires **one of**:
- A logged-in owner (`Authorization: Bearer <access_token>` matching the booking's `user_id`), **or**
- Query parameter `phone` matching the booking's `contact_phone`: the full number, at least 8 digits. `91234567`, `+96891234567` and `00968 9123 4567` all match `+968 9123 4567`; a different country code does not.

```
GET /bookings/AM-K3J9QX?phone=+96891234567
```

Throttle: 30 requests per minute.

Returns `401` if neither auth nor `phone` is provided, `403` if the phone does not match or the authenticated user does not own the booking, and `404` for unknown references. Returns the same `data` object as section 3.5.

---

### 3.8 Cancel a booking

`POST /bookings/{reference}/cancel`

Requires **one of**:
- A logged-in owner (`Authorization: Bearer <access_token>` matching the booking's `user_id`), **or**
- `phone` (in the JSON body or `?phone=` query string) matching the booking's `contact_phone`.

Request body (optional for logged-in owner; include `phone` for guest bookings):

```json
{ "reason": "Plans changed", "phone": "+968 9123 4567" }
```

Rules:

- Returns `401` if neither owner login nor `phone` is sent, and `403` if the phone does not match or the authenticated user does not own the booking.
- Cancellation must be requested at least `cancellation_hours` (from `/config`, default 6) before pick-up. Otherwise `422`. Use the booking's `can_cancel` to show or hide the button.
- Throttle: 10 requests per minute.
- Already cancelled bookings return `400`.
- Completed bookings return `400`.

Success:

```json
{ "result": true, "message": "Booking has been cancelled.", "data": { "...": "BookingResource with status cancelled" } }
```

---

### 3.9 Start the trip

`POST /bookings/{reference}/start`

Only the **customer starts** the trip; only the **driver ends** it (from the driver panel). There is no customer `end` endpoint.

Same access rule as cancel (owner token, or `phone` in the body). Throttle: 10 per minute.

- **Start** (customer): booking must be `confirmed` (driver accepted), from 30 minutes before pick-up. Status becomes `in_progress`; the driver shows as "On a trip". Too early returns `422`; already started returns `400`.
- **End** (driver): status becomes `completed` and `final_fare` is set from the time between the customer's Start and the driver's End (hourly trips). If the customer never pressed Start, the driver can end the trip after the pick-up time and the time counts from pick-up.
- Use the booking's `can_start` to show the Start button. Poll `GET /bookings/{reference}` while `in_progress` to see when the driver ends it. `started_at` and `completed_at` are Oman time (`+04:00`).

---

### 3.10 Review the driver

`POST /bookings/{reference}/review`

After the trip is `completed`, the customer rates the driver once, within 30 days. Same access rule as cancel (owner token, or `phone` in the body). Throttle: 10 per minute.

```json
{ "rating": 5, "comment": "On time and careful with my car", "phone": "+968 9123 4567" }
```

- `rating` 1–5 (required), `comment` up to 1000 characters (optional).
- Not completed or already reviewed: `400`. Older than 30 days: `422`.
- The booking now has `can_review` (show the form) and `review` (`{rating, comment, reply, created_at}` once sent).
- The driver's `rating` and `reviews` are recalculated from published reviews. Admins can hide abusive reviews.
- `reply` is the driver's public answer (`null` until they write one).

`GET /drivers/{slugOrId}/reviews?page=1`

Published reviews, newest first, 10 per page:

```json
{ "result": true, "data": [ { "rating": 5, "comment": "...", "reviewer": "Maryam L.", "reply": "Thank you", "replied_at": "2026-11-30T08:00:00+00:00", "created_at": "2026-11-29T15:10:00+00:00" } ],
  "meta": { "rating": 4.8, "reviews": 12, "current_page": 1, "last_page": 2 } }
```

---

## 4. Typical flow in the app

1. `GET /config`. If `enabled` is false, hide the module.
2. `GET /services` and `GET /drivers` (including `latitude` / `longitude` for map pins) for the booking form.
3. Show the live fare from the service rule (section 3.3).
4. The user fills the form. Check the field rules (section 3.5) before sending.
5. `POST /bookings`. On `201`, show the reference and the fare.
6. Logged in: `GET /bookings` for the My Bookings list. Guest: keep the references on the device and call `GET /bookings/{reference}?phone=` for each.
7. Later, `GET /bookings/{reference}` to refresh status, and `POST .../cancel` if the user cancels.

---

## 5. Booking statuses

| `status` | Label | Meaning |
|---|---|---|
| `pending` | Pending | Waiting for the assigned driver to accept, or for Al Murshid to assign one (see `stage_label`) |
| `confirmed` | Confirmed | The driver accepted the trip; `driver_phone` is now shared |
| `in_progress` | On trip | The customer pressed Start; the driver ends it |
| `completed` | Completed | The driver marked the trip done |
| `cancelled` | Cancelled | Cancelled by the customer or Al Murshid |

---

## 6. Things the app should not do

- Do not hard-code drivers, services, prices or FAQs. Read them from the API so admin changes appear.
- Do not compute the final fare alone. Show the `estimated_fare` returned by the booking.
- Do not store the `System-Key` in source code. Load it from the build configuration.

---

## 7. Known limits

- **Rate limits.** Booking creation 15 per minute; get a booking 30 per minute; cancel 10 per minute.
- **Times.** `date` and `time` are Oman time (`config.timezone`, `Asia/Muscat`). `pickup_at` comes back with the `+04:00` offset.
- **Booking window.** From `lead_time_hours` ahead up to `max_advance_days` (both in `/config`).
- **Driver availability.** Choosing a driver who already has an overlapping booking returns `422` on `driver`; offer "any" instead.

---

## 8. Authorization rules

- `GET /bookings` requires an authenticated Bearer token.
- `GET /bookings/{reference}` and `POST /bookings/{reference}/cancel` require **one of**: the authenticated owner (`user_id`), or the matching `contact_phone` (`phone` query param or request body, at least 8 digits).
- Requests missing both auth and `phone` receive `401`; requests with a non-matching phone or another user's token receive `403`.

---

## 9. Proposed endpoints (not built)

These appeared in an earlier draft. The app should not depend on them yet.

| Path | Purpose |
|---|---|
| `GET /fare?service=&hours=` | Server-side fare preview |
| `GET /content` | Features, steps, FAQs (now included in `/config`) |

---

Support: call the number from `config.support_phone`.
