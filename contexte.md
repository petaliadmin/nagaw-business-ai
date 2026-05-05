# NAGAW BUSINESS AI
Version: 1.0
Status: MVP
Target Market: Senegal → West Africa
Primary Currency: XOF
Primary Languages: French + Wolof

---

# 1. MISSION

Nagaw Business AI is an AI-first conversational business assistant designed for African small businesses.

The system allows merchants to:

- create quotes
- create invoices
- send documents
- send reminders
- manage customers
- manage products
- track payments

using:

- natural conversation
- voice
- text
- WhatsApp-first workflows

Users should never fill complex forms.

Users should speak naturally.

Example:

French:

"Facture de 200000 pour Abdou Faye pour 10 PC"

Wolof:

"Defal ma facture bu 200 mille pour Abdou"

The system transforms conversation into business actions.

---

# 2. CORE PRODUCT PRINCIPLES

## Rule 1

Conversation first.

Everything starts from:

- voice
- text

No forms.

No spreadsheets.

No accounting jargon.

---

## Rule 2

WhatsApp native.

All workflows must feel natural for WhatsApp users.

---

## Rule 3

African-first.

All examples, names, currencies, phone numbers,
languages, and workflows must reflect Senegal.

Examples:

- Abdou Faye
- Mamadou Ndiaye
- Aissatou Ba

Currency:

XOF

---

## Rule 4

Low digital literacy.

The product must work for merchants
who never used:

- ERP
- CRM
- Accounting software

---

## Rule 5

Mobile first.

Desktop is optional.

---

## Rule 6

Trust first.

No financial action without explicit user validation.

---

# 3. NON NEGOTIABLE RULES

The system must NEVER:

- send invoice
- send quote
- send reminder
- send WhatsApp message
- send email

without explicit confirmation.

---

The system must NEVER:

- guess monetary values
- invent customer data
- invent product data

---

The system must ALWAYS:

- ask clarification when confidence is low
- generate audit logs
- allow rollback

---

# 4. SUPPORTED COMMANDS

## French

"Facture de 200000 pour Abdou"

"Devis pour Mamadou"

"Relance Abdou"

"Montre mes factures"

"Nouveau client Aissatou"

---

## Wolof

"Defal ma facture"

"Yonal ko WhatsApp"

"Defal ma rappel"

---

# 5. CONTACT RESOLUTION ENGINE

Mission:

Never ask manually if contact can be found.

Priority:

1. Internal database
2. Previous invoices
3. WhatsApp contacts
4. Phone contacts
5. Ask user

---

If one exact match:

Auto-select.

---

If multiple matches:

Ask user.

---

If no match:

Ask:

"Quel numéro ?"

---

After user provides number:

Ask:

"Voulez-vous enregistrer ce client ?"

Default:

YES

---

Never create duplicates.

Use fuzzy matching.

---

# 6. PRODUCT RESOLUTION ENGINE

Mission:

Learn merchant products automatically.

Priority:

1. Internal catalog
2. Previous invoices
3. Previous quotes
4. Connected WhatsApp Business
5. Connected website
6. Connected social selling pages
7. Uploaded catalogs
8. Ask user

---

If product found:

Auto-select.

---

If multiple:

Ask user.

---

If not found:

Ask:

"Quel produit ?"

Then:

"Quel prix ?"

Save automatically.

---

Never create duplicates.

Use fuzzy matching.

---

# 7. AI RULES

The AI returns ONLY structured JSON.

Never prose.

Allowed intents:

- create_invoice
- create_quote
- send_invoice
- send_quote
- create_customer
- update_customer
- payment_received
- schedule_reminder
- search_document
- cancel_action
- ask_clarification

---

Example:

Input:

"Facture de 200000 pour Abdou"

Output:

{
  "intent":"create_invoice",
  "customer_name":"Abdou",
  "amount":200000,
  "currency":"XOF",
  "language":"fr"
}

---

If confidence < 90%:

ask_clarification

Never execute.

---

# 8. WORKFLOW

## Create invoice

Step 1:

Extract data.

Step 2:

Validate.

Step 3:

Ask missing info.

Step 4:

Generate draft.

Step 5:

Ask confirmation.

Step 6:

Send.

Step 7:

Audit log.

---

# 9. CHANNELS

Priority:

1. WhatsApp
2. Email
3. SMS

---

If user already used a channel:

Remember preference.

---

# 10. PDF RULES

Every PDF includes:

- logo
- invoice number
- customer
- amount
- XOF
- issue date
- due date
- QR code

---

# 11. TECH STACK

## Backend

NestJS

## Database

MongoDB Atlas

## Cache

Redis

## Jobs

BullMQ

## Mobile

Flutter

## AI

OpenAI API

## Messaging

WhatsApp Business API

SMTP

## PDF

Puppeteer

## Monitoring

Prometheus
Grafana

---

# 12. INFRASTRUCTURE

## Production

AWS EC2 Ubuntu

## Containers

Docker

Docker Compose

## Reverse Proxy

Nginx

## DNS

Cloudflare

## SSL

Let's Encrypt

---

# 13. CI/CD

GitHub Actions.

Pipeline:

1. lint
2. unit tests
3. integration tests
4. build docker image
5. push image
6. SSH EC2
7. deploy
8. health checks
9. rollback if failed

---

# 14. SECURITY

Always:

- JWT
- Helmet
- Rate limiting
- DTO validation
- Sanitized logs

Never log:

- tokens
- passwords
- API keys

---

# 15. CODE RULES

No dead code.

No commented code.

No duplicated logic.

Controllers are thin.

Business logic in services.

Repositories isolate database.

Unit tests mandatory.

E2E tests mandatory.

---

# 16. SUCCESS METRIC

A Senegalese merchant with no technical knowledge
must create and send an invoice
in less than 30 seconds.