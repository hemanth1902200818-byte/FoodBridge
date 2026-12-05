# FoodBridge — Hyper-Local Food Rescue & Accountable Relief Network

> **Save Food. Share Hope.**  
> A real-time, role-based food rescue and emergency ration coordination platform connecting surplus food donors, verified NGOs/community partners, volunteer riders, and administrators with end-to-end 2-OTP chain-of-custody accountability.

---

## Core Architecture & Dual Workflows

FoodBridge eliminates food waste and distribution leakage across two distinct operational tracks:

1. **Same-Day Fresh Cooked Food Rescue (Urgent Track)**
   - Live FSSAI-aligned safe consumption countdown windows (`< 2h` flagged as **URGENT PICKUP**).
   - Instant GPS geocoding, compressed photo verification, and live map radar alerts.

2. **Disaster & Emergency Food Reserve (FEFO Stock Track)**
   - Shelf-stable dry rations (rice, pulses, sealed packs) logged by NGO partners for flood/emergency readiness.
   - Local Community Need Points pinned on the live map so surplus routes directly to verified community demand without collecting recipient PII.

---

## 4-Role Workspace Ecosystem (With 1-Tap Role Switcher)

| Role | Primary Responsibilities |
| :--- | :--- |
| **Food Donor** | Post surplus cooked meals or packaged reserves in ~30 seconds with camera/gallery photo compression, GPS auto-fill, and safe-until timers. |
| **NGO / Community Partner** | Accept nearby rescues, pin Local Community Need Points with meal demand on the map, manage FEFO emergency reserves, and verify final delivery via OTP. |
| **Volunteer Rider** | Claim locked rescues (single-volunteer transaction lock prevents duplicate dispatch), verify pickup via Donor OTP, and deliver to community points. |
| **Super Admin** | Approve pending NGO/partner verifications and audit automatic quantity discrepancy flags. |

---

## 7-Stage 2-OTP Chain of Custody & Quantity Audit

Every rescue follows a verifiable state machine in Cloud Firestore:
1. **Available** — Donor publishes surplus listing with GPS coordinates.
2. **Accepted by Partner** — Verified NGO/community partner commits to distribution.
3. **Claimed by Volunteer** — Single-volunteer lock assigns pickup responsibility.
4. **Picked Up (Donor Pickup OTP)** — Rider verifies 4-digit Donor OTP at pickup.
5. **In Transit / Arrived** — Live custody tracking en route to distribution point.
6. **Delivered (Partner Delivery OTP)** — Partner confirms arrival with 4-digit Delivery OTP.
7. **Completed / Audit Flagged** — Automatic quantity reconciliation checks `Distributed + Remaining == Received`. Any unexplained shortfall automatically triggers an **Audit Flagged** status for Admin review.

---

## Key Technical Features

- **Authentication:** Firebase Auth with Google OAuth and real Mobile SMS OTP verification + role onboarding.
- **Interactive OpenStreetMap Rescue Radar:** Built with `flutter_map` and `latlong2`, featuring color-coded pins (Red = Urgent `< 2h`, Green = Active Food, Amber = Local Need Points), **Default Street / Satellite** layer toggle, `+`/`-` zoom controls, and exact GPS **My Location** tracking.
- **Shareable Verified Impact Card:** Exports a high-resolution PNG certificate (`screenshot` + `share_plus`) displaying meals saved, verified 2-OTP rescues, service hours, and $\text{CO}_2$ prevented.
- **Production Security:** Role-aware `firestore.rules` enforcing ownership and valid workflow state transitions.

---

## Tech Stack

- **Frontend:** Flutter (Material 3, custom `DepthCard` UI, Riverpod state management, `go_router`)
- **Backend & Auth:** Firebase Authentication, Cloud Firestore
- **Maps & Location:** `flutter_map`, `latlong2`, `geolocator`, `geocoding`
- **Media & Sharing:** `image_picker`, `flutter_image_compress`, `screenshot`, `share_plus`

---

## Local Setup & Running

1. **Install dependencies:**
   ```bash
   flutter pub get