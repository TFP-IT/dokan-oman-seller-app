# Meat Buddy seller app: what to change for the "vote first" flow

**For:** the seller app developer · **Repo:** `dokan-seller-app`, code in `lib/meat_buddy/`
**Backend:** the endpoints in section 3 are on `development` in `dokan-oman-web` (run `php artisan migrate`).
**Customer app:** done on its side.

Where this file and `MEAT_BUDDY_SELLER_BACKEND_API.md` disagree, this file is right.

**Why it blocks the release:** the server no longer bargains for the vendor. Until this
update ships, a vendor cannot answer a group, so no deal below the listed price is
possible, and a vendor who stays silent for 24 hours is removed from the group.

## 1. The new flow

| Step | Group `status` | What happens | Vendor |
|---|---|---|---|
| 1 | `voting` | The group is full. Members vote on vendors at their listed prices. | waits |
| 2 | `bargaining` | One vendor won the vote and is now in the group's chat. The group leader (the "pilot") sends offers. | **chats** |
| 3 | `bargaining` | The pilot sends a **final offer**. | **accepts or declines** |
| 4 | `paying` | The vendor accepted. Members pay. | waits |
| 5 | `ordered` | Everyone paid. | handles the order, as today |

- **Declined:** the pilot can talk on and send another final offer, or remove the vendor.
  A removed vendor is out of that group for good, and the group votes again.
- **Listed price:** a final offer equal to the vendor's price is a deal at once, with no
  accept step. The group then goes straight to `paying`.
- **24 hours:** each offer, and each message from the pilot or the vendor, restarts the
  `deadline`. If it passes and the pilot spoke last, the vendor is removed (if no other
  vendor is left, the group is cancelled). If the vendor spoke last, or nobody spoke,
  the group is cancelled.
- The pilot can still remove the vendor while members are paying. Payers are refunded.

## 2. Checklist

| # | Task | File |
|---|---|---|
| 1 | Read the three new group fields | `mb_models.dart` |
| 2 | Add the message model and four calls | `mb_models.dart`, `mb_repository.dart` |
| 3 | Build the chat screen with Accept / Decline | new `screens/mb_group_chat.dart` |
| 4 | Show "The group chose you" and open the chat | `screens/mb_groups.dart` |
| 5 | Show groups waiting for an answer on Home | `screens/mb_home.dart` |
| 6 | Remove deal price, floor price and rounds | `screens/mb_offer_form.dart`, `screens/mb_offers.dart`, `screens/mb_groups.dart` |
| 7 | Update demo data and tests | `mb_demo.dart`, `test/meat_buddy_test.dart` |
| 8 | Add breed, age, gender, feed, health and a video to the animal form (section 6) | `screens/mb_offer_form.dart`, `mb_models.dart`, `mb_repository.dart`, `mb_api.dart` |

## 3. API

Base `{BASE_URL}/seller/meat-buddy`, same headers as today. `{id}` is the group `id` from
`GET /groups`, **not** `post_id`.

### 3.1 New fields in the group object

In `/groups`, `/groups/{id}` and the dashboard's `recent_results`:

```json
{ "is_chosen": true, "final_offer": 400, "final_offer_status": "pending" }
```

| Field | Meaning |
|---|---|
| `is_chosen` | the group chose this animal |
| `final_offer` | the pilot's last final offer, or `null` |
| `final_offer_status` | `null` (none yet) · `pending` (answer it) · `accepted` · `declined` |

**`result` stays `pending` while bargaining**, so a chosen group is in the **Live** tab. It
becomes `won` when the final offer is accepted. Use `is_chosen`, not `result`, to decide
whether to show the chat.

`rounds` is now always empty for new groups. Ignore `rounds`, `rounds_used` and `bargain_rounds`.

### 3.2 Endpoints

| Method | Path | Body | `data` in the answer |
|---|---|---|---|
| GET | `/groups/{id}/messages?after_id=` | | list of messages, oldest first |
| POST | `/groups/{id}/messages` | `{ "text": "I can do 400" }` (1 to 500 characters) | the new message |
| POST | `/groups/{id}/final-offer/accept` | `{ "amount": 400 }` | the group, now `paying` |
| POST | `/groups/{id}/final-offer/decline` | `{ "amount": 400 }` | the group |

Send an `Idempotency-Key` with the three POSTs, through `MbIdempotency` as in `mb_order_detail.dart`.

`amount` is the final offer **shown on screen**. If the pilot changed it meanwhile, the
server answers 422 with the new amount, so a vendor never accepts a price they did not see.

| Code | When | What the app does |
|---|---|---|
| 403 | the group has not chosen this animal, or the vendor was removed | stop polling, show `message`, close the input |
| 404 | not this vendor's group | show `message` |
| 422 | nothing to answer, the amount changed, or empty text | show `message`, reload the group |

### 3.3 Message

```json
{
  "id": 5531,
  "type": "final_offer",
  "name": "Yousuf B.",
  "is_me": false,
  "text": "Final offer: 400 OMR",
  "amount": 400,
  "created_at": "2026-12-08T10:05:00Z"
}
```

