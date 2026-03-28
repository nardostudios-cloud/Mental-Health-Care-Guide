# App Store Final Review — Mental Health Care Guide

**Review date:** March 10, 2025  
**App:** TreatmentOptionsApp (Mental Health Care Guide)  
**Version:** 1.5 (MARKETING_VERSION = 1.5, CURRENT_PROJECT_VERSION = 1)

---

## Fixes applied in code (done)

| Item | Status |
|------|--------|
| **DEMO_MODE_ENABLED** | Set to `false` so production build does not use demo behavior. |
| **emergencyTestMode** default | Set to `false`. Crisis buttons (988, 911) now dial real numbers by default. Users who previously had test mode on will keep that preference via `@AppStorage` until they change it. |
| **Terms of Service — Effective Date** | Updated from `[Insert Date]` to **March 10, 2025**. |

---

## App Store Connect checklist (you must do)

- [ ] **Support URL** — Required. Use a live URL (e.g. `https://mindrelief.app/support`) or a page with contact info (e.g. info@mindrelief.app).
- [ ] **Privacy Policy URL** — Strongly recommended even though the app does not collect data. Use e.g. `https://mindrelief.app/privacy` and state “no data collection.”
- [ ] **Screenshots** — Upload for all required device sizes (e.g. 6.7", 6.5", 5.5" per current App Store requirements).
- [ ] **App icon** — Confirm `bluemind.png` is 1024×1024, no transparency, and matches what you upload in App Store Connect.
- [ ] **Age rating** — Complete the questionnaire in App Store Connect (4+ or 12+ as in `AppStoreSubmission.md`).
- [ ] **Copyright** — Set in App Store Connect, e.g. `© 2025 MindRelief Studios, LLC. All rights reserved.`
- [ ] **Bundle ID** — Current: `bruce.TreatmentOptionsApp`. If publishing as MindRelief Studios, consider a production ID (e.g. `com.mindrelief.mentalhealthcareguide`) and use it for the first release; changing it later means a new app listing.

---

## Optional but recommended

- **App Review notes** — In “Notes for the reviewer,” mention: educational only, no medical advice, no data collection, no accounts or IAP; crisis resources dial 988 and 911; contact: info@mindrelief.app.
- **Test account** — Not required (no login). If asked, state “No login required; all content is available immediately.”

---

## Project / build notes

- **Display name:** “Mental Health Care Guide” (INFOPLIST_KEY_CFBundleDisplayName) — matches store name.
- **Deployment target:** iOS 17.0 — acceptable for current App Store.
- **Device family:** iPhone and iPad (1,2).

---

## Summary

Code changes needed for submission are in place: production mode is on, crisis numbers default to real 988/911, and the Terms effective date is set. Before you submit, complete the App Store Connect checklist above (URLs, screenshots, icon, age rating, copyright) and optionally add reviewer notes.

Use **AppStoreSubmission.md** for copy-paste text (name, subtitle, description, keywords, category, etc.) when filling out the App Store Connect listing.
