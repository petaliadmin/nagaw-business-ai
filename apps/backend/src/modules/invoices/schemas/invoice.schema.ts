import { Prop, Schema, SchemaFactory } from '@nestjs/mongoose';
import { Document, Types } from 'mongoose';

export type InvoiceDocument = Invoice & Document;

export class LineItem {
  productId?: Types.ObjectId;
  name!: string;
  quantity!: number;
  unitPrice!: number;
  total!: number;
}

@Schema({ timestamps: true, collection: 'invoices', optimisticConcurrency: true })
export class Invoice {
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
  lineItems!: LineItem[];

  @Prop({ required: true, min: 0 })
  subtotal!: number;

  @Prop({ default: 0 })
  taxAmount!: number;

  @Prop({ required: true, min: 0 })
  total!: number;

  @Prop({ default: 'XOF' })
  currency!: string;

  @Prop({
    default: 'draft',
    enum: ['draft', 'sent', 'paid', 'overdue', 'cancelled', 'failed_to_send'],
  })
  status!: string;

  @Prop()
  dueDate?: Date;

  @Prop()
  paidAt?: Date;

  @Prop()
  pdfUrl?: string;

  @Prop({ default: 'fr', enum: ['fr', 'wo'] })
  language!: string;

  @Prop({ type: Object })
  metadata?: Record<string, unknown>;

  @Prop({ type: String })
  idempotencyKey?: string;

  @Prop({ type: Date, default: null })
  deletedAt?: Date | null;
}

export const InvoiceSchema = SchemaFactory.createForClass(Invoice);
InvoiceSchema.index({ merchantId: 1, createdAt: -1 });
InvoiceSchema.index({ merchantId: 1, status: 1 });
InvoiceSchema.index({ number: 1 }, { unique: true });
InvoiceSchema.index({ merchantId: 1, customerId: 1 });
InvoiceSchema.index(
  { merchantId: 1, idempotencyKey: 1 },
  { unique: true, sparse: true, partialFilterExpression: { idempotencyKey: { $type: 'string' } } },
);