| `type` | What it is | Show as |
|---|---|---|
| `winner` | the group chose this vendor; always the first message | centred note |
| `text` | a member or the pilot wrote | left bubble with `name` |
| `vendor` | this vendor wrote, or declined an offer (`is_me: true`) | right bubble |
| `offer` | the pilot's offer, to talk about | highlighted left bubble, big `amount` |
| `final_offer` | the pilot's final offer | highlighted left bubble, big `amount` |
| `deal` | the price is agreed | green card |
| `system`, and any type you do not know | event (someone paid, left, …) | centred note |

The vendor sees the chat only from the `winner` message on. The server handles that.

## 4. The work

### Task 1 and 2: models and repository

In `MbGroup`:

```dart
final bool isChosen;
final double? finalOffer;

/// "" | pending | accepted | declined
final String finalOfferStatus;

// in fromJson
isChosen = mbBool(j["is_chosen"]),
finalOffer = mbNum(j["final_offer"]),
finalOfferStatus = mbStr(j["final_offer_status"]),

bool get isBargaining => isChosen && status == "bargaining";
bool get mustAnswer => isBargaining && finalOfferStatus == "pending";
bool get canChat =>
    isChosen && const ["bargaining", "paying", "ordered"].contains(status);
```

New model:

```dart
class MbChatMessage {
  final int id;
  final String type;
  final String name;
  final bool isMe;
  final String text;
  final double? amount;
  final DateTime? createdAt;

  MbChatMessage.fromJson(Map<String, dynamic> j)
      : id = mbInt(j["id"]),
        type = mbStr(j["type"]),
        name = mbStr(j["name"]),
        isMe = mbBool(j["is_me"]),
        text = mbStr(j["text"]),
        amount = mbNum(j["amount"]),
        createdAt = mbDate(j["created_at"]);
}
```

In `MbRepository`:

```dart
static Future<List<MbChatMessage>> groupMessages(int id, {int afterId = 0}) async =>
    mbListOf(
        (await MbApi.get("groups/$id/messages",
            query: {"after_id": "$afterId"}))["data"],
        MbChatMessage.fromJson);

static Future<void> sendGroupMessage(int id, String text, String key) =>
    MbApi.post("groups/$id/messages", body: {"text": text}, key: key);

static Future<void> answerFinalOffer(
        int id, double amount, bool accept, String key) =>
    MbApi.post("groups/$id/final-offer/${accept ? "accept" : "decline"}",
        body: {"amount": amount}, key: key);
```

### Task 3: chat screen (`MbGroupChatScreen(groupId)`)

```
┌──────────────────────────────────┐
│ ‹  Eid share, family of 7        │
├──────────────────────────────────┤
│ Dhofari Cow · your price 420 OMR │
│ 19 hours left                    │
├──────────────────────────────────┤
│     The group chose you …        │
│ Yousuf B.                        │
│ [ Offer  380 OMR ]               │
│                  [ I can do 400 ]│
│ [ Final offer  400 OMR ]         │
├──────────────────────────────────┤
│ Final offer: 400 OMR             │  only when mustAnswer
│ [ Decline ]        [ Accept ]    │
├──────────────────────────────────┤
│ Write a message…              ➤  │
└──────────────────────────────────┘
```

- Load the group and its messages. Every 6 seconds load the group again and the messages
  with `after_id` = the last id. Add each message once by `id`. Stop the timer in `dispose`.
- Do not use `MbLoader` for the polling: it shows a toast on every failed reload. Stay
  quiet when a poll fails and keep what is on screen.
- **Accept** asks first with `mbConfirm`: "Sell for 400 OMR? The group can pay right away
  and you cannot change the price." **Decline** asks too: "Decline 400 OMR? The group
  may choose another vendor."
- Send the amount that was on the button when it was tapped, not one a poll changed later.
- After any answer, and after a failure, reload the group and raise `mbRefreshTick`.
- Disable the buttons while a request runs.
- When `canChat` turns false (removed or cancelled), hide the input and the buttons and
  show "You are no longer in this group."

### Task 4: groups (`mb_groups.dart`)

- `mbGroupState`: for a `pending` result, in this order:

  | If | Label | Tone |
  |---|---|---|
  | `mustAnswer` | Answer the final offer | `MbTone.bad` |
  | `isBargaining` | The group chose you | `MbTone.good` |
  | otherwise | Voting | `MbTone.info` |

- `MbGroupCard`: remove "Round x of y". Hide "Price rank" when `isChosen`. With
  `mustAnswer`, add "Final offer 400 OMR".
- `MbGroupDetailScreen`: when `canChat`, put an `MbButton` "Open chat" at the top.
- Remove the "Bargaining" card, `_reply` and `MbRound`.
- `_explain` texts:

  | Case | Text |
  |---|---|
  | `mustAnswer` | The group sent a final offer. Accept or decline it in the chat. |
  | `isBargaining` | The group chose you. Agree on a price in the chat. Reply within 24 hours or you may be removed. |
  | `voting` | Members are voting on the vendors. |
  | `won` and `paying` | You agreed on a price. The order starts when everyone has paid. |
  | `rejected` | The group chose you but did not agree on a price, so it moved on to another vendor. |

