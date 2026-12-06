# Meat Buddy Seller App: developer guide (group deals with automatic bargaining)

**Written for:** the Flutter developer building the Meat Buddy part of `dokan-seller-app`,
and the backend developer building `/seller/meat-buddy/*`.
**Status:** the customer side is finished in `dokan-app` (running on a mock); this
seller side is **not built yet**. Build it once the backend endpoints below exist.

**Read together with:** `dokan-app/docs/MEAT_BUDDY_POST_API.md`, the customer contract
for the same feature (the bargaining rules, vote and payment). This guide does not
repeat those rules; it covers what the **vendor** sees and does.

---

## 1. The feature in one minute

On the customer app, people form a group to share one animal (for example 7 shares
of a cow). When the group is full, the server picks the vendor offers that fit it
and the group's **pilot** sends a price offer to all of them at once, up to 3 rounds.
**The vendor does not answer by hand.** For each animal offer the vendor sets three
prices in this seller app, and the server answers for them instantly:

| Price | Who sees it | Meaning |
|---|---|---|
| **Asking price** (`price_omr`) | everyone | The starting price. |
| **Deal price** (`deal_price`) | **only this vendor** | Any offer at or above it is accepted at once. |
| **Floor price** (`floor_price`) | **only this vendor** | Below it the offer is called "too low". The vendor's price never goes below it (§4). |

`floor_price ≤ deal_price ≤ price_omr`.

Then the group votes on the vendors at the prices they ended up at. If the vendor
wins and every member pays, the vendor gets an **order** for one animal, with every
member's share and delivery address. The vendor confirms, slaughters, delivers, and
is paid when it is delivered.

So the seller app has 4 jobs:
1. **Animal offers:** list animals with photos, meat kg and the 3 prices.
2. **Group deals:** watch the groups the vendor's animals are in, how bargaining
   went, the votes, and whether they won.
3. **Orders:** handle won groups through to delivery.
4. **Earnings:** money held until delivery, then released.

---

## 2. How it fits the seller app

Follow the same module pattern as `lib/asli_100/`, `lib/cook_habibi/` and
`lib/hal_al_muskila/`:

| File | Mirrors | Job |
|---|---|---|
| `lib/meat_buddy/mb_api.dart` | `asli_api.dart` / `ch_api.dart` | HTTP client for `{base}/seller/meat-buddy/...`, headers, `Idempotency-Key`, `MbApiException`, `MbPage<T>` |
| `lib/meat_buddy/mb_models.dart` | `asli_models.dart` | Models in §6 with safe parsers |
| `lib/meat_buddy/mb_repository.dart` | `asli_repository.dart` | One method per endpoint in §7 |
| `lib/meat_buddy/mb_session.dart` | `asli_session.dart` | `startScreen()` gate, `getStatus()` for `ServiceChooser`, push register, sign-out |
| `lib/meat_buddy/mb_ui.dart` | `asli_ui.dart` | money/kg formatters, status pills, cards |
| `lib/meat_buddy/screens/…` | | Screens in §5 |

Add a card to `SellerServices` in `lib/screens/service_chooser.dart`:

```dart
SellerService(
  id: "meat_buddy",
  title: "Meat Buddy",
  subtitle: "Sell whole animals to share groups, auto-bargaining, orders and earnings",
  open: MbSession.startScreen,
  status: MbSession.getStatus,
  // icon / colour like the others
),
```

`MbSession.getStatus()` (silent, `null` on error), in this order:
- application `pending` → "Application under review" (amber)
- application `rejected` → "Application needs changes" (red)
- dashboard `orders_to_handle > 0` → "N order(s) need action" (amber)
- dashboard `live_groups > 0` → "In N live group(s)" (green)
- else → "Active" (green)

---

## 3. API basics

**Base:** `{AppConfig.BASE_URL}/seller/meat-buddy` (= `/api/v2/seller/meat-buddy`).

Headers, errors, pagination and idempotency are exactly as in the other seller
modules (see `seller_app_developer_guide.md` §1–2):

| Header | Value |
|---|---|
| `Accept` | `application/json` |
| `System-Key` | `AppConfig.system_key` |
| `App-Language` | `en` / `ar` |
| `Authorization` | `Bearer <seller token>` on every call |
| `Idempotency-Key` | UUID v4 on every write marked ⚡ |

