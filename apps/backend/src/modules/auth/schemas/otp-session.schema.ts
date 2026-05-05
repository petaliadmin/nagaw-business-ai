import { Prop, Schema, SchemaFactory } from '@nestjs/mongoose';
import { Document } from 'mongoose';

export type OtpSessionDocument = OtpSession & Document;

@Schema({ timestamps: true, collection: 'otp_sessions' })
export class OtpSession {
  @Prop({ required: true })
  phone!: string;

  @Prop({ required: true })
  hashedOtp!: string;

  @Prop({ required: true, expires: 300 })
  expiresAt!: Date;
}

export const OtpSessionSchema = SchemaFactory.createForClass(OtpSession);
OtpSessionSchema.index({ phone: 1 });
