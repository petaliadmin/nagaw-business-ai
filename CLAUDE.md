# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

> **RÈGLE ABSOLUE** : Lire `.claude/instructions.md` avant toute intervention. Ce fichier définit l'identité (CTO senior fintech francophone), les standards techniques, les contraintes marché sénégalais/UEMOA, et le format de réponse obligatoire en 7 sections.

## Project Overview

Nagaw Business AI is a conversational business assistant for Senegalese/African SMEs. Merchants interact via chat (text or voice) in French or Wolof; the AI extracts intents and performs business actions (invoices, quotes, customers, payments, reminders). The system also bridges WhatsApp for OTP authentication and document delivery.

## Monorepo Structure

```
nagaw-business-ai/
├── apps/
│   ├── backend/          # NestJS REST API (TypeScript)
│   └── mobile/           # Flutter mobile app (Dart)
├── packages/
│   └── shared/           # Shared TypeScript types and utilities
├── infra/                # Docker, Nginx, EC2 scripts, monitoring config
└── .github/workflows/    # CI (backend-ci.yml) and CD (backend-deploy.yml, mobile-apk.yml)
```

Package manager: **pnpm workspaces** (node ≥ 20, pnpm ≥ 9). The shared package is referenced as `@nagaw/shared` (workspace protocol).

## Commands

### Root (runs across all packages)

```bash
pnpm install               # install all dependencies
pnpm build                 # build all packages
pnpm lint                  # lint all packages
pnpm test                  # run all tests
```

### Backend (`apps/backend/`)

```bash
pnpm --filter backend dev          # start with watch mode
pnpm --filter backend build        # compile to dist/
pnpm --filter backend lint         # eslint
pnpm --filter backend exec tsc --noEmit  # typecheck without emitting
pnpm --filter backend test         # jest (passWithNoTests)
pnpm --filter backend test:watch   # jest watch mode
pnpm --filter backend test:cov     # jest with coverage
pnpm --filter backend test:e2e     # e2e tests (jest-e2e.json config)
```

Run a single test file:

```bash
pnpm --filter backend exec jest src/modules/conversations/conversations.service.spec.ts
```

### Shared package (`packages/shared/`)

```bash
pnpm --filter @nagaw/shared build  # compile shared types
```

### Mobile (`apps/mobile/`)

```bash
flutter pub get            # install dependencies
flutter run                # run on device/emulator
flutter test               # unit tests
flutter build apk          # release APK
dart run build_runner build --delete-conflicting-outputs  # code generation (freezed, json_serializable, riverpod, retrofit)
```

## Backend Architecture

**Framework**: NestJS with URI versioning (`/api/v1/...`). All modules are barrel-exported from `src/modules/index.ts` and spread into `AppModule`.

**Infrastructure dependencies**:

- MongoDB (Mongoose ODM) — primary data store, one collection per domain
- Redis (ioredis via `cache-manager-ioredis-yet`) — OTP storage (5min TTL), JWT revocation, response caching
- Bull queue (`whatsapp-send`) — async WhatsApp message/document delivery with retry and DLQ logic

**Key modules and their roles**:

| Module                                                     | Role                                                                                                                                                          |
| ---------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `auth`                                                     | OTP-based phone auth via WhatsApp, JWT access (15m) + refresh (7d) tokens, token revocation in Redis                                                          |
| `conversations`                                            | Core AI loop — receives merchant messages, calls `AiService.extractIntent()`, routes to action handlers, stores session with pending confirmation state       |
| `ai`                                                       | Wraps OpenAI API; runs `gpt-4o` (primary) → `gpt-4o-mini` (fallback); supports prompt v1/v2 via `OPENAI_PROMPT_VERSION` env var; emits Prometheus metrics     |
| `invoices`                                                 | CRUD with idempotency key support; auto-generates sequential invoice numbers via `formatInvoiceNumber()` from shared package; emits `invoice.*` domain events |
| `whatsapp`                                                 | Sends OTPs, text messages, and PDF documents via WhatsApp Business API; jobs queued via Bull                                                                  |
| `queues/workers`                                           | `WhatsAppProcessor` consumes the `whatsapp-send` queue; on exhausted retries emits `invoice.send_failed` event                                                |
| `events`                                                   | Domain event classes (`InvoiceCreatedEvent`, `InvoiceSentEvent`, etc.) consumed by `EventEmitter2` listeners                                                  |
| `audit`                                                    | Appends immutable audit log entries for every business action                                                                                                 |
| `metrics`                                                  | Prometheus counters/histograms (HTTP, invoices, AI confidence, clarification escalations) exposed at `/api/v1/metrics`                                        |
| `pdf`                                                      | Generates PDF invoices/quotes via Puppeteer                                                                                                                   |
| `reminders`                                                | Scheduled payment reminders sent via WhatsApp                                                                                                                 |
| `customers`, `products`, `quotes`, `payments`, `dashboard` | Standard CRUD modules scoped by `merchantId`                                                                                                                  |

**Request flow**: Requests pass through `helmet` → `ThrottlerGuard` (global) → `JwtAuthGuard` (per-controller) → `ValidationPipe` (whitelist + transform) → `TransformInterceptor` (wraps responses as `{ success, data }`) → `HttpExceptionFilter`.