Envelope: `{ "result": bool, "message": string, "data": … }`; validation errors
are 422 with `errors: { field: [messages] }`. Check both the HTTP status and
`result == false` / `success == false` in a 200 body (same as `AsliApi`). Lists are
paginated (`data`, `meta.current_page`, `meta.last_page`), 20 per page.

| HTTP | App does |
|---|---|
| 401 / 403 | sign out, go to `Login()` (except in `startScreen`/`getStatus`) |
| 404 | not found or not this vendor's |
| 409 | same `Idempotency-Key` still running: keep the key, retry in 2–3 s |
| 422 | show `message`, put `errors` on the form fields |

---

## 4. Rules the vendor must understand (show them in the app)

Show these as short help text on the offer form and the group screens:

1. **Automatic replies.** Every offer from a group is answered by the server from
   the vendor's deal and floor prices, at any time of day. Per offer, against the
   vendor's current price in that group:
   - offer ≥ current price → accepted at the current price
   - offer ≥ deal price → **accepted at the offer**
   - floor ≤ offer < deal → counter halfway between the offer and the current price
   - offer < floor → "too low", counter halfway between the deal price and the current price

   Counters are rounded up to a whole OMR and never go up.
2. **How low can the price go?** Never below the **floor price**. A counter is
   always above the offer that caused it, and counters only happen for offers at
   or above the floor (a "too low" counter is at or above the deal price). The
   price **can** end between floor and deal: in the worked example (asking 490,
   deal 465, floor 440) offers 400 → 440 → 455 give 478 → 459 → **457**, which is
   below the deal price. So set the floor to the lowest price you are really happy
   to sell at; set the deal price to where you want to say yes at once.
3. **Secret prices.** Deal and floor are never shown to customers, other vendors or
   in the group chat. Only this vendor sees them, in this app.
4. **Editing prices.** Changing the three prices affects **future** rounds only. A
   price already given to a group never goes up. The asking price change applies
   to groups that start after the change.
5. **Quantity.** `quantity` = how many animals of this kind the vendor can sell.
   Winning a group **reserves** one; it is released if the group rejects the vendor,
   fails to pay, or is cancelled. When nothing is left, the offer is taken out of
   other groups that are still bargaining or voting, and is not picked for new
   groups.
6. **No chat, no names before the order.** The vendor is not in the group chat. Until
   an order exists the vendor sees only counts (shares, members, votes), not who the
   members are. The order shows names, phones and addresses.
7. **Pay-out.** Members pay into Dokan escrow. The vendor is paid (minus commission)
   when the order is marked delivered.

---

## 5. Screens

### 5.1 `MbApplicationStatus` (gate)
`startScreen()` calls `GET /application` (with `signOutOnAuthError: false`):
- `approved` → `MbMain`
- `pending` / `rejected` → this screen: status, `admin_notes`, and what the admin is
  checking. Onboarding itself happens on the admin/web side (or the customer app's
  existing "become a supplier" form, `POST /meat-buddy/supplier-applications`), not
  in this app. Same as Asli 100% and Hal Al Mushkila.
- `not_applied` → explain how to apply and the contact/web link.

### 5.2 `MbMain` + `MbHome`
Bottom tabs: **Home · Animals · Groups · Orders · Earnings**.
Home (from `GET /dashboard`):
- KPI tiles: live groups, groups won awaiting payment, orders to handle, pending payout.
- "Needs action" list: orders in `placed` (confirm them), orders with a slaughter
  date today.
