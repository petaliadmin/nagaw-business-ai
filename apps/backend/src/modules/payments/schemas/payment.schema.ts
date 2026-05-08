import { Prop, Schema, SchemaFactory } from '@nestjs/mongoose';
import { Document, Types } from 'mongoose';

export type PaymentDocument = Payment & Document;

export type PaymentMethod = 'cash' | 'mobile_money' | 'bank_transfer' | 'cheque';
export type PaymentProviderName = 'wave' | 'orange_money' | 'mock';
export type PaymentStatus = 'pending' | 'processing' | 'succeeded' | 'failed' | 'cancelled';

@Schema({ timestamps: true, collection: 'payments' })
export class Payment {
  @Prop({ required: true, type: Types.ObjectId, ref: 'User' })
  merchantId!: Types.ObjectId;

  @Prop({ required: true, type: Types.ObjectId, ref: 'Invoice' })
  invoiceId!: Types.ObjectId;

  @Prop({ required: true, min: 0 })
  amount!: number;

  @Prop({ required: true, default: 'XOF' })
  currency!: string;

  @Prop({
    required: true,
    enum: ['cash', 'mobile_money', 'bank_transfer', 'cheque'],
  })
  method!: PaymentMethod;

  @Prop({ enum: ['wave', 'orange_money', 'mock'] })
  provider?: PaymentProviderName;

  @Prop({
    enum: ['pending', 'processing', 'succeeded', 'failed', 'cancelled'],
    default: 'succeeded',
  })
  status!: PaymentStatus;

  @Prop()
  providerReference?: string;

  @Prop()
  checkoutUrl?: string;

  @Prop()
  reference?: string;

  @Prop()
  notes?: string;

  @Prop({ type: Object })
  providerPayload?: Record<string, unknown>;

  @Prop()
  failureReason?: string;

  @Prop({ required: true, default: () => new Date() })
  paidAt!: Date;
}

export const PaymentSchema = SchemaFactory.createForClass(Payment);

PaymentSchema.index({ merchantId: 1, createdAt: -1 });
PaymentSchema.index({ merchantId: 1, invoiceId: 1 });
PaymentSchema.index(
  { provider: 1, providerReference: 1 },
  {
    unique: true,
    sparse: true,
    partialFilterExpression: { providerReference: { $type: 'string' } },
  },
);
