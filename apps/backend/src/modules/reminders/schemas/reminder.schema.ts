import { Prop, Schema, SchemaFactory } from '@nestjs/mongoose';
import { Document, Types } from 'mongoose';

export type ReminderDocument = Reminder & Document;

export type ReminderStatus = 'pending' | 'sent' | 'failed';
export type ReminderChannel = 'whatsapp' | 'email' | 'sms';

@Schema({ timestamps: true, collection: 'reminders' })
export class Reminder {
  @Prop({ required: true, type: Types.ObjectId, ref: 'User' })
  merchantId!: Types.ObjectId;

  @Prop({ required: true, type: Types.ObjectId, ref: 'Invoice' })
  invoiceId!: Types.ObjectId;

  @Prop({ required: true, type: Types.ObjectId, ref: 'Customer' })
  customerId!: Types.ObjectId;

  @Prop()
  customerPhone?: string;

  @Prop({ required: true })
  scheduledAt!: Date;

  @Prop()
  sentAt?: Date;

  @Prop({
    required: true,
    default: 'pending',
    enum: ['pending', 'sent', 'failed'],
  })
  status!: ReminderStatus;

  @Prop({
    required: true,
    default: 'whatsapp',
    enum: ['whatsapp', 'email', 'sms'],
  })
  channel!: ReminderChannel;
}

export const ReminderSchema = SchemaFactory.createForClass(Reminder);

ReminderSchema.index({ merchantId: 1, createdAt: -1 });
ReminderSchema.index({ merchantId: 1, invoiceId: 1 });
ReminderSchema.index({ status: 1, scheduledAt: 1 });