- Recent group results ("Won Eid share · 457 OMR", "Lost Office lunch · voted
  Nizwa Livestock").

### 5.3 `MbOffers` (Animals) + `MbOfferForm`
List tabs: **Active · Hidden · Sold out**. Each card: photo, title, meat kg,
asking price, `deal`/`floor` in small grey text ("Deal 465 · Floor 440 · only you
see these"), available/quantity, "in 3 live groups".

Form fields:

| Field | Rule |
|---|---|
| Photo of the animal | required, 1 (max 5) |
| Title | required, e.g. "Dhofari Cow", ≤ 60 |
| Category | `cow` · `bull` · `camel` · `goat` · `sheep` |
| Live weight (kg) | required, > 0 |
| Meat (kg) | required, > 0, < live weight |
| Location | required, e.g. "Nizwa" |
| Description | optional, ≤ 500 |
| Asking price (OMR) | required, > 0 |
| Deal price (OMR) | required, ≤ asking |
| Floor price (OMR) | required, ≤ deal |
| Quantity | required, ≥ 1 |

Live preview under the prices: "Offers at or above the deal price are accepted at
once; your price never goes below the floor price", plus a small simulation: offers at −5%, −10%,
−15% of asking and what the server would answer (use the rules in §4; this is
local, no API call).

Rules: cannot delete an offer that is a winner in a `paying` group or in an
unfinished order (the API refuses with a message); hiding it removes it from new
groups and from groups still bargaining/voting.

### 5.4 `MbGroups` + `MbGroupDetail`
Tabs: **Live** (bargaining/voting) · **Won** (paying/ordered) · **Lost**.
Card: group title, shares and target kg, which of the vendor's animals, status
pill, the vendor's current price (asking struck through when lower), "rank 2 of
12 by price", rounds used, votes for the vendor / votes cast, deadline countdown.

Detail (`GET /groups/{id}`):
- Header: status, deadline, shares, target kg, members count.
- **Rounds timeline:** for each round, the group's offer and this vendor's
  automatic reply (Accepted / Counter / Too low / Accepted earlier) with the price.
- **Position:** rank by price among all candidates and the lowest price in the group
  (no competitor names).
- **Vote:** votes for this vendor / members, while voting.
- **Result:** won (final price, "waiting for N of M payments" while paying) / lost
  (the price that won) / rejected by the pilot.
- Read only: the vendor takes no action on a group.

### 5.5 `MbOrders` + `MbOrderDetail`
Tabs: **To handle** (`placed`, `confirmed`, `slaughtered`, `out_for_delivery`) ·
**Delivered** · **Cancelled**.

Detail:
- Order ref, animal, final price, payout box (gross, commission, net, status).
- **Members table:** name, phone (tap to call), shares, kg share
  (`meat_kg × shares / total_shares`), delivery address (tap for Maps).
- Timeline of status changes.
- Action button from `next_actions` (do not hard-code the order of steps):
  - `confirm` → "Confirm order"
  - `slaughtered` → "Mark slaughtered" (asks for the slaughter date, defaults to today)
  - `out_for_delivery` → "Out for delivery"
  - `delivered` → "Mark delivered" (confirm dialog)
  - `cancel` → "Cancel order" (reason required; strong warning: every member is
    refunded)

### 5.6 `MbEarnings`
Balance card like `ch_earnings.dart`: pending (in escrow, not yet delivered),
released, commission; list of recent payouts per order.

---

## 6. Models (JSON)

### SellerOffer
```json
{
  "id": 3,
  "animal_title": "Dhofari Cow",
  "category": "cow",
  "photo_url": "https://…",
  "photos": ["https://…"],
  "live_weight_kg": 300,
  "meat_kg": 150,
  "location": "Salalah",
  "description": "",
  "price_omr": 490.0,
  "deal_price": 465.0,
  "floor_price": 440.0,
  "quantity": 3,
  "reserved": 1,
  "available": 2,
  "status": "active",
  "live_groups": 3,
  "created_at": "2026-12-06T10:00:00Z"
}
```
`status`: `active` · `hidden` · `sold_out` (`available == 0`). `deal_price` and
`floor_price` appear **only** in these seller endpoints, for the owner.

### GroupDeal (list item)
```json
{
  "post_id": 104,
  "title": "Eid share, family of 7",
  "total_shares": 7,
  "members_count": 5,
  "target_meat_kg": 160,
  "status": "voting",
  "deadline": "2026-12-07T10:00:00Z",
  "offer": { "id": 3, "animal_title": "Dhofari Cow", "photo_url": "https://…", "meat_kg": 150 },
  "asking_price": 490.0,
  "my_price": 457.0,
  "accepted": false,
  "rank": 7,
  "candidates_count": 12,
  "lowest_price": 350.0,
  "rounds_used": 3,
  "bargain_rounds": 3,
  "my_votes": 1,
  "votes_cast": 4,
  "result": "pending",
  "final_price": null,
  "order_id": null
}
```
- `status` = the group's status (`bargaining`, `voting`, `paying`, `ordered`,
  `cancelled`).
- `rank` = 1 for the cheapest current price among the candidates.
- `result`: `pending` (bargaining/voting) · `won` (this vendor is the winner,
  paying or ordered) · `lost` (another vendor won) · `rejected` (this vendor won,
  then the pilot rejected it) · `removed` (the offer was hidden or sold out
  mid-bargaining) · `cancelled` (the group was cancelled).
- `paid_count` is added when `result == won` and `status == paying`.

### GroupDeal detail
The list item plus:
```json
{
  "rounds": [
    { "round": 1, "offer": 400.0, "reply": "too_low",   "price": 478.0, "at": "…" },
    { "round": 2, "offer": 440.0, "reply": "counter",   "price": 459.0, "at": "…" },
    { "round": 3, "offer": 455.0, "reply": "counter",   "price": 457.0, "at": "…" }
  ],
  "paid_count": null,
  "winner_price": 350.0
}
```
`reply`: `accepted` · `counter` · `too_low` · `unchanged`. `winner_price` is the
winning price when `result` is `lost` (no winner name).

### SellerOrder
```json
{
  "id": 88,
  "order_ref": "MB-104-7F3K",
  "post_id": 104,
  "post_title": "Eid share, family of 7",
  "offer": { "id": 3, "animal_title": "Dhofari Cow", "photo_url": "https://…", "meat_kg": 150 },
  "total_shares": 7,
  "final_price": 457.0,
  "status": "placed",
  "slaughter_date": null,
  "members": [
    { "name": "Yousuf B.", "phone": "+968…", "shares": 2, "meat_kg": 42.9,
      "amount_paid": 130.571, "address": "House 12, Al Khuwair, Muscat" }
  ],
  "payout": { "gross": 457.0, "commission": 22.85, "net": 434.15, "status": "held" },
  "timeline": [ { "status": "placed", "at": "…", "note": null } ],
  "next_actions": ["confirm", "cancel"],
  "created_at": "…"
}
```
Order `status`: `placed` → `confirmed` → `slaughtered` → `out_for_delivery` →
`delivered`; or `cancelled`. `payout.status`: `held` · `released` · `refunded`.

---

## 7. Endpoints (`/api/v2/seller/meat-buddy`)

| # | Method | Path | ⚡ | Purpose |
|---|---|---|---|---|
| 1 | GET | `/application` | | `{ status: not_applied \| pending \| approved \| rejected, admin_notes, submitted_at }` |
| 2 | GET | `/dashboard` | | KPIs: `active_offers`, `live_groups`, `won_awaiting_payment`, `orders_to_handle`, `pending_payout`, `released_total`, plus `recent_results` (GroupDeal[] max 5) |
| 3 | GET | `/offers?status=active\|hidden\|sold_out` | | SellerOffer[] (paginated) |
| 4 | GET | `/offers/{id}` | | SellerOffer |
| 5 | POST | `/offers` | ⚡ | Create (multipart: fields in §5.3 + `photos[]`). Returns SellerOffer |
| 6 | POST | `/offers/{id}` | ⚡ | Update (multipart, `_method=PUT`, partial). Returns SellerOffer |
| 7 | POST | `/offers/{id}/visibility` | ⚡ | `{ "active": true\|false }`. Returns SellerOffer |
| 8 | DELETE | `/offers/{id}` | ⚡ | Only if never used in an unfinished group/order; else 422 |
| 9 | GET | `/groups?tab=live\|won\|lost` | | GroupDeal[] (paginated, newest first) |
| 10 | GET | `/groups/{post_id}` | | GroupDeal detail (404 if this vendor was never a candidate) |
| 11 | GET | `/orders?tab=active\|delivered\|cancelled` | | SellerOrder[] |
| 12 | GET | `/orders/{id}` | | SellerOrder |
| 13 | POST | `/orders/{id}/status` | ⚡ | `{ "status": "confirmed" \| "slaughtered" \| "out_for_delivery" \| "delivered", "slaughter_date"?: "2026-12-10", "note"?: "…" }`. Only a value in `next_actions`. Returns SellerOrder |
| 14 | POST | `/orders/{id}/cancel` | ⚡ | `{ "reason": "…" }` (required). Refunds every member, the group becomes `cancelled`. Returns SellerOrder |
| 15 | GET | `/earnings` | | `{ pending, released, commission_total, recent: [ { order_id, order_ref, net, status, at } ] }` |
| 16 | POST | `/device` | | `{ device_token, device_type }` |
| 17 | DELETE | `/device` | | on sign-out |

### Validation (422 messages)
- Offer: `floor_price ≤ deal_price ≤ price_omr` → "Deal price must be at most the
  asking price." / "Floor price must be at most the deal price."; `meat_kg <
  live_weight_kg`; `quantity ≥ reserved` → "You have N animals reserved by groups."
- Delete: "This animal is in a group that has not finished. Hide it instead."
- Status: anything not in `next_actions` → "This order cannot move to that step now."
- `slaughter_date` not before the order date.

---

## 8. Push notifications

Send to the vendor's devices (register with `/device`). `data.type` and what the
app does:

| `data.type` | When | Extra data | Foreground | Tap opens |
|---|---|---|---|---|
| `meat_buddy_group` | an animal of this vendor became a candidate in a newly full group | `post_id` | refresh Groups | `MbGroupDetail` |
| `meat_buddy_won` | the vote chose this vendor | `post_id` | refresh Groups | `MbGroupDetail` |
| `meat_buddy_rejected` | the pilot rejected this vendor | `post_id` | refresh Groups | `MbGroupDetail` |
| `meat_buddy_order` | everyone paid, order placed | `order_id` | refresh Orders, Home | `MbOrderDetail` |
| `meat_buddy_order_cancelled` | the group was cancelled after winning (before the order) or an order was cancelled by admin | `post_id` / `order_id` | refresh | detail |
| `meat_buddy_payout` | payout released after delivery | `order_id` | refresh Earnings | `MbEarnings` |

Wire them in `lib/helpers/push_notification_service.dart` next to the
`cook_habibi_*` and `muskila_*` handlers (`_isMeatBuddy…` / `_openMeatBuddy…`).

The vendor gets **no** push per bargaining round (answers are automatic; up to 30
groups × 3 rounds would be noise). The Groups screen shows them.

---

## 9. Backend notes for this side

- Seller endpoints must check the token belongs to an approved Meat Buddy vendor and
  only return that vendor's offers, groups and orders.
- `GET /groups` reads the same posts and quotes as the customer API: a group appears
  for a vendor once one of their offers is a candidate.
- Changing `deal_price` / `floor_price` while groups are bargaining: the next round
  uses the new values; existing quotes never go up (the customer rules already
  enforce `min(price, current)`).
- Reservation (rule 5 in §4) must be in the same transaction as closing the vote.
  If the winner has nothing available when the vote closes, pick the next one by
  the same rules (§4.3 of the customer doc) and say so in a system message.
- Marking `delivered` releases the payout to the vendor's wallet (minus commission)
  and should set the customer post's `order_status` to `delivered`.
- Vendor cancelling an order: refund every member's payment, release the
  reservation, set the post `cancelled`, post a `system` message and push to members.
- Every status change of an order updates the customer post's `order_status`
  (see the customer doc, Post object), so members can follow delivery.

---

## 10. Open decisions

| # | Question | Suggestion |
|---|---|---|
| S1 | Do new animal offers need admin approval before groups can pick them? | No: approved vendors publish directly; the admin can hide an offer. |
| S2 | Commission on group deals | Same as the existing Meat Buddy commission. |
| S3 | When is the vendor paid? | When marked `delivered`; auto-release 48 h after `out_for_delivery` if no member complains. |
| S4 | Customer posts have no animal type. Without `target_meat_kg`, a group could get cows and goats mixed. | Treat customer posts as cattle (`cow`, `bull`) until the post form gets an animal type. |
| S5 | Can the vendor cancel an order? | Yes, with a reason, but count it on the vendor's record; admin can suspend repeat cancellers. |

---

## 11. Build checklist (seller app)

- [ ] `mb_api.dart`, `mb_models.dart`, `mb_repository.dart`, `mb_session.dart`, `mb_ui.dart`
- [ ] `ServiceChooser` card + `getStatus()`
- [ ] Application gate screen
- [ ] Home with KPIs and "needs action"
- [ ] Animals list (3 tabs), form with price rules, live bargaining preview
- [ ] Groups list (3 tabs) and detail with rounds timeline
- [ ] Orders list and detail driven by `next_actions`, call/maps per member, cancel with reason
- [ ] Earnings
- [ ] Push types in §8
- [ ] Never show deal/floor anywhere except this vendor's own offer screens
