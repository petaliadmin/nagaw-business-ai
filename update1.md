# Update 1 — Plan détaillé pour combler les manquements (App Mobile)

> Cible : `apps/mobile` (Flutter)
> Source de l'audit : voir `update.md` + audit complet (verdict 7.2/10)
> Priorisation : P0 = bloquant production, P1 = avant beta publique, P2 = nice-to-have

---

## Sommaire

| #   | Sprint | Lot                                                       | Priorité | Effort | Dépendances |
| --- | ------ | --------------------------------------------------------- | -------- | ------ | ----------- |
| 1   | S1     | Sécurité réseau & logs                                    | P0       | 0.5j   | —           |
| 2   | S1     | Chiffrement Hive offline                                  | P0       | 1j     | —           |
| 3   | S1     | Observabilité (Sentry) + retrait silent catch             | P0       | 1j     | 1           |
| 4   | S1     | Socle de tests + coverage gate                            | P0       | 2j     | —           |
| 5   | S2     | Offline robuste (DLQ, TTL, conflits)                      | P1       | 2j     | 2, 3        |
| 6   | S2     | i18n complet (FR/WO)                                      | P1       | 1.5j   | —           |
| 7   | S2     | Token expiry local + biometric reauth                     | P1       | 1j     | 1           |
| 8   | S2     | Features incomplètes (invoices/quotes/customers/products) | P1       | 4j     | 3           |
| 9   | S3     | Pagination + filtres backend ↔ mobile                     | P1       | 2j     | 8           |
| 10  | S3     | Dashboard charts + UX polish                              | P2       | 1.5j   | 8           |
| 11  | S3     | Certificate pinning + hardening                           | P2       | 1j     | 1           |
| 12  | S3     | CI durcie + smoke test pré-upload                         | P2       | 0.5j   | 4           |

**Effort total** ≈ 18 jours-dev (1 dev plein temps : ~4 sprints).

---

## Lot 1 — Sécurité réseau & logs (P0, 0.5j)

### Objectif

Empêcher la fuite de tokens JWT et données sensibles dans les logs en release.

### Fichiers concernés

- `apps/mobile/lib/core/network/dio_client.dart:36-40`
- `apps/mobile/lib/core/network/auth_interceptor.dart` (à vérifier)

### Tâches

1. **Gate `LogInterceptor` derrière `kDebugMode`**
   ```dart
   import 'package:flutter/foundation.dart';
   if (kDebugMode) {
     _dio.interceptors.add(LogInterceptor(
       requestBody: true, responseBody: true,
       logPrint: (obj) => debugPrint(obj.toString()),
     ));
   }
   ```
2. **Filtre `Authorization` header** dans le log custom : remplacer la valeur par `Bearer <redacted>`.
3. **Retirer `print()`/`debugPrint()` de tout le code prod** (`grep -rn "print(" lib/ | grep -v test/`).
4. **Ajouter règle lint** dans `analysis_options.yaml` :
   ```yaml
   linter:
     rules:
       avoid_print: true
   ```

### Critères d'acceptation

- `flutter build apk --release` + `adb logcat | grep -i "bearer"` → 0 occurrences sur 5 min de navigation.
- CI échoue si `print(` présent hors `test/` ou `tool/`.

---

## Lot 2 — Chiffrement Hive offline (P0, 1j)

### Objectif

Chiffrer les boîtes Hive (`conversations`, `customers`, `products`, `invoices`, `queue`) pour qu'un dump du device ne révèle pas les données métier.

### Fichiers concernés

- `apps/mobile/pubspec.yaml`
- `apps/mobile/lib/core/offline/offline_cache.dart`
- `apps/mobile/lib/core/offline/offline_action_queue.dart`
- `apps/mobile/lib/core/storage/secure_storage.dart`
- `apps/mobile/lib/main.dart` (init order)

### Tâches

1. **Générer une clé d'encryption** au premier lancement, stockée dans `flutter_secure_storage` :
   ```dart
   const _hiveKeyId = 'hive_encryption_key_v1';
   Future<List<int>> getOrCreateHiveKey(FlutterSecureStorage ss) async {
     final existing = await ss.read(key: _hiveKeyId);
     if (existing != null) return base64Url.decode(existing);
     final key = Hive.generateSecureKey();
     await ss.write(key: _hiveKeyId, value: base64UrlEncode(key));
     return key;
   }
   ```
