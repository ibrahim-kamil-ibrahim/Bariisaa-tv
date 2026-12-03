-- ChechePay merchant gateway support.
-- Adds the CHECHEPAY gateway + EXPIRED payment status, provider checkout
-- metadata on payments, and a durable webhook event table used for
-- duplicate/replay protection.

ALTER TYPE "PaymentGateway" ADD VALUE IF NOT EXISTS 'CHECHEPAY';
ALTER TYPE "PaymentStatus" ADD VALUE IF NOT EXISTS 'EXPIRED';

ALTER TABLE "payments"
  ADD COLUMN IF NOT EXISTS "txRef" TEXT,
  ADD COLUMN IF NOT EXISTS "checkoutUrl" TEXT,
  ADD COLUMN IF NOT EXISTS "providerStatus" TEXT,
  ADD COLUMN IF NOT EXISTS "expiresAt" TIMESTAMP(3),
  ADD COLUMN IF NOT EXISTS "paidAt" TIMESTAMP(3),
  ADD COLUMN IF NOT EXISTS "failureReason" TEXT;

CREATE UNIQUE INDEX IF NOT EXISTS "payments_txRef_key" ON "payments"("txRef");

CREATE TABLE IF NOT EXISTS "payment_webhook_events" (
  "id" TEXT NOT NULL,
  "provider" TEXT NOT NULL,
  "eventKey" TEXT NOT NULL,
  "eventType" TEXT NOT NULL,
  "transactionId" TEXT,
  "txRef" TEXT,
  "payload" JSONB,
  "processedAt" TIMESTAMP(3),
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "paymentId" TEXT,
  CONSTRAINT "payment_webhook_events_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "payment_webhook_events_eventKey_key"
  ON "payment_webhook_events"("eventKey");
CREATE INDEX IF NOT EXISTS "payment_webhook_events_txRef_idx"
  ON "payment_webhook_events"("txRef");
CREATE INDEX IF NOT EXISTS "payment_webhook_events_provider_createdAt_idx"
  ON "payment_webhook_events"("provider", "createdAt");

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'payment_webhook_events_paymentId_fkey'
  ) THEN
    ALTER TABLE "payment_webhook_events"
      ADD CONSTRAINT "payment_webhook_events_paymentId_fkey"
      FOREIGN KEY ("paymentId") REFERENCES "payments"("id")
      ON DELETE SET NULL ON UPDATE CASCADE;
  END IF;
END
$$;