**Conversation state machine**: `ConversationsService` keeps a session document with `messages[]` (capped at 50) and `pendingAction`. Three or more consecutive `ask_clarification` responses trigger escalation to `request_form`. Mutating intents (`create_invoice`, `create_customer`, `payment_received`, `schedule_reminder`) stage a `pendingAction` and set `requiresConfirmation: true`; the mobile client must call `POST /conversations/:sessionId/confirm`.

**AI extraction**: `AiService.extractIntent()` sends structured JSON prompts to OpenAI. The response is validated for `intent`, `confidence` [0–1], and `language` (`fr`|`wo`). Confidence below `openai.confidenceThreshold` (default 0.9) forces `ask_clarification`. Metric labels track intent, language, and primary/fallback provider.

## Mobile Architecture

**Framework**: Flutter with Riverpod (code-generated via `riverpod_generator`) for state management and `go_router` for navigation.

**Feature structure**: Each feature follows `data/` (repository) → `domain/models/` → `presentation/providers/` + `presentation/screens/` + `presentation/widgets/`.

**HTTP layer**: `DioClient` (singleton) has four interceptors in order:

1. `_AuthInterceptor` — attaches Bearer token; proactively refreshes if token expires within 60s; queues concurrent requests during refresh
2. `RetryInterceptor` — retries up to 3 times on transient errors
3. `_ErrorMapperInterceptor` — attaches `AppException` to request extras
4. `_UnwrapInterceptor` — unwraps `{ success: true, data: ... }` envelope

**Offline-first**: `OfflineActionQueue` (Hive-backed singleton) persists mutations locally and replays them when connectivity is restored. Uses exponential backoff with 25% jitter, max 5 attempts; failed-final actions go to a dead-letter queue (DLQ) visible in Settings → Offline Actions. Retries pass `Idempotency-Key` header for server-side deduplication.

**Auth flow**: Phone → OTP (sent via WhatsApp by backend) → JWT tokens stored in `flutter_secure_storage`. `BiometricGate` wraps the entire app and re-prompts biometrics after background. The router reads `authStateProvider` and redirects unauthenticated users to `/auth/phone`.

**Localization**: Supports French (`fr`) and Wolof (`wo`). ARB files in `lib/l10n/`, generated Dart classes in `lib/l10n/generated/`. Run `flutter gen-l10n` after editing ARB files.

**Code generation**: After adding/modifying `@freezed`, `@JsonSerializable`, `@riverpod`, or `@RestApi` annotated classes, run:

```bash
dart run build_runner build --delete-conflicting-outputs
```

## Shared Package (`@nagaw/shared`)

Exports TypeScript types used by the backend:

- `AIExtractionResult` / `AIIntent` — intent enum and extraction schema
- `InvoiceDocument` / `CustomerDocument` — domain types
- `formatInvoiceNumber()` — sequential number formatting (`INV-0001`)
- Currency and language constants

Must be built before backend tests run (CI does `pnpm --filter @nagaw/shared build || true`).

## Environment Variables (Backend)

Configured via `@nestjs/config` registered namespaces. Key variables:

| Namespace  | Variable                                                                                     | Purpose                                   |
| ---------- | -------------------------------------------------------------------------------------------- | ----------------------------------------- |
| `app`      | `PORT`, `NODE_ENV`, `CORS_ORIGINS`                                                           | Server config                             |
| `mongo`    | `MONGODB_URI`                                                                                | MongoDB connection                        |
| `redis`    | `REDIS_URL`                                                                                  | Redis URL (parsed for host/port/password) |
| `jwt`      | `JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET`, `JWT_ACCESS_EXPIRES_IN`, `JWT_REFRESH_EXPIRES_IN` | JWT signing                               |
| `openai`   | `OPENAI_API_KEY`, `OPENAI_MODEL`, `OPENAI_FALLBACK_MODEL`, `OPENAI_PROMPT_VERSION`           | AI provider                               |
| `whatsapp` | WhatsApp Business API credentials                                                            | OTP + document delivery                   |
| `brevo`    | Brevo/Sendinblue credentials                                                                 | Email delivery                            |
| `payments` | Payment gateway config                                                                       | Payment processing                        |

The backend loads `.env.local` then `.env` from `apps/backend/`.

## CI/CD

- **Backend CI** (`backend-ci.yml`): runs on pushes/PRs to `main` touching backend or shared code — lint → typecheck (`tsc --noEmit`) → jest with coverage gate (17% lines/statements, 11% functions, 8% branches).
- **Backend CD** (`backend-deploy.yml`): builds Docker image (`infra/docker/Dockerfile.backend`), pushes to Docker Hub, deploys to EC2 via SSH, health-checks `/api/v1/health`, and auto-rolls back on failure.
- **Mobile APK** (`mobile-apk.yml`): Flutter build for Android.

## Commit Convention

Conventional commits enforced by `commitlint` + `husky`. Lint-staged runs ESLint + Prettier on TypeScript files and Prettier on JSON/YAML/MD before each commit.