2. **Ouvrir chaque box avec `HiveAesCipher`** :
   ```dart
   await Hive.openBox<Map>('invoices', encryptionCipher: HiveAesCipher(key));
   ```
3. **Migration des boxes existantes** (utilisateurs déjà installés) :
   - Détecter via flag `migration_v1_done` dans secure_storage.
   - Lire ancienne box clair, écrire dans nouvelle box chiffrée, supprimer l'ancienne.
4. **Stop savePhone() en clair** dans `secure_storage.dart:57-62` — ou le déplacer derrière `flutter_secure_storage` également (déjà chiffré) au lieu de `SharedPreferences`.

### Critères d'acceptation

- `adb shell run-as <pkg> cat /data/data/<pkg>/.../invoices.hive | strings` → aucun nom de client / numéro de facture lisible.
- Tests d'intégration : ouverture/fermeture de l'app après wipe → données toujours accessibles.

---

## Lot 3 — Observabilité (Sentry) + retrait silent catch (P0, 1j)

### Objectif

Capturer les exceptions silencieuses et obtenir une vue prod des erreurs réseau / runtime.

### Fichiers concernés

- `apps/mobile/lib/features/auth/data/auth_repository.dart:38-47`
- `apps/mobile/lib/core/offline/offline_action_queue.dart`
- Tous repositories `lib/features/*/data/*_repository.dart`
- `apps/mobile/lib/main.dart`

### Tâches

1. **Ajouter `sentry_flutter` ^8** dans `pubspec.yaml`.
2. **Init dans `main.dart`** :
   ```dart
   await SentryFlutter.init(
     (o) => o
       ..dsn = const String.fromEnvironment('SENTRY_DSN')
       ..tracesSampleRate = 0.2
       ..environment = const String.fromEnvironment('APP_ENV', defaultValue: 'dev'),
     appRunner: () => runApp(...),
   );
   ```
3. **Helper `Result<T, AppError>`** dans `lib/core/result.dart` (sealed class) — éliminer les `catch (_) {}`.
4. **Refactor `AuthRepository`** :
   ```dart
   Future<User?> getMe() async {
     try { ... }
     on DioException catch (e, st) {
       if (e.response?.statusCode == 401) return null;
       await Sentry.captureException(e, stackTrace: st);
       rethrow;
     }
   }
   ```
5. **Ajouter `SentryDioInterceptor`** au DioClient (après auth interceptor).
6. **Lint custom** : interdire `catch (_) {}` via `analysis_options.yaml` → `avoid_catches_without_on_clauses`.

### Critères d'acceptation

- Jeter une exception manuelle dans un screen → événement reçu dans Sentry sous 30 s.
- `grep -rn "catch (_)" lib/` → 0 résultats.

---

## Lot 4 — Socle de tests + coverage gate (P0, 2j)

### Objectif

Atteindre **30 % de coverage** sur les modules critiques (auth, repositories, providers, intercepteurs).

### Structure cible

```
apps/mobile/test/
  unit/
    core/network/
      dio_client_test.dart
      auth_interceptor_test.dart
    core/offline/
      offline_action_queue_test.dart
      offline_cache_test.dart
    features/auth/
      auth_repository_test.dart
      auth_provider_test.dart
    features/invoices/
      invoices_repository_test.dart
  widget/
    features/auth/phone_screen_test.dart
    features/chat/message_bubble_test.dart
  helpers/
    mock_dio.dart
    fake_secure_storage.dart
```

### Tâches

1. **Ajouter dépendances dev** :
   ```yaml
   dev_dependencies:
     mocktail: ^1.0.4
     mocktail_image_network: ^1.2.0
     fake_async: ^1.3.1
     test: ^1.25.0
   ```
2. **Tests unitaires prioritaires** :
   - `auth_interceptor_test.dart` : 401 → refresh → retry, 401 sur `/auth/refresh` → logout.
   - `offline_action_queue_test.dart` : retry, échec après N tentatives → DLQ.
   - `auth_repository_test.dart` : OTP request, verify, getMe parsing, mapping erreurs.
