# ChechePay integration (Bariisaa TV)

Official docs: <https://merchant.chechepay.com/docs>

## Provider flow used

| Step | Endpoint | Notes |
|---|---|---|
| Initialize | `POST {CHECHEPAY_BASE_URL}/transactions/initialize` | `X-API-Key`, JSON. Body: `amount` (decimal string), `currency`, `tx_ref`, optional `phone_number`, `payer_name`, `payer_email`, `callback_url`, `return_url`. Returns `transaction_id`, `checkout_url`, `quoted_amount`, `total_amount`, `fee_amount`, `expires_at`. |
| Hosted checkout | returned `checkout_url` | Opened in the device browser. Signed key expires (~15 min). |
| Verify (server) | `GET /transactions/merchant-verify/:tx_ref?refresh=1` | Falls back to `GET /transactions/verify/:tx_ref?refresh=1` on 404. |
| Webhook | `POST /api/v1/payments/webhooks/chechepay` | `X-Cheche-Signature` = HMAC-SHA256(raw body, signing secret). Events: `payment.succeeded`, `payment.failed`, … |
| Browser return | `GET /api/v1/payments/chechepay/return?tx_ref=…` | Static HTML only. **Never** changes state. |

Base URL: `https://merchant.chechepay.com/finance/api/v1` (default). The Finance API takes the **secret** key in `X-API-Key`: `sk_test_…` for sandbox, `sk_live_…` for live. `pk_test_`/`pk_live_` public keys are never accepted as `X-API-Key`.

## Webhook URL

```
https://naik.bariisaatv.com/api/v1/payments/webhooks/chechepay
```

Return URL (sent at initialize):

```
https://naik.bariisaatv.com/api/v1/payments/chechepay/return?tx_ref=…
```

## Environment variables (backend only)

```dotenv
CHECHEPAY_API_KEY=sk_test_…
CHECHEPAY_WEBHOOK_SECRET=…
CHECHEPAY_BASE_URL=https://merchant.chechepay.com/finance/api/v1
CHECHEPAY_CURRENCY=ETB
CHECHEPAY_TIMEOUT_MS=20000
```

`APP_URL` must be the public API origin (`https://naik.bariisaatv.com`).

## Backend files

| File | Change |
|---|---|
| `backend/prisma/schema.prisma` | `CHECHEPAY` gateway, `EXPIRED` status, `Payment.txRef/checkoutUrl/providerStatus/expiresAt/paidAt/failureReason`, `PaymentWebhookEvent`. |
| `backend/prisma/migrations/20261108000001_add_chechepay/migration.sql` | Additive migration (no data loss). |
| `backend/src/config/environment.ts` | ChechePay env validation. |
| `backend/src/config/payment.ts` | `chechepayConfig`. |
| `backend/src/modules/payments/chechepay.service.ts` | Provider client, tx_ref generation, verify, HMAC checks, amount matching. |
| `backend/src/modules/payments/payment.service.ts` | Webhook handling, activation, failure/expiry, owner status endpoint. |
| `backend/src/modules/payments/payment.controller.ts` | Webhook controller, return page, status handler. |
| `backend/src/modules/payments/payment.routes.ts` | `POST /webhooks/chechepay`, `GET /chechepay/return`, `GET /:id/status`. |
| `backend/src/modules/subscriptions/subscription.service.ts` | `CHECHEPAY` gateway branch (ETB guard, initialize, persist references). |
| `backend/src/modules/subscriptions/subscription.validation.ts` | Accept `CHECHEPAY`. |
| `backend/src/app.ts` | Raw-body capture for webhook signatures. |
| `backend/src/middleware/errorHandler.ts` | 4xx passthrough for static/range errors (existing fix). |

## Mobile files

| File | Change |
|---|---|
| `mobile/lib/features/subscription/presentation/payment_screen.dart` | ChechePay option, hosted checkout, pending hand-off. |
| `mobile/lib/features/subscription/presentation/payment_pending_screen.dart` | Polls status, success/failure transitions. |
| `mobile/lib/features/subscription/data/subscription_repository.dart` | `GET /payments/:id/status`. |
| `mobile/lib/features/subscription/presentation/plans_screen.dart` | ETB formatting, monthly/annual labels, expiry date. |
| `mobile/lib/features/subscription/presentation/paywall_screen.dart` | ETB formatting. |
| `mobile/lib/core/utils/money.dart` | Currency/format helpers. |
| `mobile/lib/core/navigation/app_router.dart` | `/payment-pending` route; failure message arg. |
| `mobile/lib/shared/models/models.dart` | Subscription status comparison is case-insensitive. |

## Payment lifecycle

```
PENDING ──verified success──▶ COMPLETED (subscription ACTIVE)
   │
   ├──payment.failed / verify FAILED/CANCELLED──▶ FAILED (subscription CANCELLED)
   └──expires_at passed──▶ EXPIRED (subscription CANCELLED)
```

Activation rules enforced in `activateChechepayPayment`:

- only `PENDING → COMPLETED`;
- server-to-server status must be `SUCCEEDED`;
- provider amount must equal the stored `totalAmount` (fee-inclusive) or `quotedAmount`;
- provider currency must equal the payment currency;
- coupon usage is counted exactly once;
- renewals extend an active subscription, otherwise start now.

## Tests

```bash
cd backend
npx jest src/modules/payments src/modules/subscriptions --runInBand
npx jest --runInBand          # full suite
```

Fixtures use `CHECHEPAY_API_KEY=sk_test_unit_tests` from `test/setup.ts`; no live calls or real money.
