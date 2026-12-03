-- Parent PIN + parent identity verification (email / SMS / Fayda National ID)

CREATE TABLE "parent_pins" (
    "userId" TEXT NOT NULL,
    "pinHash" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "parent_pins_pkey" PRIMARY KEY ("userId")
);

CREATE TABLE "parent_identity_links" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "method" TEXT NOT NULL,
    "subjectHash" TEXT NOT NULL,
    "verifiedAt" TIMESTAMP(3) NOT NULL,
    "lastVerifiedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "parent_identity_links_pkey" PRIMARY KEY ("id")
);

CREATE TABLE "parent_verification_tokens" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "tokenHash" TEXT NOT NULL,
    "method" TEXT NOT NULL,
    "expiresAt" TIMESTAMP(3) NOT NULL,
    "usedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "parent_verification_tokens_pkey" PRIMARY KEY ("id")
);

CREATE TABLE "national_id_auth_requests" (
    "id" TEXT NOT NULL,
    "state" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "nonce" TEXT NOT NULL,
    "codeVerifier" TEXT NOT NULL,
    "redirectUri" TEXT NOT NULL,
    "expiresAt" TIMESTAMP(3) NOT NULL,
    "usedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "national_id_auth_requests_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "parent_identity_links_userId_key" ON "parent_identity_links"("userId");
CREATE UNIQUE INDEX "parent_identity_links_subjectHash_key" ON "parent_identity_links"("subjectHash");
CREATE UNIQUE INDEX "parent_verification_tokens_tokenHash_key" ON "parent_verification_tokens"("tokenHash");
CREATE INDEX "parent_verification_tokens_userId_expiresAt_idx" ON "parent_verification_tokens"("userId", "expiresAt");
CREATE UNIQUE INDEX "national_id_auth_requests_state_key" ON "national_id_auth_requests"("state");
CREATE INDEX "national_id_auth_requests_userId_idx" ON "national_id_auth_requests"("userId");

ALTER TABLE "parent_pins" ADD CONSTRAINT "parent_pins_userId_fkey" FOREIGN KEY ("userId") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "parent_identity_links" ADD CONSTRAINT "parent_identity_links_userId_fkey" FOREIGN KEY ("userId") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "parent_verification_tokens" ADD CONSTRAINT "parent_verification_tokens_userId_fkey" FOREIGN KEY ("userId") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "national_id_auth_requests" ADD CONSTRAINT "national_id_auth_requests_userId_fkey" FOREIGN KEY ("userId") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