3. **Tests widget** :
   - `phone_screen_test.dart` : validation E.164, bouton désactivé si invalide, appel `sendOtp`.
   - `message_bubble_test.dart` : rendu user/assistant, Markdown.
4. **Coverage gate dans CI** :
   ```yaml
   - run: flutter test --coverage
   - run: lcov --summary coverage/lcov.info | tee cov.txt
   - run: |
       PCT=$(grep -oP 'lines.*: \K[0-9.]+' cov.txt)
       awk -v p="$PCT" 'BEGIN{exit (p+0 < 30)}'
   ```
5. **Supprimer `continue-on-error: true`** dans `.github/workflows/mobile-apk.yml` sur l'étape `flutter test`.

### Critères d'acceptation

- `flutter test --coverage` → ≥ 30 % lignes.
- CI rouge si coverage descend.

---

## Lot 5 — Offline robuste (P1, 2j)

### Objectif

Pas de perte silencieuse, retry exponentiel, TTL cache, résolution de conflits basique.

### Fichiers concernés

- `apps/mobile/lib/core/offline/offline_action_queue.dart`
- `apps/mobile/lib/core/offline/offline_cache.dart`
- Nouveau : `apps/mobile/lib/core/offline/dead_letter_queue.dart`

### Tâches

1. **Retry exponentiel** : `delay = min(2^attempts * 1s, 5min)`, jitter aléatoire.
2. **DLQ** : après 5 échecs, déplacer l'action dans `dlq` box au lieu de supprimer ; émettre un `Notification` (snackbar + écran "Actions en attente" dans Settings).
3. **TTL cache** : chaque entrée `{value, expiresAt}` ; `read()` retourne `null` si expiré ; tâche périodique de purge au démarrage.
4. **Idempotence** : ajouter `Idempotency-Key` (UUID v4) sur chaque mutation côté backend (déjà supporté côté Nest via header) pour rejouer en sécurité.
5. **Conflict resolution** : sur 409 → demander à l'utilisateur (modal "Garder local / Garder serveur / Fusionner") avec diff.
6. **Écran `OfflineActionsScreen`** dans Settings → liste des actions DLQ + bouton retry manuel.

### Critères d'acceptation

- Test : créer 10 invoices offline, kill app, relancer → 10 invoices envoyées en order après reconnexion.
- Test : forcer 5 échecs → action visible dans DLQ + snackbar utilisateur.

---

## Lot 6 — i18n complet FR/WO (P1, 1.5j)

### Objectif

Zéro chaîne en dur dans le code de présentation.

### Fichiers concernés

- `apps/mobile/lib/l10n/app_fr.arb` (source)
- `apps/mobile/lib/l10n/app_wo.arb`
- `apps/mobile/l10n.yaml` (retirer `synthetic-package` deprecated)
- Tous les `lib/features/**/*.dart` avec textes hardcodés

### Tâches

1. **Audit exhaustif** : `grep -rnE "['\"]([A-ZÀ-Ÿ][a-zà-ÿ]+ [a-zà-ÿ ]+)['\"]" lib/features/` → générer la liste.
2. **Extraire dans ARB** avec convention `{feature}_{contexte}_{shortLabel}` (ex: `auth_phone_welcome`).
3. **Remplacer par `AppLocalizations.of(context).authPhoneWelcome`**.
4. **Welcome message Chat** (ChatNotifier:54-58) : passer la locale au notifier (via Provider) et utiliser `Intl.message`.
5. **Pluralisation et `select`** pour les compteurs (ex: `{count, plural, =0{Aucune facture} =1{1 facture} other{{count} factures}}`).
6. **Mettre à jour `l10n.yaml`** :
   ```yaml
   arb-dir: lib/l10n
   template-arb-file: app_fr.arb
   output-localization-file: app_localizations.dart
   ```
   (retirer `synthetic-package`).
7. **Lint custom** : script CI `scripts/check_hardcoded_strings.dart` qui fail si match regex chaîne FR.

### Critères d'acceptation

