# Meat Buddy seller API: backend spec

**For:** the backend developer.
**Base URL:** `https://dokan.om/api/v2/seller/meat-buddy`
**Status on 7 Dec 2026:** the customer API (`/meat-buddy/*`) is live. None of the
seller routes below exist yet; they answer "Invalid Route". The seller app screens
are finished and already call these routes, so the app works as soon as they exist.

Please keep paths, field names and status names exactly as written.

The bargaining, voting and payment rules are in the customer spec,
`Dokan-app/docs/MEAT_BUDDY_POST_API.md`. This file does not repeat them. Where the
two differ, follow section 8 here.

---

## 1. What the vendor does

1. Adds an animal with photos, meat weight and three prices.
2. Customer groups that fill up get that animal as a candidate. The server bargains
   for the vendor. The vendor only watches.
3. If the group picks the vendor and everyone pays, the vendor gets an **order**.
4. The vendor confirms, slaughters, delivers to each member, and is paid.

| Price | Field | Who sees it |
|---|---|---|
| Asking price | `price_omr` | everyone |
| Deal price: offers at or above it are accepted | `deal_price` | only this vendor |
| Floor price: never sell below it | `floor_price` | only this vendor |

`floor_price ≤ deal_price ≤ price_omr`

---

## 2. Do these first

These three things are missing in the data today. Without them the endpoints cannot
work.

**2.1 Link each vendor to a seller login.** A vendor record (like "Hamed Al-Riyami")
needs the `user_id` of a seller account, because the seller app signs in with the
normal seller login. `POST /meat-buddy/supplier-applications` has no login, so the
admin needs a way to choose the seller account when approving an application.

**2.2 Use the same animals table the customers see.** `GET /meat-buddy/vendor-offers`
returns the whole-animal listings (ids 11 to 15 today). The seller endpoints must read
and write those same rows. Add the columns if they are missing: `deal_price`,
`floor_price`, `quantity`, `reserved`, `is_hidden`, `photos` (a list). The old
share listings (`slots` above 1) are not part of the seller app; leave them out.

**2.3 Keep each vendor's history in a group.** The customer spec deletes a quote when
a vendor is rejected, sold out or hidden. The vendor still has to see that group under
"Lost", so keep one row per group and animal:

`meat_buddy_vendor_groups`: `id`, `post_id`, `vendor_offer_id`, `vendor_id`,
`asking_price`, `price`, `accepted`, `rounds` (JSON), `my_votes`, `votes_cast`,
`result`, `winner_price`, timestamps. Unique on (`post_id`, `vendor_offer_id`).

- Create the row when the group fills and the animal becomes a candidate.
- Update it in the same transaction as each offer round, vote and vote close.
- If a member leaves and the group goes back to `filling`, delete its rows. They are
  created again when it refills.

A vendor can have two animals in one group. That gives two rows, so the app uses this
row's `id` as the group id, not `post_id`.

---

## 3. Basics

**Headers the app sends**

| Header | Value |
|---|---|
| `Authorization` | `Bearer <seller token>`, on every call |
| `System-Key`, `App-Language`, `Accept: application/json` | as in the other modules |
| `Idempotency-Key` | a UUID, on the calls marked ⚡ |

**Success**
```json
{ "success": true, "message": "", "data": {} }
```

**Lists** (20 per page, newest first, `?page=2`)
```json
{ "success": true, "data": [], "meta": { "current_page": 1, "last_page": 3 } }
```

**Error.** Use the real HTTP code. The app shows the first `errors` entry, else `message`.
```json
{ "success": false, "message": "Please check the form.", "errors": { "deal_price": ["Deal price must be at most the asking price."] } }
```

| Code | When | What the app does |
|---|---|---|
| 401 | token missing or expired | signs out |
| 403 | signed in, but not an approved vendor | shows `message` |
| 404 | not found, or belongs to another vendor | shows `message` |
| 409 | a request with the same `Idempotency-Key` is still running | waits 2.5 s, tries again (3 times) |
| 422 | a rule was broken | shows `message`, marks the fields |

**Idempotency (⚡).** If the same user sends the same key again, do not run the action
again; return the first answer. Keep keys for 24 hours. The app reuses a key only when
it got no clear answer (timeout, 409 or 5xx). If the first try ended in a 5xx and
changed nothing, let the same key run again.

**Times** are UTC, like `2026-12-07T10:00:00Z`. `slaughter_date` is a plain date,
`2026-12-10`. **Money and kg** are numbers, not text.

---

## 4. Endpoints

