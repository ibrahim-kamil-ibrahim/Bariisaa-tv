import crypto from 'crypto';
import jwt from 'jsonwebtoken';
import { Prisma } from '@prisma/client';
import prisma from '../../config/database';
import { env } from '../../config/environment';
import { AppError } from '../../middleware/errorHandler';
import {
  assertNotThrottled,
  hashSubjectIdentifier,
  issueVerificationToken,
  logSecurityEvent,
  type IssuedVerification,
} from './parent-pin.service';

const REQUEST_TTL_MS = 10 * 60 * 1000;
const JWKS_CACHE_MS = 5 * 60 * 1000;
const ALLOWED_ID_TOKEN_ALGS = ['RS256', 'PS256', 'ES256'];

interface FaydaConfig {
  issuer: string;
  authorizationEndpoint: string;
  tokenEndpoint: string;
  jwksUri: string;
  clientId: string;
}

export interface NationalIdStart {
  authorizationUrl: string;
  state: string;
  nonce: string;
  redirectUri: string;
  expiresAt: Date;
}

interface JwksDocument {
  keys: Array<Record<string, unknown> & { kid?: string }>;
}

let jwksCache: { keys: JwksDocument['keys']; expiresAt: number } | null = null;

function requireFaydaConfig(): FaydaConfig {
  const {
    FAYDA_ISSUER,
    FAYDA_AUTHORIZATION_ENDPOINT,
    FAYDA_TOKEN_ENDPOINT,
    FAYDA_JWKS_URI,
    FAYDA_CLIENT_ID,
  } = env;

  if (
    !FAYDA_ISSUER ||
    !FAYDA_AUTHORIZATION_ENDPOINT ||
    !FAYDA_TOKEN_ENDPOINT ||
    !FAYDA_JWKS_URI ||
    !FAYDA_CLIENT_ID
  ) {
    throw new AppError(
      'National ID verification is not available right now. Use an email or SMS code instead.',
      503
    );
  }

  return {
    issuer: FAYDA_ISSUER,
    authorizationEndpoint: FAYDA_AUTHORIZATION_ENDPOINT,
    tokenEndpoint: FAYDA_TOKEN_ENDPOINT,
    jwksUri: FAYDA_JWKS_URI,
    clientId: FAYDA_CLIENT_ID,
  };
}

function base64Url(bytes: number): string {
  return crypto.randomBytes(bytes).toString('base64url');
}

function pkceChallenge(verifier: string): string {
  return crypto.createHash('sha256').update(verifier).digest('base64url');
}

async function fetchWithTimeout(
  url: string,
  init: RequestInit = {},
  fetchImpl: typeof fetch = fetch
): Promise<Response> {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), env.FAYDA_TIMEOUT_MS);
  try {
    return await fetchImpl(url, { ...init, signal: controller.signal });
  } finally {
    clearTimeout(timer);
  }
}

async function fetchJwks(fetchImpl: typeof fetch = fetch): Promise<JwksDocument['keys']> {
  if (jwksCache && jwksCache.expiresAt > Date.now()) return jwksCache.keys;

  const config = requireFaydaConfig();
  let response: Response;
  try {
    response = await fetchWithTimeout(config.jwksUri, {}, fetchImpl);
  } catch {
    throw new AppError(
      'We could not reach National ID verification. Use an email or SMS code instead.',
      503
    );
  }

  if (!response.ok) {
    throw new AppError(
      'We could not verify your ID right now. Use an email or SMS code instead.',
      503
    );
  }

  const document = (await response.json()) as JwksDocument;
  if (!document || !Array.isArray(document.keys)) {
    throw new AppError('National ID verification returned an invalid response.', 503);
  }

  jwksCache = {
    keys: document.keys,
    expiresAt: Date.now() + JWKS_CACHE_MS,
  };
  return document.keys;
}

async function resolveProviderKey(
  kid?: string,
  fetchImpl: typeof fetch = fetch
): Promise<crypto.KeyObject> {
  const keys = await fetchJwks(fetchImpl);
  const jwk = kid ? keys.find((key) => key.kid === kid) : keys[0];
  if (!jwk) {
    throw new AppError('National ID verification returned an unknown signing key.', 401);
  }
  return crypto.createPublicKey({ key: jwk as crypto.JsonWebKey, format: 'jwk' });
}

export interface IdTokenExpectations {
  nonce: string;
  issuer: string;
  audience: string;
}

export type KeyResolver = (kid?: string, alg?: string) => Promise<crypto.KeyObject>;

/**
 * Verifies signature, issuer, audience, expiry and the nonce.
 * Exported so the unit tests can inject a locally generated key.
 */