- Fix the "Read only: the server bargains for the vendor" comment on `MbGroupsScreen`.

### Task 5: Home (`mb_home.dart`)

The dashboard has no count for this. Load `MbRepository.groups("live", 1)` as well, and
show the groups with `isBargaining` above "Orders to handle", under "Groups talking to
you", with `mustAnswer` first. If that call fails, show Home without the section.

**The server does not send Meat Buddy push notifications yet**, so Home and the Groups tab
are the only places a vendor learns they were chosen.

### Task 6: remove deal price and floor price

They no longer do anything, and the form promises "Dokan answers for you, day and night".

- `mb_offer_form.dart`: remove both fields, the intro text and `_preview()`. The server
  still **requires** both values, so send the asking price for each:

  ```dart
  "price_omr": _price.text.trim(),
  "deal_price": _price.text.trim(),
  "floor_price": _price.text.trim(),
  ```

- New intro text: "Groups vote on this price. If a group chooses you, its leader may
  bargain with you in the chat. You decide the final price."
- The live group note: "A new price counts only for groups that fill up from now on."
- `mb_offers.dart`: remove the "Deal …, floor … (only you see these)" line.
- Remove `mbAnswerOffer` and its tests.

### Task 7: demo data and tests

- `mb_demo.dart`: add `is_chosen`, `final_offer` and `final_offer_status` to `group(...)`,
  make one group `bargaining` with a pending final offer, and answer the four new paths.
  The `groups` case now returns the group for any path with an id, so check `path.last` first.
- Run with `flutter run --dart-define=MB_DEMO=true`.
- Update `test/meat_buddy_test.dart` for the new fields.

## 5. Test against the real backend

You need two customer accounts and two approved vendors, each with one animal.

1. Fill a group. Both vendors see it in Live as "Voting", with no chat.
2. Vote for vendor A. A sees "The group chose you" and can open the chat. B sees "Lost".
3. A cannot see what members wrote before the vote closed.
4. The pilot sends an offer. A sees it within 6 seconds, replies, and the customer app shows the reply.
5. The pilot sends final offer 400. A sees Accept / Decline.
6. The pilot changes it to 390 just before A taps Accept: A gets an error and then sees 390.
7. A accepts: the group moves to Won, "being paid".
8. In another group A declines and the pilot removes A. A's open chat closes its input, and the group moves to Lost.
9. Tap Accept twice quickly, or with bad internet: only one deal.
10. Add and edit an animal without the deal and floor fields: it saves.

## 6. Task 8: more animal details and a video

Customers open an animal's page before voting. It shows these when the vendor filled them in.

**Backend:** done in `dokan-oman-web`. It must be deployed before you test this. No migration is needed for it.

`POST /offers` and `POST /offers/{id}` (multipart, as today) also accept the following. All are optional:

| Field | Rule | Form input |
|---|---|---|
| `breed` | up to 100 characters | text, e.g. "Dhofari" |
| `age_months` | whole number, 1 to 600 | number, "Age (months)" |
| `gender` | `male` or `female` | dropdown: Not set, Male, Female |
| `feeding_type` | up to 100 characters | text, e.g. "Grass-fed" |
| `health_status` | up to 255 characters | text, e.g. "Vet checked, vaccinated" |
| `video` | one **file**: MP4, MOV, WebM or 3GP, up to 50 MB | video picker |
| `remove_video` | `1` removes the saved video | remove button |

- A field you **do not send** keeps its saved value. A field sent **empty** is cleared. So
  always send the five text fields, and send `video` or `remove_video` only when the vendor
  changed the video. A new `video` replaces the old one.
- The offer object returns the same five fields and `video_url`. Each is `null` when not set.
- Errors come as 422 with `errors.<field>`, like the other fields.

What to change:

- `mb_models.dart`, `MbOffer`: add `breed`, `ageMonths`, `gender`, `feedingType`, `healthStatus`, `videoUrl`.
- `mb_repository.dart`, `saveOffer`: add `String? newVideo` and `bool removeVideo`. Put
  `"video": newVideo` in `files` and `"remove_video": "1"` in `fields`.
- `mb_offer_form.dart`: add an "Animal details (optional)" section. Pick the video with
  `ImagePicker().pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 1))`.
  `maxDuration` does not limit gallery videos, so check the file size yourself and refuse
  more than 50 MB before uploading. Include the video in the `MbIdempotency` request string.
- `mb_api.dart`, `multipart`: the timeout is 90 seconds, too short for a video on mobile
  data. Use 5 minutes when there is a video.

Test: save an animal with everything filled in, and check its page in the customer app.
Edit only the price: the details and video stay. Clear the breed and remove the video: both go.
