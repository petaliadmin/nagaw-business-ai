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
  ): Promise<{ data: AuditLogDocument[]; total: number }> {
    const filter = { merchantId: new Types.ObjectId(merchantId) };
    const skip = (page - 1) * limit;
    const [data, total] = await Promise.all([
      this.auditLogModel
        .find(filter)
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .exec(),
      this.auditLogModel.countDocuments(filter),
    ]);
    return { data, total };
  }
}
