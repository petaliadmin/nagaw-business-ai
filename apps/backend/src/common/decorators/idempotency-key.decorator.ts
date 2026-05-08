import { BadRequestException, createParamDecorator, ExecutionContext } from '@nestjs/common';
import { Request } from 'express';

const UUID_V4 = /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export const IdempotencyKey = createParamDecorator(
  (required: boolean | undefined, ctx: ExecutionContext): string | undefined => {
    const req = ctx.switchToHttp().getRequest<Request>();
    const raw = req.headers['idempotency-key'];
    const key = Array.isArray(raw) ? raw[0] : raw;

    if (!key) {
      if (required) {
        throw new BadRequestException('Idempotency-Key header is required');
      }
      return undefined;
    }

    if (!UUID_V4.test(key)) {
      throw new BadRequestException('Idempotency-Key must be a valid UUID v4');
    }

    return key;
  },
);
