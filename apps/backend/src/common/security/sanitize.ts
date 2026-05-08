const SENSITIVE_KEYS = new Set<string>([
  'password',
  'pwd',
  'pass',
  'otp',
  'otpcode',
  'pin',
  'token',
  'accesstoken',
  'refreshtoken',
  'idtoken',
  'authorization',
  'auth',
  'apikey',
  'api_key',
  'secret',
  'clientsecret',
  'privatekey',
  'cookie',
  'set-cookie',
  'sessionid',
]);

const REDACTED = '[REDACTED]';
const MAX_DEPTH = 8;

const isSensitiveKey = (key: string): boolean => {
  const normalized = key.toLowerCase().replace(/[-_]/g, '');
  return SENSITIVE_KEYS.has(normalized);
};

const BEARER_RE = /(bearer\s+)([a-z0-9._\-+/=]+)/gi;
const JWT_RE = /eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+/g;

const sanitizeString = (value: string): string => {
  return value.replace(BEARER_RE, '$1' + REDACTED).replace(JWT_RE, REDACTED);
};

export const sanitize = <T>(value: T, depth = 0, seen = new WeakSet<object>()): T => {
  if (depth > MAX_DEPTH) return REDACTED as unknown as T;
  if (value === null || value === undefined) return value;

  if (typeof value === 'string') {
    return sanitizeString(value) as unknown as T;
  }

  if (typeof value !== 'object') return value;

  const obj = value as object;
  if (seen.has(obj)) return REDACTED as unknown as T;
  seen.add(obj);

  if (Array.isArray(value)) {
    const arr = value as unknown[];
    return arr.map((item) => sanitize(item, depth + 1, seen)) as unknown as T;
  }

  if (value instanceof Error) {
    return {
      name: value.name,
      message: sanitizeString(value.message),
      stack: value.stack ? sanitizeString(value.stack) : undefined,
    } as unknown as T;
  }

  const out: Record<string, unknown> = {};
  for (const [k, v] of Object.entries(value as Record<string, unknown>)) {
    if (isSensitiveKey(k)) {
      out[k] = REDACTED;
    } else {
      out[k] = sanitize(v, depth + 1, seen);
    }
  }
  return out as unknown as T;
};
