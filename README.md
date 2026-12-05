# e-Blood

**Connecting Donors. Saving Lives.**

e-Blood is a blood donation and healthcare coordination platform for Nepal. It connects donors, hospitals, blood banks, NGOs and organizations, so patients can find blood quickly and donors can see the impact of what they give.

The platform has two parts: a cross-platform Flutter app (Android, iOS, Web, Linux) and a Node.js REST API backend.

---

## Repository layout

This repository keeps each part of the project on its own branch.

| Branch | Contents | Start here |
|---|---|---|
| [`main`](../../tree/main) | Project overview (this file) | You are here |
| [`frontend`](../../tree/frontend) | Flutter app for Android, iOS, Web and Linux | README on the `frontend` branch |
| [`backend`](../../tree/backend) | Node.js REST API | README on the `backend` branch |

---

## How it fits together

```
┌──────────────────────┐        HTTPS / JSON         ┌────────────────────┐
│   Flutter app        │  ───────────────────────▶   │   Node.js API      │
│   (frontend branch)  │  ◀───────────────────────   │   (backend branch) │
│   Android · iOS ·    │     JWT bearer auth         │                    │
│   Web · Linux        │                             │                    │
└──────────────────────┘                             └────────────────────┘
```

The app authenticates with JWT bearer tokens and talks to the API for everything: requests, inventory, donor matching, certificates, notifications and the AI assistant.

---

## What the platform does

**For donors**
- Eligibility countdown and a live availability switch
- Donation history, certificates and a digital donor ID card
- Badges, achievements and leaderboards
- Nearby blood requests, camps and invitations

**For patients and hospitals**
- Normal and emergency (SOS) blood requests
- Live blood bank search with stock alerts
- Smart donor matching by distance and blood type
- Request tracking from creation to fulfilment

**For blood banks, NGOs and organizations**
- Inventory management with low-stock and expiry alerts
- Donation camps and events
- Cold-chain delivery tracking with live GPS and temperature logs
- Certificate issuing and revoking

**For admins**
- Verification queues for hospitals, blood banks, NGOs, organizations and businesses
- Platform analytics: inventory, donor retention, request fulfilment, CSV and PDF export

**For everyone**
- AI assistant and healthcare knowledge base
- English and Nepali language support, with Bikram Sambat date conversion
- Nepal location selectors (Province → District → Municipality)

---

## Quick start

1. Run the backend, or use the hosted API: `https://backend-9x7p.onrender.com/api`
2. Switch to the `frontend` branch and follow its README to run the app:

```bash
git clone <your-repo-url>
cd <repo-folder>
git checkout frontend
flutter pub get
flutter run -d chrome
```

To run your own backend, switch to the `backend` branch and follow its README.

---

## API

The REST API uses JWT bearer authentication and returns a consistent JSON response shape. The full endpoint reference lives with the code on the `frontend` branch in `API_DOCUMENTATION.md`.

---

## Contributing

1. Fork the repository
2. Create a feature branch from the branch you are changing (`frontend` or `backend`): `git checkout -b feature/your-feature`
3. Commit your changes: `git commit -m "Add your feature"`
4. Push the branch and open a pull request against the same base branch

---

## License

Add your license here (for example MIT) and include a `LICENSE` file in the repo root.
