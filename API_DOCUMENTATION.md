# eBlood API Documentation (v2.0)

**Base URL**: `https://backend-9x7p.onrender.com/api` (Configurable via `API_BASE_URL` or Server Settings)  
**Authentication**: `Authorization: Bearer <JWT_TOKEN>`  
**Headers**: `Content-Type: application/json`, `Accept: application/json`, `Accept-Language: ne-NP` or `?lang=ne`  
**Rate Limits**: 60 req/min for AI chat, 100 req/min for general endpoints  

---

## Response Format
```json
{
  "status": "success",
  "code": 200,
  "data": { ... },
  "message": "Operation completed successfully"
}
```

## Error Response Format
```json
{
  "status": "error",
  "code": 400,
  "message": "Validation failed",
  "details": [
    { "field": "licence_number", "msg": "Licence number is required" }
  ]
}
```

---

## 1. Digital Donor ID Card
- `GET /api/donor/id-card/:userId` — Get digital donor ID card JSON metadata.
- `GET /api/donor/id-card/:userId/download` — Download printable digital donor ID card PDF/PNG.
- `GET /api/donor/verify/:donorId` — Verify donor authenticity by donor ID.

## 2. Public Certificate Verification
- `GET /api/certificates/verify/:code` — Public QR code verification endpoint for issued certificates.

## 3. Donor Eligibility Countdown
- `GET /api/donor/eligibility/:userId` — Returns days remaining until next eligible donation date, health screening history, and vitals checklist.

## 4. Gamification & Rewards
- `GET /api/badges` — List all available donor achievement badges.
- `GET /api/badges/earned` — List badges earned by the authenticated user.
- `GET /api/leaderboard/monthly` — Monthly donor leaderboard rankings.
- `GET /api/leaderboard/all-time` — All-time donor leaderboard rankings.
- `GET /api/achievements` — Donor milestones and unlockable rewards.

## 5. Donation History & Timeline
- `GET /api/donations` — Enhanced donation history grouped by timeline with attached certificate IDs.

## 6. Emergency SOS Blood Request
- `POST /api/blood-requests/sos` — Trigger high-priority emergency SOS blood request.
- `GET /api/blood-requests/sos/active` — List active emergency SOS blood requests.

## 7. Smart Donor Matching
- `GET /api/donor-matching/smart?bloodGroup=O+&lat=27.7172&lng=85.3240` — Ranked donor compatibility list using distance and blood type matrix.
- `POST /api/donor-matching/notify-matched` — Auto-notify compatible donors near a emergency request.

## 8. Live Blood Request Tracking
- `GET /api/blood-requests/:id/timeline` — Detailed event log for a blood request pipeline.
- `GET /api/blood-requests/:id/stream` — SSE (Server-Sent Events) live status updates.

## 9. Smart Notification Escalation
- `POST /api/notifications/escalate` — Trigger multi-channel (Push -> Email -> SMS) notification escalation.
- `GET /api/notifications/status/:requestId` — Query escalation dispatch status for a request.
- `POST /api/notifications/preferences` — Save notification channels and alert thresholds.
- `POST /api/notifications/send` — Send targeted push/email notification.

## 10. Enhanced Camp Finder
- `GET /api/camps` — Browse upcoming donation camps.
- `GET /api/camps/calendar` — Camp events calendar dataset.
- `GET /api/camps/geojson` — Mapbox/Leaflet/FlutterMap GeoJSON FeatureCollection of donation camps.
- `POST /api/camps/:id/register` — Register to participate in a donation camp.
- `GET /api/camps/:id/report` — Camp post-event summary metrics.
- `GET /api/camps/:id/report/pdf` — Download camp summary PDF report.

## 11. Admin Analytics
- `GET /api/admin/analytics/overview` — High-level platform KPIs.
- `GET /api/admin/analytics/blood-inventory` — System-wide blood stock distribution.
- `GET /api/admin/analytics/donor-retention` — Donor retention & repeat donation cohort analysis.
- `GET /api/admin/analytics/request-fulfillment` — Emergency request fulfillment rate & average response time.
- `GET /api/admin/analytics/export/csv` — Export platform analytics as CSV dataset.
- `GET /api/admin/analytics/export/pdf` — Export platform analytics as PDF report.

## 12. AI Knowledge Base
- `GET /api/ai/knowledge/categories` — Browse healthcare AI knowledge categories.
- `GET /api/ai/knowledge/search?q=donation+eligibility` — Search medical AI knowledge base.
- `GET /api/ai/knowledge/category/:name` — Fetch articles under a category.
- `GET /api/ai/knowledge/article/:id` — Read full AI knowledge article.
- `POST /api/ai/knowledge/article/:id/feedback` — Submit article helpfulness feedback.

## 13. Localization & Bikram Sambat (BS) Conversion
- `GET /api/localization/translations?lang=ne` — Fetch full i18n key-value translations dictionary.
- `GET /api/localization/date-format` — Get locale date formatting options.
- `GET /api/localization/convert?date=2080-11-20&direction=BS_TO_AD` — Convert Bikram Sambat (BS) ↔ Gregorian (AD) dates.
- `POST /api/localization/preferences` — Save preferred locale language and date format.