export async function verifyIdToken(
  idToken: string,
  expected: IdTokenExpectations,
  resolveKey: KeyResolver = (kid) => resolveProviderKey(kid)
): Promise<jwt.JwtPayload> {
  const decoded = jwt.decode(idToken, { complete: true });
  if (!decoded || typeof decoded === 'string' || !decoded.header) {
    throw new AppError('We could not verify your ID. Try again or use a code instead.', 401);
  }

  const alg = decoded.header.alg;
  if (!alg || !ALLOWED_ID_TOKEN_ALGS.includes(alg)) {
    throw new AppError('We could not verify your ID. Try again or use a code instead.', 401);
  }

  const key = await resolveKey(decoded.header.kid, alg);

  let payload: jwt.JwtPayload;
  try {
    payload = jwt.verify(idToken, key, {
      algorithms: [alg as jwt.Algorithm],
      issuer: expected.issuer,
      audience: expected.audience,
      clockTolerance: 60,
    }) as jwt.JwtPayload;
  } catch {
    throw new AppError('We could not verify your ID. Try again or use a code instead.', 401);
  }

  if (payload.nonce !== expected.nonce) {
    throw new AppError('National ID verification could not be confirmed. Please try again.', 401);
  }

  return payload;
}

export async function startNationalIdVerification(
  userId: string
): Promise<NationalIdStart> {
  const config = requireFaydaConfig();
  await assertNotThrottled(userId);

  const state = base64Url(32);
  const nonce = base64Url(32);
  const codeVerifier = base64Url(48);
  const redirectUri = env.FAYDA_REDIRECT_URI;
  const expiresAt = new Date(Date.now() + REQUEST_TTL_MS);

  await prisma.nationalIdAuthRequest.create({
    data: {
      state,
      userId,
      nonce,
      codeVerifier,
      redirectUri,
      expiresAt,
    },
  });

  const url = new URL(config.authorizationEndpoint);
  url.searchParams.set('response_type', 'code');
  url.searchParams.set('client_id', config.clientId);
  url.searchParams.set('redirect_uri', redirectUri);
  url.searchParams.set('scope', env.FAYDA_SCOPE);
  url.searchParams.set('state', state);
  url.searchParams.set('nonce', nonce);
  url.searchParams.set('code_challenge', pkceChallenge(codeVerifier));
  url.searchParams.set('code_challenge_method', 'S256');

  await logSecurityEvent(userId, 'PARENT_NATIONAL_ID_STARTED');

  return {
    authorizationUrl: url.toString(),
    state,
    nonce,
    redirectUri,
    expiresAt,
  };
}

function buildClientAssertion(config: FaydaConfig): string {
  const privateKey = env.FAYDA_PRIVATE_KEY?.replace(/\\n/g, '\n');
  if (!privateKey) {
    throw new AppError('National ID verification is not configured.', 503);
  }

  const now = Math.floor(Date.now() / 1000);
  return jwt.sign(
    {
      iss: config.clientId,
      sub: config.clientId,
      aud: config.tokenEndpoint,
      jti: crypto.randomUUID(),
      iat: now,
      exp: now + 120,
    },
    privateKey,
    {
      algorithm: env.FAYDA_PRIVATE_KEY_ALG as jwt.Algorithm,
      keyid: env.FAYDA_KEY_ID,
    }
  );
}

export async function exchangeAuthorizationCode(
  code: string,
  codeVerifier: string,
  redirectUri: string,
  fetchImpl: typeof fetch = fetch
): Promise<{ idToken: string }> {
  const config = requireFaydaConfig();
  const body = new URLSearchParams({
    grant_type: 'authorization_code',
    code,
    redirect_uri: redirectUri,
    client_id: config.clientId,
    code_verifier: codeVerifier,
  });

  if (env.FAYDA_CLIENT_SECRET) {
    body.set('client_secret', env.FAYDA_CLIENT_SECRET);
  } else if (env.FAYDA_PRIVATE_KEY) {
    body.set(
      'client_assertion_type',
      'urn:ietf:params:oauth:client-assertion-type:jwt-bearer'
    );
    body.set('client_assertion', buildClientAssertion(config));
  } else {
    throw new AppError('National ID verification is not configured.', 503);
  }

  let response: Response;
  try {
    response = await fetchWithTimeout(
      config.tokenEndpoint,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
        body: body.toString(),
      },
      fetchImpl
    );
  } catch {
    throw new AppError(
      'We could not reach National ID verification. Use an email or SMS code instead.',
      503
    );
  }

  if (!response.ok) {
    throw new AppError(
      'We could not verify your ID. Try again or use a code instead.',
      503
    );
  }

  const tokens = (await response.json()) as { id_token?: string };
  if (!tokens.id_token) {
    throw new AppError(
      'We could not verify your ID. Try again or use a code instead.',
      503
    );
  }

  return { idToken: tokens.id_token };
}

