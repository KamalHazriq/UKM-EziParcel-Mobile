# UKM EziParcel mobile

A Final Year Project about campus parcel management. Staff record parcels, set
counter hours and post announcements on a website. Students use this app to
**track their parcels and book a collection time without logging in**.

**Try it in a browser:** https://kamalhazriq.github.io/UKM-EziParcel-Mobile/

The link opens on sample parcels, so nothing you do there touches the real
counter. On a computer it also shows a small staff panel, so you can play both
sides of the counter.

![Home, booking, booked parcel, and the original design](docs/phone.png)

![Desktop demo with the staff panel](docs/desktop.png)

- Staff website: https://kamalhazriq.github.io/UKM-EziParcel-Web/
- Video demo of the original version: https://youtu.be/ov0ujFm-8zQ?si=xZSnP98nCQhCNwIc

## What it does

- **Track a parcel** by tracking number, and keep your parcels on the home page.
- **Watch a number** that has not arrived yet. It turns yellow once staff record it.
- **Book a collection time**, then change or cancel it from the same phone.
- **Send someone else** to collect, with their name on the booking.
- **Show the parcel ID full screen** at the counter.
- **See counter hours** and which times are quiet today.
- **Read announcements**, with a badge for new ones.
- Bahasa Melayu and English, light and dark.

## Settings worth knowing

| Setting | What it changes |
| --- | --- |
| Rekaan (Design) | **Baharu** is the new design. **Asal** is the original FYP 2024 design, with the same data behind it. |
| Data | **Contoh** uses sample parcels kept on the device. **Sebenar** uses the Firebase database shared with the staff website. |

The browser version starts on sample data. The phone app starts on the real data.

## Run it

Needs Flutter 3.50.4 or newer.

```bash
flutter pub get
```

```bash
flutter run
```

Add `-d chrome` to run it in a browser. To check a change:

```bash
flutter analyze
```

```bash
flutter test
```

## Security rules

`firebase/firestore.rules` and `firebase/storage.rules` cover this app and the
staff website together. A Firebase project has one set of rules, so publish
these and not another copy.

| Who | Can do |
| --- | --- |
| Anyone | See counter hours, slots and announcements |
| Anyone with a tracking number | See that parcel and its booking |
| A phone that booked | Change or cancel its own booking |
| Staff | Everything on the staff website |
| Nobody, except in the console | Change the staff list |

Publish them in this order, in the
[Firebase console](https://console.firebase.google.com/):

1. Put this version of the app online first. Earlier versions cannot book once
   the rules are on.
2. **Authentication → Sign-in method**: turn on **Anonymous**. Students still
   never see a login. It lets the rules tell which phone made a booking.
   Do the remaining steps after the counter closes. A booking made earlier that
   day has no owner on record, so only staff could cancel it.
3. **Firestore → `staf`**: each staff member needs a document whose **ID is
   their account's User UID** (from Authentication → Users), with the same
   `emel`, `nama` and `staf_id` as their existing one. Without it, they are
   locked out of the staff website.
4. **Firestore → Rules**: note the time, replace everything with
   `firestore.rules`, and publish.
5. **Storage → Rules**: replace everything with `storage.rules`, and publish.
   Allow it if the console asks to let Storage read Firestore.
6. Open the staff website, log in and wait a few seconds. With the counter
   closed, it clears the day's bookings, including those made before the rules.
   A parcel that still says **Sila Ambil** can be set back by editing it there.
7. The next day, once the hours are posted, book and cancel once in the app.

To undo, open the history on the same Rules page and publish the earlier one.

A tracking number works like a password: the app tells the database which
numbers it looked up (`carian`), and the rules only show those parcels. So the
list of names cannot be downloaded, but anyone who has someone's tracking number
can see and book that parcel, as at the counter.

To test the rules with the real booking code (needs Node, Java 21 and Chrome):

```bash
TZ=Asia/Kuala_Lumpur npx firebase-tools@14 emulators:exec --project demo-eziparcel --only auth,firestore "flutter test --platform chrome test/firestore_repository_test.dart"
```

## Put it online

`.github/workflows/app.yml` checks every pull request. On `main` it also
publishes the browser version to GitHub Pages. This needs one setting, once:
**Settings → Pages → Source → GitHub Actions**.

Each run also builds an Android app. Open the run on the Actions tab and
download `ukm-eziparcel-apk`.

## How the code is laid out

| Folder | What is in it |
| --- | --- |
| `lib/core` | Parcels, bookings, counter hours, wording, and the two data sources |
| `lib/ui` | The new design |
| `lib/classic` | The original design |
| `firebase` | Security rules for the shared database and photos |
| `test` | Booking, security rules, sample data and screen tests |

Both designs read and write through `ParcelRepository`. `FirestoreRepository` is
the real database and `DemoRepository` is the sample data.

## Design rules

Set in `lib/ui/theme.dart` and used by every screen of the new design.

| Rule | Value |
| --- | --- |
| Text sizes | 14, 17, 20, 28, 40, 56 and 112. From 14 to 20 to 28 and so on, each step is √2 larger, the ratio between A5 and A4 paper |
| Weights | 400 to read, 600 to act on, 800 to find |
| Spacing | Steps of 4. Related things sit closer than unrelated ones |
| Controls | 56 high for fields, switches and main buttons, 48 for the rest. Nothing you tap is smaller |
| Contrast | Text at least 4.5 to 1 (3 to 1 when large), outlines of controls at least 3 to 1 |
| Keyboard | A solid ring shows where you are |

`test/design_test.dart` opens every screen in light and dark and fails when text
is off the scale or too faint, or something you tap is too small.

## Built with

Flutter, Dart and Firebase (Cloud Firestore, Storage and Authentication).
The Atkinson Hyperlegible Next and Roboto fonts are included under the SIL Open
Font License.
