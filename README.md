# e-Blood

**Connecting Donors. Saving Lives.**

e-Blood is a cross-platform Flutter app for blood donation and healthcare coordination in Nepal. It connects donors, hospitals, blood banks, NGOs and organizations on one platform, so patients can find blood quickly and donors can see the impact of what they give.

The app talks to the e-Blood Node.js backend over a REST API (see [API_DOCUMENTATION.md](API_DOCUMENTATION.md)).

**Platforms:** Android · iOS · Web · Linux

---

## Features

### Accounts and roles
- Multi-role registration: Donor, Hospital, Blood Bank, NGO, Organization and Business Partner
- Email verification and a 3-step OTP forgot-password flow
- Admin identity verification
- Cascading Nepal location selectors (Province → District → Municipality)

### For donors
- Dashboard with a donation eligibility countdown and a live availability switch
- Donation history and report submission
- Digital donor ID card
- Certificates: view, download and open PDFs
- Badges, achievements and monthly / all-time leaderboards
- Donor invitations and notifications
- Daily AI health tip

### Finding and requesting blood
- Live blood bank search with "Notify Me" stock alerts
- Create, filter, accept, reject and cancel blood requests, normal and emergency
- Emergency SOS blood requests
- Nearby donor radar and smart donor matching by distance and blood type
- Map explorer with clustered markers (flutter_map)

### Blood banks, hospitals, NGOs and organizations
- Blood bank inventory manager: add and reserve stock, low-stock and expiry alerts
- Hospital, NGO and organization dashboards
- Cold-chain transport: assign deliveries, update status (`ASSIGNED` → `DELIVERED`), push live GPS coordinates, log storage temperatures
- Donation camps and events: browse, join or leave, create and publish
- Certificate issuing, reissuing and revoking

### Rewards and partners
- Claim donor milestone rewards and promo codes
- Business partners can create offers and redeem codes

### AI assistant
- Multi-turn chat with starter questions
- English / Nepali language switcher
- Healthcare knowledge base with search, categories and article feedback

### Admin console
- System statistics
- Verification queues for Hospitals, Blood Banks, NGOs, Organizations and Businesses
- Email queue and delivery status
- Analytics: inventory, donor retention, request fulfilment, CSV and PDF export

---

## Tech stack

| Area | Packages |
|---|---|
| Framework | Flutter (Dart SDK `^3.13.2`) |
| State management | `provider` |
| Networking | `http`, `jwt_decoder` |
| Local storage | `shared_preferences` |
| Maps and location | `flutter_map`, `flutter_map_marker_cluster`, `latlong2`, `geolocator`, `geocoding` |
| UI | `dropdown_search`, `loading_animation_widget`, `cupertino_icons` |
| Files and i18n | `file_picker`, `intl` |

---

## Getting started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) with Dart `^3.13.2`
- Android Studio or Xcode (for Android / iOS builds)
- Chrome (for web)
- A running e-Blood backend, or use the hosted production API

### Install

```bash
git clone <your-repo-url>
cd <repo-folder>
flutter pub get
```

If the native platform folders are missing on your machine, generate them first:

```bash
flutter create --platforms=android,web,ios,linux .
flutter pub get
```

### Run

```bash
flutter run -d chrome     # Web
flutter run -d android    # Android
flutter run -d ios        # iOS (macOS + Xcode required)
flutter run -d linux      # Linux desktop
```

### Build

```bash
flutter build web
flutter build apk --release
flutter build appbundle --release
```

---

## Configuration

The API base URL is resolved in this order:

1. A runtime override set inside the app (Server Settings icon)
2. `--dart-define=API_BASE_URL=...`
3. Production URL, if `--dart-define=USE_PROD=true` is set or the app is a release build (unless `USE_LOCAL=true`)
4. Local development URL

| Environment | URL |
|---|---|
| Production | `https://backend-9x7p.onrender.com/api` |
| Local (Android emulator) | `http://10.0.2.2:3001/api` |
| Local (web, iOS simulator, desktop) | `http://localhost:3001/api` |

Examples:

```bash
# Point at your own backend
flutter run -d chrome --dart-define=API_BASE_URL=https://your-backend.example/api

# Use production while debugging
flutter run -d android --dart-define=USE_PROD=true
```

> The hosted production backend runs on Render and may take a short while to wake up on the first request. The request timeout is 45 seconds.

---

## Project structure

```
lib/
├── main.dart
├── config/          # App config, theme, Firebase options
├── models/          # Data models
├── services/        # API client, auth, locale, preferences, offline cache, FCM
├── theme/           # Theme and shared styled widgets
├── widgets/         # Reusable widgets (loaders, error views, animated logo)
└── screens/
    ├── onboarding/      ├── auth/           ├── dashboard/
    ├── donor/           ├── requests/       ├── availability/
    ├── blood_bank/      ├── hospital/       ├── ngo/
    ├── organization/    ├── business/       ├── camps/
    ├── transport/       ├── certificates/   ├── map/
    ├── notifications/   ├── ai/             ├── admin/
    └── shared/
assets/
└── images/          # Logo and image assets
```

---

## API

Base URL: `https://backend-9x7p.onrender.com/api`

- Authentication: `Authorization: Bearer <JWT_TOKEN>`
- Language: `Accept-Language: ne-NP` or `?lang=ne`
- Rate limits: 60 req/min for AI chat, 100 req/min for other endpoints

Full endpoint reference, including donor ID cards, gamification, SOS requests, smart matching, camps, admin analytics, the AI knowledge base and Bikram Sambat date conversion, is in [API_DOCUMENTATION.md](API_DOCUMENTATION.md).

---

## Testing

```bash
flutter test
flutter analyze
```

---

## Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/your-feature`
3. Commit your changes: `git commit -m "Add your feature"`
4. Push the branch: `git push origin feature/your-feature`
5. Open a pull request

---

## License

Add your license here (for example MIT) and include a `LICENSE` file in the repo root.
