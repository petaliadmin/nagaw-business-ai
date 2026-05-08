import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model, Types } from 'mongoose';
import { Reminder, ReminderDocument } from './schemas/reminder.schema';
import { CreateReminderDto } from './dto/create-reminder.dto';

@Injectable()
export class RemindersService {
  constructor(
    @InjectModel(Reminder.name)
    private readonly reminderModel: Model<ReminderDocument>,
  ) {}

  async findById(id: string): Promise<ReminderDocument | null> {
    return this.reminderModel.findById(id).exec();
  }

  async create(merchantId: string, dto: CreateReminderDto): Promise<ReminderDocument> {
    const reminder = new this.reminderModel({
      merchantId: new Types.ObjectId(merchantId),
      invoiceId: new Types.ObjectId(dto.invoiceId),
      customerId: new Types.ObjectId(dto.customerId),
      customerPhone: dto.customerPhone,
      scheduledAt: new Date(dto.scheduledAt),
      channel: dto.channel ?? 'whatsapp',
      status: 'pending',
    });
    return reminder.save();
  }

  async findPending(): Promise<ReminderDocument[]> {
    return this.reminderModel
      .find({ status: 'pending', scheduledAt: { $lte: new Date() } })
      .sort({ scheduledAt: 1 })
      .exec();
  }

  async findAll(
    merchantId: string,
    page = 1,
    limit = 20,
  ): Promise<{ data: ReminderDocument[]; total: number }> {
    const filter = { merchantId: new Types.ObjectId(merchantId) };
    const skip = (page - 1) * limit;
    const [data, total] = await Promise.all([
      this.reminderModel.find(filter).sort({ scheduledAt: -1 }).skip(skip).limit(limit).exec(),
      this.reminderModel.countDocuments(filter),
    ]);
    return { data, total };
  }

  async markSent(id: string): Promise<ReminderDocument> {
    const reminder = await this.reminderModel
      .findByIdAndUpdate(id, { $set: { status: 'sent', sentAt: new Date() } }, { new: true })
      .exec();
    if (!reminder) throw new NotFoundException('Reminder not found');
    return reminder;
  }

  async markFailed(id: string): Promise<ReminderDocument> {
    const reminder = await this.reminderModel
      .findByIdAndUpdate(id, { $set: { status: 'failed' } }, { new: true })
      .exec();
    if (!reminder) throw new NotFoundException('Reminder not found');
    return reminder;
  }
}
