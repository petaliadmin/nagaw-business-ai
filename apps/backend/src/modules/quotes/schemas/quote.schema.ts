import { Prop, Schema, SchemaFactory } from '@nestjs/mongoose';
import { Document, Types } from 'mongoose';

export type QuoteDocument = Quote & Document;

export type QuoteStatus = 'draft' | 'sent' | 'accepted' | 'rejected' | 'expired';

export class QuoteLineItem {
  productId?: Types.ObjectId;
  name!: string;
  quantity!: number;
  unitPrice!: number;
  total!: number;
}

@Schema({ timestamps: true, collection: 'quotes', optimisticConcurrency: true })
export class Quote {
  @Prop({ required: true, type: Types.ObjectId, ref: 'User' })
  merchantId!: Types.ObjectId;

  @Prop({ required: true })
  number!: string;

  @Prop({ required: true, type: Types.ObjectId, ref: 'Customer' })
  customerId!: Types.ObjectId;

  @Prop({ required: true })
  customerName!: string;

  @Prop()
  customerPhone?: string;

  @Prop({ type: [Object], default: [] })
  lineItems!: QuoteLineItem[];

  @Prop({ required: true, min: 0 })
  subtotal!: number;

  @Prop({ required: true, min: 0 })
  total!: number;

  @Prop({ default: 'XOF' })
  currency!: string;

  @Prop({
    default: 'draft',
    enum: ['draft', 'sent', 'accepted', 'rejected', 'expired'],
  })
  status!: QuoteStatus;

  @Prop()
  validUntil?: Date;

  @Prop()
  pdfUrl?: string;

  @Prop({ default: 'fr', enum: ['fr', 'wo'] })
  language!: string;

  @Prop({ type: String })
  idempotencyKey?: string;

  @Prop({ type: Date, default: null })
  deletedAt?: Date | null;
}

export const QuoteSchema = SchemaFactory.createForClass(Quote);

QuoteSchema.index({ merchantId: 1, createdAt: -1 });
QuoteSchema.index({ merchantId: 1, status: 1 });
QuoteSchema.index({ number: 1 }, { unique: true });
QuoteSchema.index({ merchantId: 1, customerId: 1 });
QuoteSchema.index(
  { merchantId: 1, idempotencyKey: 1 },
  { unique: true, sparse: true, partialFilterExpression: { idempotencyKey: { $type: 'string' } } },
);