- `flutter gen-l10n` succès, 0 warning.
- Switch locale runtime → tous les écrans changent.
- Script anti-hardcoded passe en CI.

---

## Lot 7 — Token expiry local + biometric reauth (P1, 1j)

### Objectif

Éviter une requête inutile pour découvrir un token expiré ; protéger l'app après timeout.

### Tâches

1. **Décoder JWT côté client** (`package:jose` ou parsing manuel base64 du payload `exp`).
2. **Provider `AuthSessionState`** : `valid | expiringSoon | expired`.
3. **Pre-request hook** : si `exp - now < 60s` → refresh avant l'appel.
4. **Biometric reauth** (`local_auth ^2.3`) : si app en background > 5 min → demander empreinte/face avant de déverrouiller.
5. **Setting toggle** "Verrouillage biométrique" dans `settings_screen.dart`.

### Critères d'acceptation

- Manipuler l'horloge système → l'app force un refresh sans 401 réseau.
- App en arrière-plan 6 min → splash de verrouillage au retour.

---

## Lot 8 — Features incomplètes (P1, 4j)

### 8.1 Invoices (1j)

- **`invoices_screen.dart`** : implémenter filter bar (statut, date, client) wired sur params backend `GET /invoices?status=&from=&to=&customerId=`.
- **`invoice_detail_screen.dart`** : ajouter actions `mark-paid`, `cancel`, `prepare-send`, `send`, `delete`.
- **PDF** : nouveau `InvoicePdfViewer` qui consomme `GET /invoices/:id/pdf` (binary) + `printing` package pour aperçu/share.

### 8.2 Quotes (1j)

- **Conversion → invoice** : bouton dans `quote_detail_screen.dart` → `POST /quotes/:id/convert-to-invoice` → naviguer vers le détail facture créée.
- **Accept / Reject** : actions wired (`accept`, `reject`).

### 8.3 Customers (0.5j)

- **Search** : `GET /customers/search?q=` avec debounce 300 ms.
- **Detail screen** : nouveau, liste des invoices/quotes du client.

### 8.4 Products (1j)

- **`product_form_sheet.dart`** : compléter (currently stub) — formulaire create/edit (nom, prix, devise, stock, catégorie).
- **Validation** : Reactive Forms ou manuel + messages i18n.
- **Upload image** : optionnel via `image_picker` → backend (à voir si endpoint existe, sinon P2).

### 8.5 Settings (0.5j)

- **Préférences** : langue, devise par défaut, mode sombre, notifications.
- **Persistance** : `shared_preferences` derrière un `SettingsNotifier`.
- **Logout** : déjà OK, ajouter "Effacer le cache local".

### Critères d'acceptation

- Walkthrough manuel : depuis chat → créer facture → la voir, la marquer payée, télécharger PDF, partager.
- Tests widget pour chaque écran nouveau (≥ 1 test par écran).

---

## Lot 9 — Pagination + filtres backend ↔ mobile (P1, 2j)

### Objectif

Listes scalables sans tout charger en mémoire.

### Backend (`apps/backend`)

- Ajouter `@Query() PaginationDto { limit?: number; offset?: number; sort?: string }` aux controllers list :
  - `invoices.controller.ts`, `quotes.controller.ts`, `customers.controller.ts`, `products.controller.ts`, `audit.controller.ts`.
- Wrapper réponse :
  ```ts
  { items: T[], total: number, limit: number, offset: number }
  ```
- Index Mongo : vérifier `createdAt`, `customerId`, `status` indexés.

### Mobile

- `infinite_scroll_pagination ^4` (ou `riverpod_paged`) sur les listes.
- Repository : retourner `PageResponse<T>`.
- Pull-to-refresh (`RefreshIndicator`) → reset à offset 0.

### Critères d'acceptation

- Liste de 1000 invoices : scroll fluide (60 fps), mémoire stable.

---

## Lot 10 — Dashboard charts + UX polish (P2, 1.5j)

### Tâches

- `fl_chart ^0.69` pour : revenus mensuels (line), répartition par statut facture (pie), top 5 clients (bar).
- Endpoints : étendre `dashboard.controller.ts` avec `GET /dashboard/series?period=30d`.
- Skeleton loaders (`shimmer ^3`) pendant le chargement.
- Animations : Hero entre cartes liste → détail.

