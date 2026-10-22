# RestoHub — Project Context

> **For new sessions:** This file is the single source of truth for the RestoHub MVP. Read it fully before helping. At the end of each coding session, the user will describe the progress made. Update the **Progress tracker** (checkboxes + session log + current status) and return the full updated file.

---

## 1. Purpose

- **What:** A multi-tenant, white-label online ordering platform for restaurants, with Stripe Connect payments and Uber Direct delivery.
- **Why:** Flagship CV project to land a junior backend/cloud developer role (Java, Spring Boot, AWS, DevOps). Priority = getting hired → ship a live, well-engineered system fast.
- **Background:** Rebuild from scratch of a previous ordering system (Spring Boot + React + WooCommerce + Railway). Proven pieces (Uber Direct OAuth client, HMAC webhook verification, Stripe flow) may be ported and adapted. WooCommerce is dropped — Spring Boot owns the order/menu domain.
- **Developer:** Solo. Develops and tests locally; cloud is only the deployment target.

---

## 2. Order workflow (business view)

1. Customer places order → card **authorized**, not charged
2. Restaurant reviews → **accept** or **refuse**
   - Refuse → authorization canceled (payment released), customer notified
3. Accepted → prep time set, card **captured**
4. Courier requested via Uber Direct, timed to the expected ready time
5. Preparing → shop can extend prep time
6. Shop marks order **ready**
7. Courier picks up
8. On the way → customer follows Uber tracking link
9. Delivered → order complete

- Customer gets a status notification at every step.
- **Pickup orders** follow the same flow minus the delivery steps (4, 7, 8).

---

## 3. MVP scope (locked)

- Ordering interface, lightly customizable branding (logo, colors, fonts, banner)
- Shop dashboard (accept/refuse, set/extend prep time, mark ready, live new-order alerts)
- Menu taxonomy: menu → category → item → modifier group (min/max) → option
- Multi-tenancy: restaurants as tenants; staff logins; guest checkout for customers (no customer accounts)
- Cloud infrastructure: server, DB, auth, secrets, Terraform, CI/CD
- Stripe Connect (Express accounts) from day one: authorize at checkout, capture on accept, cancel authorization on refuse
- Order status (custom, business logic) **and** delivery status (from Uber) — two separate fields/state machines
- Preparation time: set by shop, extendable
- Tracking: link provided by Uber
- Delivery quote at checkout (quotes expire)
- Opening hours set by the restaurant; delivery radius enforced by Uber's quote rejecting out-of-range addresses
- Taxes and tips (GST/QST configurable per restaurant)
- Failure cases: shop refuses, courier/delivery canceled or failed, customer cancels before acceptance
- Notifications: SMS
- Admin endpoint to create/manage restaurants (no self-serve onboarding in MVP)
- Pickup orders
- Automated tests incl. integration tests for payment and order flow, running in CI
- Basic monitoring: logs, health check, alert on error spikes

### Later (not MVP)
Self-serve restaurant onboarding, full theming, auto prep time by busy hours, own delivery zone map, live GPS map, email/push notifications, customer accounts, Kubernetes (optional extra: Helm chart + local kind cluster).

---

## 4. Key design decisions (and why)

| Decision | Choice | Reason |
|---|---|---|
| Tenancy | One multi-tenant platform, not one deployment per shop | Cheaper, easier updates, real SaaS pattern |
| Architecture | Modular monolith (Spring Boot) | Solo dev; modules can be split later |
| Database | **One** PostgreSQL DB, many tables, `tenant_id` on every tenant-owned table | Transactions across order/payment/delivery, joins, low cost |
| Customers | Guest checkout; customer contact info stored on the order | Simpler MVP |
| Staff auth | Cognito; tenant + role in token; Spring Boot = OAuth2 resource server | Managed auth, AWS on CV |
| Payments | Stripe Connect Express from day one | No rework later, money goes to restaurants, platform fee possible, no restaurant keys stored |
| Payment flow | Authorize → capture on accept → cancel on refuse | No refunds needed for refusals |
| Courier | Uber owns the courier; we request deliveries and consume webhooks | We don't control courier app |
| Statuses | Own order state machine + separate delivery status mapped from Uber events | Don't let a third-party API define our model |
| Prep time expiry | Alert the shop / allow extension — do **not** auto-mark ready | Avoid courier arriving to unready food |
| Webhooks | Verify signature → enqueue in SQS (+ DLQ) → process | Reliability, retries, no lost events |
| Compute | ECS Fargate (not EKS) | EKS control plane cost + overhead |
| Frontend hosting | React (Vite) static on S3 + CloudFront | No server needed; SEO handled by restaurants' main sites |
| Secrets | Secrets Manager for platform secrets; per-tenant Uber creds (if any) encrypted in DB with KMS | Cost scales better than one secret per tenant |