function ageFromBirthdate(value: unknown): number | null {
  if (typeof value !== 'string' || !value.trim()) return null;
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return null;

  const now = new Date();
  let age = now.getUTCFullYear() - date.getUTCFullYear();
  const month = now.getUTCMonth() - date.getUTCMonth();
  if (month < 0 || (month === 0 && now.getUTCDate() < date.getUTCDate())) {
    age -= 1;
  }
  return age;
}

async function failAndThrow(
  userId: string,
  reason: string,
  message: string,
  status = 400
): Promise<never> {
  await logSecurityEvent(userId, 'PARENT_NATIONAL_ID_FAILED', { reason });
  throw new AppError(message, status);
}

export async function completeNationalIdVerification(
  userId: string,
  code: string,
  state: string,
  fetchImpl: typeof fetch = fetch
): Promise<IssuedVerification> {
  await assertNotThrottled(userId);

  const request = await prisma.nationalIdAuthRequest.findUnique({
    where: { state },
  });

  if (
    !request ||
    request.userId !== userId ||
    request.usedAt ||
    request.expiresAt <= new Date()
  ) {
    return failAndThrow(
      userId,
      'state_invalid',
      'This verification session expired. Start again or use a code instead.',
      400
    );
  }

  // Single use: mark it before the network call so a replayed state cannot
  // start a second token exchange.
  const claimed = await prisma.nationalIdAuthRequest.updateMany({
    where: { id: request.id, usedAt: null },
    data: { usedAt: new Date() },
  });
  if (claimed.count !== 1) {
    return failAndThrow(
      userId,
      'state_invalid',
      'This verification session expired. Start again or use a code instead.',
      400
    );
  }

  const config = requireFaydaConfig();

  let idToken: string;
  try {
    const tokens = await exchangeAuthorizationCode(
      code,
      request.codeVerifier,
      request.redirectUri,
      fetchImpl
    );
    idToken = tokens.idToken;
  } catch (error) {
    const message =
      error instanceof AppError
        ? error.message
        : 'We could not verify your ID. Try again or use a code instead.';
    return failAndThrow(userId, 'provider_unavailable', message, 503);
  }

  let claims: jwt.JwtPayload;
  try {
    claims = await verifyIdToken(
      idToken,
      {
        nonce: request.nonce,
        issuer: config.issuer,
        audience: config.clientId,
      },
      (kid) => resolveProviderKey(kid, fetchImpl)
    );
  } catch (error) {
    const message =
      error instanceof AppError
        ? error.message
        : 'We could not verify your ID. Try again or use a code instead.';
    return failAndThrow(userId, 'token_invalid', message, 401);
  }

  const subject = claims.sub;
  if (typeof subject !== 'string' || subject.trim().length === 0) {
    return failAndThrow(
      userId,
      'subject_missing',
      'National ID verification did not return an identity. Use a code instead.',
      400
    );
  }

  const age = ageFromBirthdate(claims.birthdate);
  if (age !== null && age < 18) {
    return failAndThrow(
      userId,
      'underage',
      'National ID verification is only available to adults (18+).',
      403
    );
  }

  const subjectHash = hashSubjectIdentifier(subject);

  const existing = await prisma.parentIdentityLink.findUnique({
    where: { userId },
  });

  if (existing && existing.subjectHash !== subjectHash) {
    return failAndThrow(
      userId,
      'subject_mismatch',
      'This National ID does not match the one linked to this account.',
      403
    );
  }

  const other = await prisma.parentIdentityLink.findUnique({
    where: { subjectHash },
  });
  if (other && other.userId !== userId) {
    return failAndThrow(
      userId,
      'subject_mismatch',
      'This National ID is already linked to another parent account.',
      409
    );
  }

  if (!existing) {
    try {
      await prisma.parentIdentityLink.create({
        data: {
          userId,
          method: 'national_id',
          subjectHash,
          verifiedAt: new Date(),
          lastVerifiedAt: new Date(),
        },
      });
    } catch (error) {
      // A concurrent request may have linked the same subject first.
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2002'
      ) {
        return failAndThrow(
          userId,
          'subject_mismatch',
          'This National ID is already linked to another parent account.',
          409
        );
      }
      throw error;
    }
    await logSecurityEvent(userId, 'PARENT_NATIONAL_ID_LINKED');
  } else {
    await prisma.parentIdentityLink.update({
      where: { userId },
      data: { lastVerifiedAt: new Date() },
    });
  }

  const issued = await issueVerificationToken(userId, 'national_id');
  await logSecurityEvent(userId, 'PARENT_NATIONAL_ID_VERIFIED');
  return issued;
}