| # | Method | Path | ⚡ | Returns in `data` |
|---|---|---|---|---|
| 1 | GET | `/application` | | Application |
| 2 | GET | `/dashboard` | | Dashboard |
| 3 | GET | `/offers?status=active\|hidden\|sold_out` | | Offer list |
| 4 | POST | `/offers` | ⚡ | Offer |
| 5 | POST | `/offers/{id}` | ⚡ | Offer |
| 6 | POST | `/offers/{id}/visibility` | ⚡ | Offer |
| 7 | DELETE | `/offers/{id}` | ⚡ | null |
| 8 | GET | `/groups?tab=live\|won\|lost` | | Group list |
| 9 | GET | `/groups/{id}` | | Group with `rounds` |
| 10 | GET | `/orders?tab=active\|delivered\|cancelled` | | Order list |
| 11 | GET | `/orders/{id}` | | Order |
| 12 | POST | `/orders/{id}/status` | ⚡ | Order |
| 13 | POST | `/orders/{id}/cancel` | ⚡ | Order |
| 14 | GET | `/earnings` | | Earnings |
| 15 | POST | `/device` | | null |

`/application` works for **any** signed-in seller. All others need an approved vendor
(else 403) and only return that vendor's own data.

---

## 5. Account and animals

### 5.1 `GET /application`
```json
{ "status": "approved", "farm_name": "Nizwa Livestock", "admin_notes": null }
```
`status`: `not_applied` · `pending` · `approved` · `rejected`. A seller with no vendor
record gets 200 with `not_applied`, not an error. `admin_notes` is shown to a rejected
vendor.

### 5.2 `GET /dashboard`
```json
{
  "vendor": { "name": "Nizwa Livestock", "photo_url": "https://…", "location": "Nizwa, Ad Dakhiliyah", "rating": 4.6 },
  "active_offers": 2,
  "live_groups": 2,
  "won_awaiting_payment": 1,
  "orders_to_handle": 1,
  "pending_payout": 434.15,
  "released_total": 1280.5,
  "action_orders": [],
  "recent_results": []
}
```

| Field | Meaning |
|---|---|
| `live_groups` | groups with `result` = `pending` |
| `won_awaiting_payment` | `result` = `won` and group status `paying` |
| `orders_to_handle` | orders not `delivered` or `cancelled` |
| `pending_payout` / `released_total` | sum of `payout.net` where payout is `held` / `released` |
| `action_orders` | up to 5 full Order objects to handle, oldest first |
| `recent_results` | up to 5 Group objects that are not `pending`, newest first |

### 5.3 Offer object
```json
{
  "id": 13,
  "animal_title": "Dhofari Cow",
  "photos": ["https://…/1.jpg", "https://…/2.jpg"],
  "live_weight_kg": 300,
  "meat_kg": 150,
  "location": "Nizwa, Ad Dakhiliyah",
  "description": "Grass-fed, vet checked.",
  "price_omr": 490,
  "deal_price": 465,
  "floor_price": 440,
  "quantity": 3,
  "reserved": 1,
  "available": 2,
  "status": "active",
  "live_groups": 2
}
```
- There is no animal category. Vendors only type a name. If the table's `category`
  column is required, make it nullable.
- `quantity` = animals not sold yet. `available` = `quantity − reserved`.
- `status`: `hidden` if hidden, else `sold_out` if `available` is 0, else `active`.
- The first photo is the customer's `animal_photo_url`.
- On older rows where the deal or floor price is empty, treat it as `price_omr`.

### 5.4 `POST /offers` and `POST /offers/{id}`
`multipart/form-data`. Both send **all** text fields every time. Edit is a plain POST
(no `_method`).

| Field | Rule |
|---|---|
| `animal_title` | required, max 60 |
| `live_weight_kg` | above 0 |
| `meat_kg` | above 0, less than `live_weight_kg` |
| `location` | required, max 191 |
| `description` | optional, max 500 |
| `price_omr`, `deal_price`, `floor_price` | above 0, up to 3 decimals, floor ≤ deal ≤ asking |
| `quantity` | whole number, 1 or more, not less than `reserved` |
| `photos[0]`, `photos[1]`… | new images, jpg/png/webp, max 5 MB each |
| `remove_photos[0]`… | edit only: URLs to remove, exactly as in `photos` |

After saving there must be 1 to 5 photos. New photos go after the kept ones. A new
animal is on sale at once.

Changing prices affects the next offer round. A price already given to a group never
goes up.

### 5.5 `POST /offers/{id}/visibility`
Body `{ "active": false }`. Hiding removes the animal from groups that are `bargaining`
or `voting` (group `result` becomes `removed`). Groups already won keep it.