---

## 5. Tech stack

### Backend
- Java 21, Spring Boot 3
- Spring Web, Spring Security (OAuth2 resource server w/ Cognito JWTs), Spring Data JPA
- PostgreSQL (RDS), Flyway migrations
- Stripe Java SDK; Spring RestClient for Uber Direct
- Resilience4j (retries/timeouts on external APIs)
- WebSockets or SSE for live dashboard updates
- springdoc-openapi (API docs), Spring Boot Actuator (health)

### Frontend
- React + Vite, TypeScript, Tailwind
- TanStack Query (API calls), Zustand (cart)
- Stripe.js + Payment Element

### AWS
- Networking: VPC, Application Load Balancer, Route 53, ACM certificates
- Compute: ECS Fargate; images in ECR
- Data: RDS PostgreSQL; S3 + CloudFront (frontend + menu images)
- Auth: Cognito (staff + admin)
- Secrets/crypto: Secrets Manager, KMS
- Async: SQS + dead-letter queue (webhooks)
- Timers: EventBridge Scheduler (prep time)
- Notifications: AWS End User Messaging SMS (or Twilio)
- Monitoring: CloudWatch logs, metrics, alarms; AWS Budgets alert

### External APIs
- Stripe Connect (Express accounts)
- Uber Direct (quotes, deliveries, webhooks, tracking link)

### Testing
- JUnit 5, Mockito
- Testcontainers (real Postgres in tests)
- WireMock (fake Uber API)
- Stripe test mode

### DevOps
- Docker; docker-compose for local dev
- Terraform (remote state in S3)
- GitHub Actions with OIDC to AWS (no stored keys): build → test → scan (Trivy) → push to ECR → deploy to ECS
- Local webhooks: Stripe CLI, ngrok

---

## 6. Architecture (summary of diagrams)

- **Clients:** Customer ordering app (React on S3 + CloudFront); Restaurant dashboard (React, Cognito login)
- **Edge:** Route 53 + ACM + ALB
- **VPC:** Spring Boot API on ECS Fargate → RDS PostgreSQL
- **AWS managed services:** Cognito, Secrets Manager + KMS, SQS + DLQ, EventBridge Scheduler, SMS, CloudWatch
- **External:** Stripe Connect, Uber Direct
- **Delivery pipeline:** GitHub Actions → ECR → ECS; Terraform provisions everything

### Technical order lifecycle
1. Browse menu — React, CloudFront, S3 images
2. Delivery quote — Spring Boot calls Uber quote API
3. Authorize payment — Stripe Payment Element, Connect
4. Save order, alert shop — RDS, WebSocket push
5. Shop accepts — Cognito-authenticated, Stripe capture (refuse = cancel authorization)
6. Prep timer scheduled — EventBridge Scheduler (expiry → alert shop)
7. Delivery created — Uber Direct API, ready time set
8. Status webhooks — Uber + Stripe events via SQS
9. Customer notified — SMS with tracking link
10. Delivered and logged — order closed, CloudWatch metrics

---

## 7. Development workflow

### Project structure
`dev/` is the project root:

```
dev/
├── restohub-backend/   Spring Boot API (Maven project root; compose.yaml for local Postgres)
├── infra/              Terraform
└── restohub.md         This file
```

Frontend (React + Vite) folder: not created yet.

### Per-feature coding loop
1. **Model** — Java domain classes + rules (e.g. state transitions)
2. **Persist** — Flyway migration, JPA entities, repositories
3. **Operate** — services with business logic
4. **Expose** — REST controllers + DTOs
5. **Test** — unit tests for rules; integration tests with Testcontainers
6. **Connect UI**
7. **Push** — CI tests and deploys

### Local vs cloud
- Daily work is **local**: docker-compose (Postgres), Spring Boot + React on the machine, Stripe test mode + Stripe CLI, Uber sandbox + ngrok, WireMock in tests.
- Cloud is only the deploy target: code → test locally → push → CI → live.
- M0 deploys "hello world" early only to get the pipeline working while the app is trivial.

### Domain model by milestone
- **M1:** Tenant/Restaurant, Menu, Category, Item, ModifierGroup, Option, BrandingSettings, OpeningHours
- **M2:** Order, OrderItem, OrderStatus (state machine), Payment, tax/tip calculation — the core
- **M3:** Delivery, DeliveryStatus, Quote, webhook event handling
- Before coding M1: spend ~half a day designing the full data model (entities + relationships).

---

