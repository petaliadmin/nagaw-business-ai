# NAGAW BUSINESS AI — PLAN DE COMPLÉTION

Version : 1.0
Date : 2026-05-07
Statut audit : MVP partiellement fonctionnel
Source de vérité : `contexte.md`

---

## 0. SYNTHÈSE EXÉCUTIVE

**État actuel**

| Bloc                                   | Avancement | Bloquant prod ?                                                    |
| -------------------------------------- | ---------- | ------------------------------------------------------------------ |
| Backend NestJS (modules + workflow IA) | ~70 %      | Oui (tests, confirmation WhatsApp, RBAC, idempotence)              |
| Mobile Flutter                         | ~40 %      | Oui (Quotes, Products, Settings, i18n, offline)                    |
| Infra Docker / Monitoring              | ~75 %      | Non (manque CI lint/tests, SSL auto, backups)                      |
| Tests automatisés                      | 0 %        | **Bloquant** (Phase 2 non négociable)                              |
| Sécurité & audit                       | ~50 %      | Oui (logs sanitisés, RBAC, sanctions de l'envoi sans confirmation) |

**Verdict** : pas livrable en l'état. 5 chantiers parallélisables ci-dessous.

---

## 1. BACKEND — CORRECTIFS CRITIQUES (P0)

### 1.1 Confirmation explicite avant envoi WhatsApp / Email

**Règle violée** : `contexte.md` §3 (« Le système ne doit JAMAIS envoyer sans confirmation »).
**Action** :

- Dans `whatsapp.service.ts` et `email.service.ts`, exiger un paramètre `confirmationToken` issu de `conversations.service.confirmPendingAction()`.
- Refuser tout envoi direct depuis un controller sans token signé (HMAC court, TTL 5 min, stocké Redis).
- Ajouter test e2e : tentative d'envoi sans token → 403.

### 1.2 Doublon `schedule_reminder`

`apps/backend/src/modules/conversations/conversations.service.ts` lignes ~334-368 : handler dupliqué. Supprimer la 2e occurrence, factoriser en méthode privée `handleReminderIntent()`.

### 1.3 Idempotence création invoice / quote

- Ajouter en-tête `Idempotency-Key` (UUID v4) sur `POST /api/v1/invoices` et `/quotes`.
- Index unique sparse `{ merchantId: 1, idempotencyKey: 1 }` sur les schemas.
- Cache Redis 24 h : si clé déjà vue → renvoyer la réponse précédente.

### 1.4 Logs sanitisés

- Interceptor global `SanitizeLogsInterceptor` qui masque `password`, `otp`, `accessToken`, `refreshToken`, `Authorization`, `apiKey` (regex sur clés JSON, profondeur illimitée).
- Tester sur un `Error` qui embarque une réponse Axios contenant un Bearer token.

### 1.5 RBAC minimal

- Enum `UserRole = OWNER | STAFF`.
- `@Roles()` decorator + `RolesGuard`.
- `STAFF` ne peut pas supprimer un client ni envoyer une facture > 1 000 000 XOF (configurable).

### 1.6 Rollback transactionnel send

Si invoice créée mais WhatsApp send échoue après N retries → publier événement compensatoire `InvoiceSendFailedEvent`, marquer `status = failed_to_send`, notifier l'utilisateur dans le chat (pas de silent failure).

---

## 2. BACKEND — MODULES À COMPLÉTER (P1)

| Module          | À faire                                                                                                                                                 |
| --------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `payments`      | Intégrer **Wave** (Sénégal), **Orange Money**, webhook receiver `/api/v1/payments/webhook/:provider` avec validation signature. Mock provider pour dev. |
| `dashboard`     | Implémenter `getStats(merchantId, period)` : CA, factures impayées, top 5 clients, encours. Cache Redis 60 s.                                           |
| `voice`         | Module vide. Créer endpoint `POST /api/v1/voice/transcribe` (Whisper API), retour texte + langue détectée (fr/wo).                                      |
| `users`         | CRUD + endpoint `PATCH /me` (préférences langue, canal préféré, fuseau).                                                                                |
| `audit`         | Redaction des champs sensibles avant insert. Endpoint `GET /api/v1/audit?from=&to=&action=` paginé.                                                     |
| `notifications` | File de retry par notification (BullMQ exponential 1m/5m/30m/2h). DLQ après 4 échecs.                                                                   |
| `reminders`     | Cron BullMQ (repeatable job) qui scanne les factures impayées J+3, J+7, J+15. Templates fr + wo.                                                        |

---

## 3. BACKEND — TESTS (P0 BLOQUANT)

Couverture cible 80 % (cf. `development.md` §TESTING).

**Priorités** :

1. **Unit** : `AiService.extractIntent` (mocks OpenAI, cas confiance < 0.9, JSON invalide, langue wo).
2. **Unit** : `ContactResolverService` + `ProductResolverService` (fuzzy, exact, multiples, aucun).
3. **Unit** : `ConversationsService.handleMessage` — table de cas par intent.
4. **Integration** : Mongo en `mongodb-memory-server`, Redis via `ioredis-mock`. Tester invoice → PDF → WhatsApp pipeline avec stubs.
5. **e2e** : `auth/otp` → `conversations/message` → `invoices/confirm` → `whatsapp/send`. Spec Jest + Supertest.

Setup CI : `pnpm test --coverage` doit échouer sous 80 %.

---

## 4. MOBILE FLUTTER — FEATURES MANQUANTES (P0)

### 4.1 Feature **Quotes** (totalement absente)

Mêmes structures que `invoices/` :

```
features/quotes/
  data/quotes_repository.dart
  domain/models/quote_model.dart
  presentation/providers/quotes_provider.dart
  presentation/screens/{quotes_screen, quote_detail_screen}.dart
  presentation/widgets/{quote_card, status_badge}.dart
```

Endpoints : `GET /api/v1/quotes`, `POST /api/v1/quotes/:id/convert-to-invoice`.

### 4.2 Feature **Products**

- Liste + recherche fuzzy locale (Fuse-like).
- Création rapide depuis chat (« Quel prix ? » → bottom sheet).
- Édition prix + stock.

### 4.3 Feature **Settings**

- Langue (fr / wo) → bascule live `easy_localization` ou ARB.
- Canal préféré (WhatsApp / Email / SMS).
- Logo entreprise (upload PDF header).
- Déconnexion + suppression compte.

### 4.4 i18n French + Wolof (P0)

- `flutter_localizations` + ARB files : `app_fr.arb`, `app_wo.arb`.
- Extraire **toutes** les chaînes hardcodées (`chat_screen.dart`, etc.).
- Locale persistée `SharedPreferences`, fallback fr.
- Wolof : prévoir relecture native (placeholder OK pour v1, à valider par locuteur).

---

## 5. MOBILE — UX CHAT FINTECH (P1)

### 5.1 Confirmation Bar (déjà esquissée → finir)

- Carte récapitulative `pendingAction` (montant XOF formaté, client, produits).
- Boutons : **Confirmer** (CTA vert) / **Modifier** (jaune) / **Annuler** (rouge).
- Haptic feedback sur confirmation.
- Aperçu PDF (WebView) avant envoi.

### 5.2 Voice-first

- Bouton micro **press-and-hold** (style WhatsApp).
- Indicateur niveau audio (waveform).
- Transcription live affichée au-dessus de l'input.
- Fallback automatique vers `voice/transcribe` backend si STT device indisponible.

### 5.3 Offline-first

- Cache Hive : conversations, customers, products, dernières 50 invoices.
- Queue locale `OfflineActionQueue` (Hive box) — replay au retour réseau via `connectivity_plus`.
- Indicateur statut connexion en haut de l'app shell.

### 5.4 Dio interceptors

- Auth interceptor (refresh token automatique sur 401).
- Retry interceptor (3 tentatives, exponential, sauf 4xx).
- Error mapper → `AppException` typées.

---

## 6. SÉCURITÉ & CONFORMITÉ (P0)

- [ ] Helmet activé avec CSP stricte.
- [ ] Rate limiting global `@nestjs/throttler` : 100 req/min/IP, 10 req/min sur `/auth/otp`.
- [ ] Validation DTO sur **tous** endpoints (`ValidationPipe` global, `whitelist: true`, `forbidNonWhitelisted: true`).
- [ ] CORS whitelist (mobile bundle id + domaine prod).
- [ ] Secrets via AWS SSM Parameter Store en prod (pas de `.env` sur EC2).
- [ ] RGPD-like : endpoint `DELETE /me` purge soft → hard après 30 j (cron).

---

## 7. INFRA & CI/CD (P1)

### 7.1 GitHub Actions à compléter

```
.github/workflows/
  backend-ci.yml      → lint, typecheck, test, coverage gate 80%
  mobile-ci.yml       → flutter analyze, flutter test, build apk
  backend-deploy.yml  → existing, ajouter health-check post-deploy + rollback
```

### 7.2 SSL Let's Encrypt

- `certbot` sidecar dans `docker-compose.prod.yml`.
- Renouvellement cron (90 j).

### 7.3 Backups MongoDB

- Job nocturne `mongodump` → S3 chiffré (KMS).
- Rétention 30 j, snapshot mensuel 1 an.

### 7.4 Monitoring

- Dashboards Grafana à provisionner : latence API p50/p95/p99, taux d'erreur OpenAI, durée queue PDF, taux confirmation chat.
- Alertes : erreur > 5 % sur 5 min, latence p95 > 2 s, queue > 100 jobs.

---

## 8. AI / NLU (P1)

- Évaluer **Gemini 2.0 Flash** ou **Claude Haiku 4.5** comme fallback OpenAI (latence + coût XOF).
- Prompt versioning : `prompts/extraction.v2.prompt`, A/B switch via feature flag.
- Dataset Wolof : collecter 200 phrases réelles, fine-tune ou few-shot.
- Métrique : `ai_extraction_confidence_histogram` Prometheus.
- Garde-fou : si trois `ask_clarification` consécutifs → escalade « Voulez-vous le formulaire classique ? ».

---

## 9. PLANNING PROPOSÉ (4 sprints × 1 semaine)

| Sprint    | Backend                                           | Mobile                                           | Infra                                      |
| --------- | ------------------------------------------------- | ------------------------------------------------ | ------------------------------------------ |
| **S1** ✅ | §1.1–1.4 confirmation, idempotence, logs, doublon | Quotes feature complète                          | CI lint+test backend                       |
| **S2** ✅ | §2 payments Wave/OM, dashboard, voice             | Products + Settings + i18n ARB                   | CI mobile + APK signé                      |
| **S3**    | §3 tests unit + integration 80 %                  | §5 voice-first + offline Hive + Dio interceptors | SSL auto + backups Mongo                   |
| **S4**    | §3 e2e + §6 sécurité hardening + §8 NLU           | Polish UX, accessibilité, beta TestFlight/Play   | Grafana dashboards + alertes, rollback E2E |

---

## 10. CRITÈRES DE SORTIE (Definition of Done MVP)

- [ ] Marchand sénégalais sans tech crée + envoie facture WhatsApp en < 30 s (cf. §16 contexte).
- [ ] Couverture tests backend ≥ 80 %, mobile ≥ 50 %.
- [ ] Aucune chaîne hardcodée FR/WO non internationalisée.
- [ ] Aucun `console.log` / `print()` de secret en logs.
- [ ] Pipeline staging → prod automatisé avec rollback santé < 30 s.
- [ ] Audit log immuable pour 100 % des actions monétaires.
- [ ] Mode offline : création invoice fonctionne, replay automatique au retour réseau.
- [ ] 50 utilisateurs beta sénégalais ont créé ≥ 3 factures sans support.

---

## 11. RISQUES

| Risque                                   | Impact                | Mitigation                                                  |
| ---------------------------------------- | --------------------- | ----------------------------------------------------------- |
| WhatsApp Business API rate limits        | Envois bloqués en pic | Tier 2 verified + queue + fallback SMS                      |
| Wolof low resource pour LLM              | Mauvaise extraction   | Few-shot + dataset interne + bouton « répéter en français » |
| Connectivité 3G instable                 | UX dégradée           | Offline-first strict + compression payload                  |
| Coût OpenAI par message                  | Marge faible          | Cache embeddings intents fréquents + modèle plus léger      |
| Adoption faible (formulaires de réflexe) | Échec produit         | Onboarding guidé voix + tutoriel WhatsApp                   |
