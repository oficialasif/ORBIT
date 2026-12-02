# Orbit — Bilingual C2C Social Marketplace

**Orbit** is a bilingual (English & বাংলা) mobile and web C2C marketplace built with **Flutter**, **Riverpod**, **Firebase** (Authentication, Cloud Firestore, Cloud Messaging), and **Cloudinary**. It supports social product feeds, 24-hour expiring stories, real-time product-scoped buyer/seller chat, bKash/Nagad manual payment verification, boost credits, subscription tiers, and a role-protected Admin Dashboard.

---

## Key Features

- **Onboarding & Bilingual Localization (`en` / `bn`)**
  - Startup splash, language selection persisted via `SharedPreferences`, and community marketplace guidelines.
- **Hardened Authentication & Rate Limiting**
  - Email/Password sign-up & sign-in, Google Sign-In, and Phone OTP repository support.
  - Password policy enforcement: **8–64 characters**, uppercase, lowercase, digit, special character, no spaces, common/email-reuse block, and live strength meter.
  - Persistent sliding-window rate limiter with exponential lockout backoff for login, registration, Google Auth, OTP/password reset, and admin login.
- **Social Marketplace Feed & Selling Studio**
  - Shuffled real-time product feed with pagination (`Load More`), 24-hour stories, category explorer, debounced search, likes (`likedBy`), nested comments with notifications, hide/report actions, and transactional Boost Credit listings.
- **Real-Time Chat & Trust System**
  - Product-contextualized 1-on-1 messaging (`chats/{chatId}/messages`), seller trust cards, and transaction feedback modal.
- **Manual Payment Verification & Admin Panel**
  - bKash/Nagad `TrxID` format & duplicate-submission validation.
  - Role-guarded Admin Dashboard (`/asif/login`, `/asif/dashboard`) with revenue/activity charts (`fl_chart`), 2-stage payment verification -> boost/premium fulfillment, user verification/ban management, and report moderation.

---

## Security & Scalability Highlights

- **Strict Firestore Security Rules** (`firestore.rules`): Enforces ownership checks, blocks self-escalation of `isAdmin` / `isVerified` / `boostCredits` / `subscriptionPlan`, restricts banned users (`isBanned`), and locks transaction/report approvals to admins.
- **Ban & Admin Route Guards**: `AuthWrapper` blocks suspended accounts (`isBanned: true`); `AdminDashboardScreen` verifies `isAdmin == true` before rendering.
- **Zero Client-Side Secrets**: `CloudinaryService` reads `CLOUDINARY_UPLOAD_PRESET` (or build-time `--dart-define` credentials) instead of hardcoding API secrets in source. Release keystores (`android/key.properties`, `*.jks`, `.env*`) are excluded via `.gitignore`.
- **Bounded Queries & Indexes**: Pagination and `.limit()` constraints on feeds, chats, comments, stories, notifications, search, and admin analytics, backed by composite indexes in `firestore.indexes.json`.
- **Centralized Bilingual Error Handling**: `AppErrorHandler` + `AppErrorView` translate Firebase, network, timeout, and validation errors into clean English/Bangla messages without leaking stack traces.

---

## SQA & Automated Testing Artifacts

| Artifact | Description | Location |
| :--- | :--- | :--- |
| **Manual Test Cases (Excel)** | 50 structured functional, boundary, negative & security test cases | [`qa/Orbit_Manual_Test_Cases.xlsx`](qa/Orbit_Manual_Test_Cases.xlsx) |
| **Bug Reports (Excel)** | 16 documented defects with severity, root cause & fix status | [`qa/Orbit_Bug_Reports.xlsx`](qa/Orbit_Bug_Reports.xlsx) |
| **Auth & Rate-Limit Tests** | Unit tests for password policy, validators & sliding-window backoff | [`test/auth_validation_and_rate_limit_test.dart`](test/auth_validation_and_rate_limit_test.dart) |
| **Error & Payment Tests** | Unit & widget tests for EN/BN error mapping & `TrxID` validation | [`test/error_handler_and_payment_test.dart`](test/error_handler_and_payment_test.dart) |
| **Load & Stress Simulation** | Burst tests for 2,000 rate-limit checks, 5,000 feed items & 5,000 passwords | [`test/load_and_stress_test.dart`](test/load_and_stress_test.dart) |
| **Widget Smoke Test** | Onboarding splash -> language selection flow verification | [`test/widget_test.dart`](test/widget_test.dart) |

---

## Project Structure

```text
lib/
├── core/
│   ├── constants/        # Brand palette (AppColors)
│   ├── localization/     # LocaleNotifier with SharedPreferences persistence
│   ├── models/           # UserModel & UserStats
│   ├── providers/        # Bottom navigation state
│   ├── services/         # CloudinaryService, NotificationService, RateLimiterService
│   ├── theme/            # Material 3 light theme & SmoothScrollBehavior
│   ├── utils/            # AppErrorHandler, AuthInputValidator
│   └── widgets/          # AppErrorView, UserAvatar
├── features/
│   ├── admin/            # Dashboard, charts, payment/boost/premium fulfillment, reports
│   ├── auth/             # AuthWrapper, Login/Register UI, AuthRepository, UserProvider
│   ├── chat/             # ChatListScreen, ChatScreen, ChatRepository
│   ├── feed/             # HomeScreen, Categories, Search, Favorites, Notifications, Comments
│   ├── management/       # Profile, Settings, Addresses, PaymentMethods, Subscriptions, History
│   ├── onboarding/       # StartupSplashScreen, SplashLanguageScreen, GuidelinesScreen
│   ├── selling_studio/   # Create/Edit Listing, ProductDetail, MyListings, ProductRepository
│   ├── stories/          # 24h Stories creation & viewer
│   └── trust/            # BuyerFeedbackModal
├── l10n/arb/             # app_en.arb, app_bn.arb
└── main.dart
qa/                       # Excel Manual Test Cases & Bug Reports
test/                     # Automated unit, widget & load tests
```

---

## Getting Started

1. **Install dependencies**:
   ```bash
   flutter pub get
   ```

2. **Configure Firebase & Signing (local only, never commit secrets)**:
   - Place your Firebase `google-services.json` (`android/app/`) and `firebase_options.dart` (`lib/`).
   - For Android release builds, create `android/key.properties` locally (git-ignored).
   - Deploy Firestore rules and indexes:
     ```bash
     firebase login
     firebase deploy --only firestore:rules,firestore:indexes --project <your-firebase-project-id>
     ```

3. **Run with Cloudinary Unsigned Upload Preset**:
   ```bash
   flutter run --dart-define=CLOUDINARY_CLOUD_NAME=<cloud_name> --dart-define=CLOUDINARY_UPLOAD_PRESET=<unsigned_preset>
   ```

4. **Run Static Analysis & Automated Tests**:
   ```bash
   flutter analyze
   flutter test
   ```
