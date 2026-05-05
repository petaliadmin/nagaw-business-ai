import { Prop, Schema, SchemaFactory } from '@nestjs/mongoose';
import { Document } from 'mongoose';

export type UserDocument = User & Document;

@Schema({ timestamps: true, collection: 'users' })
export class User {
  @Prop({ unique: true, sparse: true })
  phone!: string;

  @Prop({ unique: true, sparse: true })
  email?: string;

  @Prop()
  name?: string;

  @Prop()
  businessName?: string;

  @Prop({ default: 'XOF' })
  defaultCurrency!: string;

  @Prop({ default: 'fr', enum: ['fr', 'wo'] })
  preferredLanguage!: string;

  @Prop({ default: false })
  isVerified!: boolean;

  @Prop({ default: true })
  isActive!: boolean;

  @Prop({ default: null })
  deletedAt?: Date | null;
}

export const UserSchema = SchemaFactory.createForClass(User);
UserSchema.index({ phone: 1 }, { unique: true, sparse: true });
UserSchema.index({ email: 1 }, { unique: true, sparse: true });
UserSchema.index({ deletedAt: 1 });
