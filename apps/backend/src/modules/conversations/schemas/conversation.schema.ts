import { Prop, Schema, SchemaFactory } from '@nestjs/mongoose';
import { Document, Types } from 'mongoose';

export type ConversationDocument = Conversation & Document;

export class Message {
  role!: 'user' | 'assistant';
  content!: string;
  timestamp!: Date;
  intent?: string;
  metadata?: Record<string, unknown>;
}

@Schema({ timestamps: true, collection: 'conversations' })
export class Conversation {
  @Prop({ required: true, type: Types.ObjectId, ref: 'User' })
  merchantId!: Types.ObjectId;

  @Prop({ required: true })
  sessionId!: string;

  @Prop({ type: [Object], default: [] })
  messages!: Message[];

  @Prop({ default: 'active', enum: ['active', 'completed', 'expired'] })
  status!: string;

  @Prop()
  lastIntent?: string;

  @Prop({ type: Object })
  pendingAction?: Record<string, unknown>;

  @Prop({ default: 0 })
  consecutiveClarifications!: number;
}

export const ConversationSchema = SchemaFactory.createForClass(Conversation);
ConversationSchema.index({ merchantId: 1, sessionId: 1 }, { unique: true });
ConversationSchema.index({ merchantId: 1, createdAt: -1 });
ConversationSchema.index({ updatedAt: 1 }, { expireAfterSeconds: 86400 });
