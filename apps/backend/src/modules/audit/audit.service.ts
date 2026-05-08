import { Injectable } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model, Types } from 'mongoose';
import { AuditLog, AuditLogDocument } from './schemas/audit-log.schema';

export interface AuditLogParams {
  merchantId: string;
  action: string;
  details: Record<string, unknown>;
}

@Injectable()
export class AuditService {
  constructor(
    @InjectModel(AuditLog.name)
    private readonly auditLogModel: Model<AuditLogDocument>,
  ) {}

  async log(params: AuditLogParams): Promise<AuditLogDocument> {
    const entry = new this.auditLogModel({
      merchantId: new Types.ObjectId(params.merchantId),
      action: params.action,
      details: params.details,
    });
    return entry.save();
  }

  async findByMerchant(
    merchantId: string,
    page = 1,
    limit = 50,
    opts: { from?: Date; to?: Date; action?: string } = {},
  ): Promise<{ data: AuditLogDocument[]; total: number; page: number; limit: number }> {
    const filter: Record<string, unknown> = {
      merchantId: new Types.ObjectId(merchantId),
    };
    if (opts.action) filter['action'] = opts.action;
    if (opts.from || opts.to) {
      const range: Record<string, Date> = {};
      if (opts.from) range['$gte'] = opts.from;
      if (opts.to) range['$lte'] = opts.to;
      filter['createdAt'] = range;
    }
    const safeLimit = Math.min(Math.max(limit, 1), 200);
    const safePage = Math.max(page, 1);
    const skip = (safePage - 1) * safeLimit;
    const [data, total] = await Promise.all([
      this.auditLogModel.find(filter).sort({ createdAt: -1 }).skip(skip).limit(safeLimit).exec(),
      this.auditLogModel.countDocuments(filter),
    ]);
    return { data, total, page: safePage, limit: safeLimit };
  }
}
