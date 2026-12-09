# Al Murshid: driver app API guide

For the frontend developer building the **driver** side of Al Murshid in the mobile app. The customer side is in [al-murshid-mobile-app.md](al-murshid-mobile-app.md); this guide covers only what a driver does. Every endpoint below is built and covered by `tests/Feature/AlMurshidDriverApiTest.php`.

**Contents:** [1 Product](#1-product) · [2 Setup and login](#2-setup-and-login) · [3 Responses and errors](#3-responses-and-errors) · [4 Account states](#4-account-states) · [5 Endpoints](#5-endpoints) · [6 Trip lifecycle](#6-trip-lifecycle) · [7 Screens](#7-screens) · [8 Test checklist](#8-test-checklist) · [9 Not available](#9-not-available)

---

## 1. Product

A driver is a listing. They set their own rates, choose when they are available, and accept or decline each request. Al Murshid only connects driver and customer; **no payment happens in the app**, so "earnings" is a record of completed trips, not a balance to withdraw.

A driver is a **seller account** with the `al_murshid` module. Rules the app must respect:

- A seller applies once. The Al Murshid team approves it (about 2 working days). Until then the driver is not listed and cannot accept trips.
- The **customer starts** a trip when the driver arrives. The **driver ends** it. There is no driver "start" button.
- The customer's phone number is shown to the driver on every request. The driver's phone is shown to the customer only after the driver accepts.
- Currency is OMR, 3 decimals.

---

## 2. Setup and login

| | URL |
|---|---|
| Driver base | `https://YOUR-DOMAIN/api/v2/al-murshid/driver` |
| Auth base | `https://YOUR-DOMAIN/api/v2/auth` |

Headers are the same as the customer app: `System-Key`, `Accept: application/json`, `App-Language`, `Content-Type: application/json`, and `Authorization: Bearer <token>` on **every** driver call (there is no guest access here).

**Login** uses the normal login with `user_type: "seller"`:

```json
POST /api/v2/auth/login
{ "login_by": "email", "email": "driver@example.com", "password": "secret123", "user_type": "seller" }
```

The response has `access_token`. Customer accounts cannot use the driver API: they get `404`. A driver who also shops as a customer uses the same seller login.

---

## 3. Responses and errors

Success: `{"result": true, ...}`. Failure: `{"result": false, "message": "...", "errors": {...}}`. `message` is ready to show.

| Status | Meaning | App action |
|---|---|---|
| 200 / 201 | OK / created | Continue |
| 400 | Not allowed in the current state (already accepted, already ended) | Show `message`, reload the trip |
| 401 | Token missing or expired | Log in again |
| 403 | Account not approved, or module not assigned | Show `message`; send to the status screen |
| 404 | Not a seller, not your trip, not found, or module switched off | Go back |
| 409 | Already applied | Open the status screen |
| 422 | Validation or business rule | Show `errors[field]` under each field |
| 429 | Too many requests | Wait `Retry-After` seconds |

Dates and times are ISO 8601. Trip times use Oman time `+04:00`. Time off uses plain Oman calendar days (`Y-m-d`).

---

## 4. Account states

`GET /status` first, on every app start. `status` is one of:

| `status` | Meaning | Screen |
|---|---|---|
| `not_applied` | Seller has no driver profile | Join form |
| `pending` | Waiting for the team | "Application sent" |
| `active` | Approved | Driver home |
| `rejected` | Turned down; `data.admin_note` says why | Show note, allow **re-apply** (`can_apply: true`) |
| `suspended` | Paused by the team | Read-only home, banner. Accept, availability, replies and time off return `403` |

Only `active` drivers can do write actions. Every endpoint except `status`, `apply` and `photo` returns `403` for `not_applied`, `pending` and `rejected` accounts: send them to the status screen.

---

## 5. Endpoints

All paths are under the **driver base**.

| Method | Path | Needs approval | Purpose |
|---|---|---|---|
| GET | `/status` | No | Application state, form options |
| POST | `/photo` | No | Upload the face photo |
| POST | `/apply` | No | Apply (or re-apply after rejection) |
| GET | `/dashboard` | Yes | Home screen data |
| POST | `/availability` | Yes | Available, busy or offline |
| GET / PUT | `/profile` | Yes | Read and edit profile |
| GET / PUT | `/rates` | Yes | Read and set rates |
| GET | `/trips` | Yes | Trip list by tab |
| GET | `/trips/{id}` | Yes | One trip |
| POST | `/trips/{id}/accept` | Yes | Accept a request |
| POST | `/trips/{id}/decline` | Yes | Decline with a reason |
| POST | `/trips/{id}/end` | Yes | End a trip |
| GET | `/earnings` | Yes | Earnings by period |
| GET | `/reviews` | Yes | Customer reviews |
| PUT / DELETE | `/reviews/{id}/reply` | Yes | Reply, remove reply |
| GET / POST | `/time-off` | Yes | List, add days off |
| DELETE | `/time-off/{id}` | Yes | Remove days off |

Rate limits (per minute): apply 5, photo 10, availability 30, accept/decline/end 30 each, profile/rates/reviews reply/time off 20.

### 5.1 `GET /status`

```json
{
  "result": true,
  "status": "not_applied",
  "can_apply": true,
  "data": null,
  "services": [{ "key": "hourly", "title": "Driver by the hour", "pricing": "per_hour", "unit": "hour", "min_rate": 2, "max_rate": 15 }],
  "languages": ["Arabic", "English", "Hindi", "Urdu", "Bengali", "Malayalam", "Tamil", "Filipino"]
}
```

`data` is the driver object (5.4) once a profile exists. Use `services` for the rate fields and their limits, and `languages` for the language picker. Do not hard-code either.

### 5.2 `POST /photo`

`multipart/form-data`, field `photo` (jpg, png or webp, max 4 MB). Returns `201`:

```json
{ "result": true, "id": 812, "url": "https://.../uploads/all/abc.jpg" }
```

Send `id` as `photo` in apply and profile update. The id must belong to the signed-in seller, otherwise `422`.

### 5.3 `POST /apply`

```json
{
  "name": "Said Al Harthy",
  "phone": "+968 9123 4567",
  "area": "Muscat",
  "years": 6,
  "languages": ["Arabic", "English"],
  "manual": true,
  "licence_number": "OM-123456",
  "licence_expiry": "2027-08-01",
  "photo": 812,
  "bio": "Careful driver, 6 years in Muscat.",
  "rates": { "hourly": 5, "daily": 40 }
}
```

| Field | Rule |
|---|---|
| `name` | required, max 100 |
| `phone` | required, 8 to 30 chars of digits, `+`, space, `()`, `-` |
| `area` | required, max 100 |
| `years` | required, 0 to 50 |
| `languages` | required, at least one, from `GET /status` `languages` |
| `manual` | required, boolean (`true` = can drive manual gearbox) |
| `licence_number` | required, max 40 |
| `licence_expiry` | required, `Y-m-d`, must be in the future |
| `photo` | required on apply, an id from `/photo` |
| `bio` | optional, max 600 |
| `rates` | required object `service_key: price`. At least one service, each inside `min_rate` to `max_rate`. Leave a service out to say "I do not offer it" |

Returns `201` with `status: "pending"` and the driver object. `409` if already pending, active or suspended.

### 5.4 Driver object

Returned by `/profile`, `/status` and `/apply`.

```json
{
  "id": 14, "slug": "said-al-harthy", "name": "Said Al Harthy",
  "photo": "https://.../abc.jpg", "photo_id": 812,
  "phone": "+968 9123 4567", "area": "Muscat", "years": 6,
  "languages": ["Arabic", "English"], "manual": true, "bio": "...",
  "licence_number": "OM-123456", "licence_expiry": "2027-08-01",
  "rating": 4.8, "reviews": 32, "trips": 80,
  "account_status": "active", "can_work": true, "admin_note": null,
  "availability": "available",
  "rates": { "hourly": 5, "daily": 40 },
  "checklist": [{ "done": true, "label": "Clear profile photo" }]
}
```

`checklist` is the profile-strength list (photo, bio of 40+ characters, two languages, a rate for every service, licence valid for two more months). Show the undone items as tips.

### 5.5 `GET /dashboard`

```json
{
  "result": true,
  "account_status": "active", "can_work": true, "availability": "available", "rating": 4.8,
  "time_off": { "id": 3, "starts_on": "2026-12-20", "ends_on": "2026-12-22", "note": "Family" },
  "to_end": [ /* trip objects: running, or accepted and past pick-up */ ],
  "requests": [ /* up to 3 newest waiting requests */ ], "requests_count": 4,
  "upcoming": [ /* up to 6 accepted trips */ ], "upcoming_count": 2,
  "earnings": {
    "month": 120.5, "month_trips": 9, "last_month": 98, "week": 40,
    "days": [{ "date": "2026-12-03", "total": 15, "trips": 1 }]
  },
  "rating_breakdown": { "5": 20, "4": 8 },
  "currency": "OMR"
}
```

Show in this order, because it is the order of urgency: `to_end`, `requests`, `upcoming`, then earnings. `time_off` is the leave running now or starting within 14 days (or `null`). `earnings.days` always has the last 7 days.

### 5.6 `POST /availability`

Body `{ "status": "available" | "busy" | "offline" }`. Returns `{ "result": true, "availability": "offline" }`. `422` while a trip is running (the driver shows "On a trip" until they end it).

### 5.7 `PUT /profile`

Same fields as apply, except `photo` and `rates` are optional (rates have their own endpoint). Send the full profile, not only changed fields. Returns the updated driver object.

### 5.8 `GET /rates` and `PUT /rates`

`PUT` body `{ "rates": { "hourly": 6.5, "daily": null } }`. `null` or an empty value removes the service. Returns the saved `rates`. `422` with `errors["rates.hourly"]` when a price is outside the allowed range, or when no service is offered. New bookings use the new rate immediately; existing bookings keep the rate they were made with.

### 5.9 `GET /trips?tab=requests|upcoming|past&page=1`

| Tab | Contains |
|---|---|
| `requests` (default) | Pending, pick-up in the future. Needs an answer |
| `upcoming` | Accepted or running |
| `past` | Completed or cancelled, newest first |

```json
{
  "result": true, "tab": "requests",
  "counts": { "requests": 4, "upcoming": 2, "past": 31 },
  "data": [ /* trip objects */ ],
  "meta": { "current_page": 1, "last_page": 1, "per_page": 10, "total": 4 }
}
```

Use `counts` for the tab badges.

### 5.10 Trip object

```json
{
  "id": 77, "reference": "AM-7K2Q9X", "status": "pending", "status_label": "Pending",
  "service": "hourly", "service_title": "Driver by the hour",
  "pickup": "Seeb airport", "dropoff": null,
  "pickup_at": "2026-12-12T10:00:00+04:00", "formatted_pickup_at": "Sat 12 Dec 2026, 10:00 AM",
  "hours": 3, "car_model": "Toyota Camry", "transmission": "automatic", "notes": "Two suitcases",
  "customer": { "name": "Maryam Al Lawati", "phone": "+968 9555 1234" },
  "can_accept": true, "can_decline": true, "can_end": false,
  "started_at": null, "completed_at": null,
  "estimated_fare": 15, "unit_rate": 5, "time_billed": true,
  "minutes_so_far": null, "fare_so_far": null,
  "billed_minutes": null, "final_fare": null,
  "payable_fare": 15, "formatted_payable_fare": "OMR 15.000",
  "cancelled_reason": null,
  "review": null,
  "confirmed_at": null, "created_at": "2026-12-09T08:00:00+00:00"
}
```

Drive the buttons from `can_accept`, `can_decline` and `can_end`; never recompute them from `status`. `payable_fare` is the final fare when the trip has ended, otherwise the estimate. Hourly trips (`time_billed: true`) are billed for the minutes actually driven, with a minimum; while running, show `minutes_so_far` and `fare_so_far`. `review` is present on completed trips the customer rated.

### 5.11 Accept, decline, end

| Call | Body | Result |
|---|---|---|
| `POST /trips/{id}/accept` | none | Trip becomes `confirmed`. `422` if you have time off or another accepted trip at that time. `400` if it is not pending. |
| `POST /trips/{id}/decline` | `{ "reason": "..." }` (3 to 500 chars, required) | Trip returns to Al Murshid for another driver. Works on pending **and** accepted trips before pick-up. |
| `POST /trips/{id}/end` | none | Trip becomes `completed`, fare is finalised, driver becomes available again. `422` if it was accepted but the customer has not started it and pick-up time has not passed. |

All return `{ "result": true, "message": "...", "data": <trip> }`. After **decline**, `data` is `null`: the trip is no longer yours, so remove it from every list.

Action errors use the status codes in section 3, with the reason in `message`.

### 5.12 `GET /earnings?period=month`

`period`: `month` (default), `last_month`, `quarter` (last 90 days), `year`, `custom`. For `custom` send `from` and `to` (`Y-m-d`, `to` not before `from`, at most one year). Add `page`.

```json
{
  "result": true, "period": "month", "from": "2026-12-01", "to": "2026-12-09", "currency": "OMR",
  "summary": {
    "total": 120.5, "count": 9, "average": 13.389, "minutes": 1620,
    "chart": [{ "date": "2026-12-01", "total": 15, "trips": 1 }],
    "chart_unit": "day",
    "services": [{ "name": "Driver by the hour", "total": 90, "trips": 6 }]
  },
  "data": [ /* completed trip objects, newest first */ ],
  "meta": { "current_page": 1, "last_page": 1, "per_page": 15, "total": 9 }
}
```

`chart_unit` is `day` for periods under about a month, otherwise `month`. A trip counts on the Oman day it ended. There is no CSV download in the API; the web panel has it.

### 5.13 Reviews

`GET /reviews?filter=all|unanswered&stars=1..5&page=1`

```json
{
  "result": true, "rating": 4.8, "unanswered": 3,
  "breakdown": { "5": 20, "4": 8 },
  "data": [{
    "id": 9, "rating": 5, "comment": "On time and careful",
    "reviewer": "Maryam A.", "booking_reference": "AM-7K2Q9X", "service_title": "Driver by the hour",
    "reply": null, "replied_at": null, "created_at": "2026-12-05T10:00:00+00:00"
  }],
  "meta": { "current_page": 1, "last_page": 1, "per_page": 10, "total": 28 }
}
```

Only reviews the team has not hidden appear. `PUT /reviews/{id}/reply` with `{ "reply": "Thank you" }` (2 to 600 chars) publishes or replaces the reply. `DELETE /reviews/{id}/reply` removes it. Both return the updated review in `data`.

### 5.14 Time off

`GET /time-off`:

```json
{
  "result": true, "today": "2026-12-09", "max_date": "2027-12-09", "max_length_days": 180,
  "upcoming": [{ "id": 3, "starts_on": "2026-12-20", "ends_on": "2026-12-22", "label": "20 – 22 Dec", "note": "Family" }],
  "past": []
}
```

`POST /time-off` body `{ "starts_on": "2026-12-20", "ends_on": "2026-12-22", "note": "Family" }`. Both dates are included. Rules: not in the past, up to one year ahead, one entry up to 180 days, `ends_on` not before `starts_on`, no overlap with existing time off, and **no open trips on those days** (`422` names the trip references; decline or finish them first). Returns `201` with the entry in `data`. `DELETE /time-off/{id}` removes it.

While a driver has time off today they show as away to customers and cannot be booked on those days.

---

## 6. Trip lifecycle

```
pending ──accept──> confirmed ──customer starts──> in_progress ──driver ends──> completed
   │                    │
   └──decline───────────┘ (back to Al Murshid, trip leaves your list)
customer or team can cancel pending or confirmed trips: status becomes cancelled
```

| Status | Driver can |
|---|---|
| `pending` | Accept, decline (until pick-up) |
| `confirmed` | Decline (until pick-up). End, but only once pick-up time has passed (customer forgot to press Start) |
| `in_progress` | End |
| `completed`, `cancelled` | Nothing |

**Keeping the screen up to date.** There is no push notification yet. Poll `GET /dashboard` about every 30 seconds while the home screen is open, and refresh on app resume. Poll `GET /trips/{id}` every 15 seconds on a running trip's screen. Stop polling when the screen closes.

---

## 7. Screens

| Screen | Calls |
|---|---|
| Start gate | `GET /status`, branch on `status` |
| Join form | `GET /status` (options), `POST /photo`, `POST /apply` |
| Waiting / rejected / suspended | `GET /status` |
| Home | `GET /dashboard`, `POST /availability` |
| Trips (3 tabs) | `GET /trips` |
| Trip detail | `GET /trips/{id}`, accept, decline, end |
| Rates | `GET /rates`, `PUT /rates` |
| Profile | `GET /profile`, `PUT /profile`, `POST /photo` |
| Earnings | `GET /earnings` |
| Reviews | `GET /reviews`, reply, remove reply |
| Time off | `GET /time-off`, `POST`, `DELETE` |

Design notes:

- On the trip detail, make **Call customer** (`tel:` link on `customer.phone`) a primary action. Show the phone number left-to-right even in Arabic.
- Decline always opens a reason sheet; accept needs no confirmation but must show the loading state, because it can fail with a clash message.
- Disable write buttons when `can_work` is `false` and say why.
- Mirror the layout rules of the customer app: RTL for Arabic, OMR with 3 decimals.

---

## 8. Test checklist

1. Customer token calls `/status`: `404`.
2. New seller: `not_applied`, apply without photo gives `422` on `photo`, with photo gives `pending`. Applying again gives `409`.
3. Pending driver opens `/trips`: `403`.
4. After the team approves: `/trips`, `/dashboard` work.
5. Another driver's trip id: `404` on show, accept, decline, end.
6. Accept, then accept again: `400`.
7. Decline without a reason: `422`. Decline with a reason: trip disappears from your lists.
8. Accept a trip that clashes with an accepted trip or time off: `422` with the clash in `message`.
9. End a running trip: `completed`, `final_fare` set, availability back to `available`.
10. Set availability while a trip runs: `422`.
11. Rate outside the allowed range: `422` on `rates.<key>`.
12. Time off over an open trip: `422`. Delete someone else's time off: `404`.
13. Reply to a review, then remove it.
14. Suspended driver: reads work, accept and availability return `403`.

---

## 9. Not available

- Push notifications (use polling)
- Earnings CSV download and payouts (nothing is paid in the app)
- Editing the licence or photo does not re-trigger review
- Live location sharing
- Driver-initiated start of a trip (the customer starts it)