### 5.6 `DELETE /offers/{id}`
Refuse with 422 if the animal is in a live group, a won group being paid, or an
unfinished order: "This animal is in a group that has not finished. Hide it instead."
Soft delete, so old orders still show it.

---

## 6. Groups and orders

### 6.1 Group object
```json
{
  "id": 501,
  "post_id": 104,
  "title": "Eid share, family of 7",
  "total_shares": 7,
  "members_count": 5,
  "target_meat_kg": 160,
  "status": "voting",
  "deadline": "2026-12-08T10:00:00Z",
  "offer": { "id": 13, "animal_title": "Dhofari Cow", "photo_url": "https://…", "meat_kg": 150 },
  "asking_price": 490,
  "my_price": 457,
  "accepted": false,
  "rank": 2,
  "candidates_count": 12,
  "lowest_price": 450,
  "rounds_used": 3,
  "bargain_rounds": 3,
  "my_votes": 2,
  "votes_cast": 4,
  "result": "pending",
  "final_price": null,
  "winner_price": null,
  "paid_count": null,
  "order_id": null,
  "rounds": [
    { "round": 1, "offer": 400, "reply": "too_low", "price": 478 },
    { "round": 2, "offer": 440, "reply": "counter", "price": 459 },
    { "round": 3, "offer": 455, "reply": "counter", "price": 457 }
  ]
}
```

| Field | Meaning |
|---|---|
| `id` | the `meat_buddy_vendor_groups` row (2.3) |
| `status` | the group's status: `bargaining` · `voting` · `paying` · `ordered` · `cancelled` |
| `asking_price` | the asking price when the group filled |
| `my_price` | this animal's current price in the group |
| `rank` | 1 = cheapest current price among the candidates |
| `final_price` | only when won |
| `winner_price` | only when lost; never send the winner's name |
| `paid_count` | members who have paid, only when won |
| `order_id` | set once the order exists |
| `rounds` | needed in `/groups/{id}`, optional in lists. `reply`: `accepted` · `counter` · `too_low` · `unchanged` |

| `result` | When | Tab |
|---|---|---|
| `pending` | group is bargaining or voting | live |
| `won` | this animal won (being paid, or ordered) | won |
| `lost` | another animal won | lost |
| `rejected` | won, then the pilot rejected it | lost |
| `removed` | hidden or sold out before the vote closed | lost |
| `cancelled` | the group, or its order, was cancelled | lost |

If the pilot rejects the winner and voting opens again, the other animals that were
still candidates go from `lost` back to `pending`.

Never send member names, phones or chat here. The vendor sees people only in an order.

### 6.2 Order object
Create it in the same transaction as the last payment. There must be exactly one order
per group.
```json
{
  "id": 88,
  "order_ref": "MB-104-7F3K",
  "group_title": "Eid share, family of 7",
  "offer": { "id": 13, "animal_title": "Dhofari Cow", "photo_url": "https://…", "meat_kg": 150 },
  "total_shares": 7,
  "final_price": 457,
  "status": "placed",
  "slaughter_date": null,
  "members": [
    { "name": "Yousuf B.", "phone": "+968 …", "shares": 4, "meat_kg": 85.7, "amount_paid": 261.143, "address": "House 12, Al Khuwair, Muscat" },
    { "name": "Hamed S.", "phone": "+968 …", "shares": 3, "meat_kg": 64.3, "amount_paid": 195.857, "address": "Villa 4, Seeb, Muscat" }
  ],
  "payout": { "gross": 457, "commission": 22.85, "net": 434.15, "status": "held" },
  "timeline": [ { "status": "placed", "at": "2026-12-07T08:00:00Z", "note": null } ],
  "next_actions": ["confirmed", "cancel"],
  "created_at": "2026-12-07T08:00:00Z"
}
```
- `members[].meat_kg` = `offer.meat_kg × shares ÷ total_shares`.
- `phone` comes from the member's Dokan account.
- Save title, photo, kg, prices and addresses **in the order**, so later edits do not
  change it.
- `payout.gross` = money actually collected. **Commission is 0% for now**
  (`commission: 0`, `net` = `gross`). Make it an admin setting so it can be turned on
  later, for new orders only. The 5% in the example only shows the format.
- `payout.status`: `held` · `released` · `refunded`.

**Pilot address.** The customer app now sends `address` in `POST /meat-buddy/posts`, the
same way as in `join`. Save it on the pilot's member row. Older app versions do not send
it; then use the pilot's default Dokan address, or `null` if there is none.

