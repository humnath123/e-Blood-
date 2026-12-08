# e-Blood Flutter Frontend (Android, Web, iOS, Linux)

Cross-platform Flutter client for the e-Blood Node.js backend API (`API.md`).

## Features Included
- **Auth & Multi-Role Registration**: Donor/Customer, Hospital, Blood Bank, NGO, Organization, Business Partner, plus 3-step Forgot Password OTP flow.
- **Nepal Locations**: Cascading Province -> District -> Municipality selectors via `/api/locations/*`.
- **Donor Dashboard**: Eligibility countdown, live donation availability switch, daily AI tip, donation history, hospital/blood bank donation confirmation & report submission, notifications.
- **Blood Availability & Inventory**: Live blood bank search, "Notify Me" alert subscription, blood bank stock add/reserve manager, low-stock & expiry alerts.
- **Blood Requests & Donor Matching**: Create/filter normal and emergency requests, accept/reject/cancel, nearby donor radar.
- **Donation Camps & Events**: Browse upcoming camps, join/leave, create and publish events.
- **Cold-Chain Transport**: Assign deliveries, update status (`ASSIGNED` -> `DELIVERED`), push live GPS coordinates, log storage temperatures.
- **Certificates**: List issued certificates, download/open PDFs, issue, reissue, and revoke.
- **Rewards & Business Offers**: Claim donor milestone rewards, view promo codes, create business offers, redeem codes.
- **eBlood AI Assistant**: Starter questions, multi-turn chat, English/Nepali language switcher.
- **Admin Governance Console**: System stats, pending verification queues (Hospitals, Blood Banks, NGOs, Organizations, Businesses), email queue/delivery status.

## Running on All 4 Platforms
First bootstrap native platform folders if they do not exist on your machine:
```bash
cd flutter_app
flutter create --platforms=android,web,ios,linux .
flutter pub get
```

Then run on your target platform (override backend URL optionally via `--dart-define=API_BASE_URL=...` or change it inside the app via the Server Settings icon):
- **Web**: `flutter run -d chrome` (or `flutter build web`)
- **Android**: `flutter run -d android` (`10.0.2.2:3000` is preconfigured for Android Emulator local dev)
- **iOS** (macOS + Xcode): `flutter run -d ios`
- **Linux Desktop**: `flutter run -d linux`
