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
| `test` | Booking rules, sample data and screen tests |

Both designs read and write through `ParcelRepository`. `FirestoreRepository` is
the real database and `DemoRepository` is the sample data.

## Built with

Flutter, Dart and Firebase (Cloud Firestore and Storage).
The Atkinson Hyperlegible Next and Roboto fonts are included under the SIL Open
Font License.
