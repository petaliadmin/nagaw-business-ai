import { Prop, Schema, SchemaFactory } from '@nestjs/mongoose';
import { Document, Types } from 'mongoose';

export type CustomerDocument = Customer & Document;

@Schema({ timestamps: true, collection: 'customers' })
export class Customer {
  @Prop({ required: true, type: Types.ObjectId, ref: 'User' })
  merchantId!: Types.ObjectId;

  @Prop({ required: true })
  name!: string;

  @Prop()
  phone?: string;

  @Prop()
  email?: string;

  @Prop()
  address?: string;

  @Prop({ default: 'XOF' })
  currency!: string;

  @Prop({ default: 0 })
  totalInvoiced!: number;

  @Prop({ default: 0 })
  totalPaid!: number;

  @Prop({ default: 'whatsapp', enum: ['whatsapp', 'email', 'sms'] })
  preferredChannel!: string;

  @Prop({ type: Date, default: null })
  deletedAt?: Date | null;
}

export const CustomerSchema = SchemaFactory.createForClass(Customer);
CustomerSchema.index({ merchantId: 1, phone: 1 });
CustomerSchema.index({ merchantId: 1, name: 'text' });
CustomerSchema.index({ merchantId: 1, deletedAt: 1 });
