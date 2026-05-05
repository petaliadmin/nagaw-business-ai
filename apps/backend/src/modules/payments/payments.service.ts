import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model, Types } from 'mongoose';
import { Payment, PaymentDocument } from './schemas/payment.schema';
import { CreatePaymentDto } from './dto/create-payment.dto';

@Injectable()
export class PaymentsService {
  constructor(
    @InjectModel(Payment.name)
    private readonly paymentModel: Model<PaymentDocument>,
  ) {}

  async create(merchantId: string, dto: CreatePaymentDto): Promise<PaymentDocument> {
    const payment = new this.paymentModel({
      merchantId: new Types.ObjectId(merchantId),
      invoiceId: new Types.ObjectId(dto.invoiceId),
      amount: dto.amount,
      currency: dto.currency ?? 'XOF',
      method: dto.method,
      reference: dto.reference,
      notes: dto.notes,
      paidAt: dto.paidAt ? new Date(dto.paidAt) : new Date(),
    });
    return payment.save();
  }

  async findAll(
    merchantId: string,
    page = 1,
    limit = 20,
  ): Promise<{ data: PaymentDocument[]; total: number }> {
    const filter = { merchantId: new Types.ObjectId(merchantId) };
    const skip = (page - 1) * limit;
    const [data, total] = await Promise.all([
      this.paymentModel
        .find(filter)
        .sort({ paidAt: -1 })
        .skip(skip)
        .limit(limit)
        .populate('invoiceId', 'number total')
        .exec(),
      this.paymentModel.countDocuments(filter),
    ]);
    return { data, total };
  }

  async findByInvoice(
    merchantId: string,
    invoiceId: string,
  ): Promise<PaymentDocument[]> {
    const payments = await this.paymentModel
      .find({
        merchantId: new Types.ObjectId(merchantId),
        invoiceId: new Types.ObjectId(invoiceId),
      })
      .sort({ paidAt: -1 })
      .exec();
    return payments;
  }

  async findById(merchantId: string, id: string): Promise<PaymentDocument> {
    const payment = await this.paymentModel
      .findOne({ _id: id, merchantId: new Types.ObjectId(merchantId) })
      .exec();
    if (!payment) throw new NotFoundException('Payment not found');
    return payment;
  }
}