### Critères d'acceptation

- Lighthouse / DevTools : pas de jank > 16 ms sur dashboard.

---

## Lot 11 — Certificate pinning + hardening (P2, 1j)

### Tâches

- `dio_certificate_pinning ^4` ou custom `IOHttpClientAdapter` avec SHA-256 du cert prod.
- Pinner `api.nagaw.sn` (cf `.env DOMAIN`).
- Mécanisme de bypass dev (`kDebugMode`).
- Audit `AndroidManifest.xml` / `Info.plist` :
  - Android : `usesCleartextTraffic="false"`, `networkSecurityConfig` qui interdit HTTP en prod.
  - iOS : ATS strict, exception uniquement pour le domaine API.

### Critères d'acceptation

- Charles/mitmproxy entre l'app et le backend → connexion refusée en release.

---

## Lot 12 — CI durcie + smoke test (P2, 0.5j)

### Tâches

- `.github/workflows/mobile-apk.yml` :
  - retirer `continue-on-error: true` sur `flutter analyze` et `flutter test`.
  - Ajouter étape `smoke`: lancer un container backend (services mongo/redis) + `flutter drive` test minimal "app boot + login screen visible".
  - Bloquer release tag si coverage < 30 %.
  - Caching pub : `actions/cache` sur `~/.pub-cache` keyé sur `pubspec.lock`.

### Critères d'acceptation

- PR ne peut pas merger si analyze fail / coverage drop / smoke fail.

---

## Suivi & métriques

| Métrique                      | Aujourd'hui | Cible post-S1 | Cible post-S3 |
| ----------------------------- | ----------- | ------------- | ------------- |
| Coverage tests                | 0 %         | 30 %          | 60 %          |
| Erreurs Sentry / 1 k sessions | n/a         | < 50          | < 10          |
| Strings hardcoded             | ~80         | ~80           | 0             |
| Issues P0 ouvertes            | 5           | 0             | 0             |
| Score audit                   | 7.2         | 8.5           | 9.2           |

---

## Ordre d'exécution recommandé

**Sprint 1 (S1) — sécurité & socle**

1. Lot 1 (logs)
2. Lot 2 (Hive encryption) en parallèle
3. Lot 3 (Sentry) une fois Lot 1 mergé
4. Lot 4 (tests) en continu, finalisation S1

**Sprint 2 (S2) — robustesse & fonctionnalités** 5. Lot 7 (token + biometric) 6. Lot 5 (offline DLQ) 7. Lot 6 (i18n) en parallèle 8. Lot 8 (features) — démarrer dès S2 j1

**Sprint 3 (S3) — polish & scale** 9. Lot 9 (pagination) 10. Lot 10 (dashboard) 11. Lot 11 (cert pinning) 12. Lot 12 (CI)

---

## Risques & mitigation

| Risque                                          | Probabilité | Impact | Mitigation                                                            |
| ----------------------------------------------- | ----------- | ------ | --------------------------------------------------------------------- |
| Migration Hive casse les utilisateurs existants | Moyen       | Haut   | Flag `migration_v1_done`, rollback si erreur, tests sur APK installée |
| Sentry payant en cas de spike                   | Faible      | Moyen  | `tracesSampleRate: 0.2`, alertes quota                                |
| `intl ^0.20` casse formats                      | Faible      | Moyen  | Tests format dates/devises CFA                                        |
| Coverage gate trop strict bloque dev            | Moyen       | Bas    | Démarrer à 25 %, monter à 30 % → 60 % progressivement                 |
| Cert pinning empêche rotation cert              | Moyen       | Haut   | Pinner 2 certs (current + next), procédure documentée                 |

---

## Ressources / dépendances tierces

- **Sentry** : compte projet, DSN dans GitHub Secrets (`SENTRY_DSN_MOBILE`).
- **Apple Developer / Google Play** : à vérifier pour cert pinning + signing.
- **Backend** : ajustements Lot 9 (pagination) à coordonner avec le owner backend.

---

_Document généré le 2026-05-09._