### 6.3 `POST /orders/{id}/status`
```json
{ "status": "confirmed", "slaughter_date": "2026-12-10" }
```

| Order is | `next_actions` | `slaughter_date` sent |
|---|---|---|
| `placed` | `["confirmed", "cancel"]` | with `confirmed`: the planned date, today or later |
| `confirmed` | `["slaughtered", "cancel"]` | with `slaughtered`: the real date, from the order date to today |
| `slaughtered` | `["out_for_delivery"]` | |
| `out_for_delivery` | `["delivered"]` | |
| `delivered`, `cancelled` | `[]` | |

Check dates in Oman time. A status not in `next_actions` → 422 "This order cannot move
to that step now."

On every step: add to `timeline`, set `order_status` and `slaughter_date` on the
customer's post, and write the group chat system message.

On `delivered`: payout becomes `released`, `net` is added to what Dokan owes the seller,
and `quantity` and `reserved` each go down by 1.

### 6.4 `POST /orders/{id}/cancel`
Body `{ "reason": "Animal is sick" }`, required, max 200. Only while `cancel` is in
`next_actions`. In one transaction: refund every member's wallet, payout `refunded`,
order and post `cancelled`, group `result` `cancelled`, `reserved` down by 1, chat
message with the reason. Save the reason as the `timeline` note.

### 6.5 `GET /earnings`
```json
{
  "pending": 434.15,
  "released": 1280.5,
  "commission_total": 67.4,
  "recent": [ { "order_id": 88, "order_ref": "MB-104-7F3K", "net": 434.15, "status": "held", "at": "2026-12-07T08:00:00Z" } ]
}
```
`commission_total` counts released orders only. `recent`: the last 20 orders, newest first.

---

## 7. Push notifications

`POST /device` with `{ "device_token": "…", "device_type": "android" }`. The app sends it
after sign-in and at start, for every seller; answer 403 if the seller is not a vendor.
A token belongs to one user: if another user registers it, move it. Remove the user's
tokens on `auth/logout`.

Send a normal FCM notification (title and body) plus this `data`:

| `type` | When | Also send | Tap opens |
|---|---|---|---|
| `meat_buddy_group` | a full group got this vendor's animal | `group_id` | group |
| `meat_buddy_won` | the vote chose this vendor | `group_id` | group |
| `meat_buddy_rejected` | the pilot rejected this vendor | `group_id` | group |
| `meat_buddy_order` | everyone paid, order placed | `order_id` | order |
| `meat_buddy_cancelled` | a won group or an order was cancelled by someone else | `order_id`, else `group_id` | order or group |
| `meat_buddy_payout` | payout released | `order_id` | earnings |

`group_id` is the Group object's `id`. Do not push for each bargaining round.

---

## 8. Where this differs from the customer spec

1. `slaughter_date` is set at `confirmed` (planned) and updated at `slaughtered` (real).
   The customer spec says only at `slaughtered`.
2. Vendor history is kept after a quote is deleted (2.3).
3. The seller app guide it links to is replaced by this file.

Groups have no animal type (owner's decision). Candidates are picked by meat weight and
price only, as in the customer spec.

`deal_price` and `floor_price` must appear **only** in the Offer object of sections
5.3 to 5.5. Not in groups, orders, the customer API, chat or errors shown to customers.

---

## 9. Please confirm with the app owner

| # | Question | Suggested answer |
|---|---|---|
| 1 | Does a new animal need admin approval? | No. Approved vendors publish at once; the admin can hide an animal. |
| 2 | How does the vendor get released money? | Paid by the Dokan office, like Cook Habibi. |

---

## 10. Test before handing over

1. A seller with no vendor record: `/application` gives 200 `not_applied`; `/dashboard` gives 403.
2. Add an animal in the seller API. It appears in `GET /meat-buddy/vendor-offers`, without the deal and floor price.
3. Asking 490, deal 465, floor 440; offers 400, 440, 455. `/groups/{id}` shows 478, 459, 457.
4. Two animals of one vendor in one group: two rows in `/groups`, each opens on its own.
5. The pilot rejects the vendor: the group moves to Lost with `rejected`, and `reserved` goes down.
6. The last member pays: one order, every member has kg, phone and address (the pilot too).
7. Confirm → slaughtered → out for delivery → delivered: the customer's `order_status` follows, the payout is released once.
8. Cancel a `confirmed` order: every wallet is refunded once. Cancel a `slaughtered` order: 422.
9. Send `POST /offers` twice with the same `Idempotency-Key`: one animal.
10. Vendor A opens vendor B's offer, group or order: 404.
