export interface JwtPayload {
  sub: string;
  merchantId: string;
  phone: string;
  email?: string;
  iat?: number;
  exp?: number;
}
