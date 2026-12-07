process.env.NODE_ENV = 'test';
// Public HTTPS origin so provider callbacks (ChechePay) are included in tests.
process.env.APP_URL = 'https://naik.example.test';
process.env.JWT_ACCESS_SECRET = 'test-access-secret-minimum-32-characters-long';
process.env.JWT_REFRESH_SECRET = 'test-refresh-secret-minimum-32-characters-long';
process.env.DATABASE_URL = 'postgresql://localhost:5432/naik_test';
process.env.S3_ENDPOINT = 'http://localhost:9000';
process.env.S3_REGION = 'us-east-1';
process.env.S3_BUCKET = 'naik-test';
process.env.S3_ACCESS_KEY_ID = 'test-key';
process.env.S3_SECRET_ACCESS_KEY = 'test-secret';
process.env.ENCRYPTION_KEY = 'test-32-byte-encryption-key-here';
// ChechePay runs against fixtures in tests; no live keys are used.
process.env.CHECHEPAY_API_KEY = 'sk_test_unit_tests';
process.env.CHECHEPAY_WEBHOOK_SECRET = 'whsec_test_unit_tests';
process.env.CHECHEPAY_BASE_URL = 'https://merchant.chechepay.com/finance/api/v1';

beforeEach(() => {
  jest.clearAllMocks();
});