## 8. Milestones (~8 weeks)

### M0 — Foundation (week 1)
Repo (backend + frontend), Terraform (VPC, ALB, ECS, RDS, ECR, Route 53/ACM, S3 + CloudFront, Secrets Manager, remote state), GitHub Actions with OIDC, Flyway, Actuator health check, CloudWatch logs, budget alarm.
**Done when:** push to `main` auto-deploys a "hello" endpoint + frontend over HTTPS on the domain.

### M1 — Tenants and menus (weeks 2–3)
Multi-tenant data model, Cognito staff auth, admin endpoint to create restaurants, menu taxonomy CRUD, item photos in S3, branding config, opening hours, branded menu page per restaurant.
**Done when:** a test restaurant's menu is built from the dashboard and shows live on its ordering page.

### M2 — Ordering and payments (weeks 4–5)
Cart with GST/QST + tips, Stripe Connect Express onboarding, checkout authorizes + saves order, live dashboard alerts (WebSocket), accept (capture) / refuse (cancel authorization), customer cancel before acceptance, order state machine. Pickup orders end to end.
**Done when:** a test pickup order is placed, accepted, and captured in Stripe test mode.
**→ Start applying to jobs after M2.**

### M3 — Delivery (weeks 6–7)
Uber quote at checkout (handles radius), delivery created on accept with ready time, webhooks (verify → SQS + DLQ → status update), separate delivery status, tracking link, EventBridge prep timer + extend, failure cases (courier canceled, delivery failed).
**Done when:** a sandbox delivery order runs from checkout to "delivered".

### M4 — Notifications and polish (week 8)
SMS at key statuses, CloudWatch alarms (error spikes, DLQ messages), integration tests for payment + delivery flows in CI, README (architecture diagrams, setup, design decisions, AWS cost breakdown), 2-minute demo video.
**Done when:** a stranger can read the repo, understand the system, and watch it work.

---

## 9. Progress tracker

### Current status
- **Current milestone:** Not started (next: data model design, then M0)
- **Last updated:** 2026-10-21
- **Blockers / open questions:** none

### Milestone checklist

**Pre-work**
- [ ] Data model designed (entities + relationships diagram)
- [ ] Repo created

**M0 — Foundation**
- [ ] Repo structure (backend + frontend)
- [ ] docker-compose local environment (Postgres)
- [ ] Spring Boot skeleton + Actuator health check + Flyway
- [ ] React (Vite) skeleton
- [ ] Terraform remote state (S3)
- [ ] Terraform: VPC, ALB, ECS, ECR, RDS
- [ ] Terraform: Route 53, ACM, S3 + CloudFront, Secrets Manager
- [ ] GitHub Actions: build, test, scan, push, deploy (OIDC)
- [ ] CloudWatch logs + AWS budget alarm
- [ ] "Hello" endpoint + frontend live over HTTPS

**M1 — Tenants and menus**
- [ ] Multi-tenant data model (`tenant_id`)
- [ ] Cognito staff auth (tenant + role in token)
- [ ] Admin endpoint: create/manage restaurants
- [ ] Menu taxonomy CRUD (categories, items, modifier groups, options)
- [ ] Item photos in S3
- [ ] Branding config
- [ ] Opening hours
- [ ] Branded menu page per restaurant

**M2 — Ordering and payments**
- [ ] Cart + GST/QST + tips
- [ ] Stripe Connect Express onboarding
- [ ] Checkout: authorize payment + save order
- [ ] Order state machine
- [ ] Dashboard live alerts (WebSocket/SSE)
- [ ] Accept (capture) / refuse (cancel authorization)
- [ ] Customer cancel before acceptance
- [ ] Pickup order end to end
- [ ] Integration tests for order + payment flow

**M3 — Delivery**
- [ ] Uber delivery quote at checkout
- [ ] Create delivery on accept (ready time set)
- [ ] Webhooks: verify → SQS + DLQ → process
- [ ] Delivery status (separate from order status)
- [ ] Tracking link shown to customer
- [ ] EventBridge prep timer + extend + expiry alert
- [ ] Failure cases (courier canceled, delivery failed)

**M4 — Notifications and polish**
- [ ] SMS notifications
- [ ] CloudWatch alarms (errors, DLQ)
- [ ] Integration tests for delivery flow in CI
- [ ] README (diagrams, setup, decisions, cost breakdown)
- [ ] Demo video

### Session log
<!-- Newest first. One entry per coding session: date, what was done, decisions made, next steps. -->

- **2026-10-21 — Planning session:** Defined RestoHub concept, MVP scope, design decisions, tech stack, architecture diagrams, milestones. Next: design the data model, then start M0.
