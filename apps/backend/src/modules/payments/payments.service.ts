import {
  BadRequestException,
  Injectable,
  Logger,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { Model, Types } from 'mongoose';
import { Payment, PaymentDocument } from './schemas/payment.schema';
import { CreatePaymentDto } from './dto/create-payment.dto';
import { InitiatePaymentDto } from './dto/initiate-payment.dto';
import { PaymentProviderRegistry } from './providers/provider-registry';
import { NormalizedWebhookEvent } from './providers/payment-provider.interface';
import { InvoicesService } from '../invoices/invoices.service';
import { InvoicePaidEvent } from '../events/events';

export interface InitiatePaymentResponse {
  paymentId: string;
  provider: string;
  providerReference: string;
  checkoutUrl?: string;
  status: string;
}

@Injectable()
export class PaymentsService {
  private readonly logger = new Logger(PaymentsService.name);

  constructor(
    @InjectModel(Payment.name)
    private readonly paymentModel: Model<PaymentDocument>,
    private readonly providers: PaymentProviderRegistry,
    private readonly invoicesService: InvoicesService,
    private readonly eventEmitter: EventEmitter2,
  ) {}

  async create(merchantId: string, dto: CreatePaymentDto): Promise<PaymentDocument> {
    const payment = new this.paymentModel({
      merchantId: new Types.ObjectId(merchantId),
      invoiceId: new Types.ObjectId(dto.invoiceId),
      amount: dto.amount,
      currency: dto.currency ?? 'XOF',
      method: dto.method,
      status: 'succeeded',
      reference: dto.reference,
      notes: dto.notes,
      paidAt: dto.paidAt ? new Date(dto.paidAt) : new Date(),
    });
    return payment.save();
  }

  async initiate(merchantId: string, dto: InitiatePaymentDto): Promise<InitiatePaymentResponse> {
    const invoice = await this.invoicesService.findById(merchantId, dto.invoiceId);
    if (invoice.status === 'paid') {
      throw new BadRequestException('Invoice is already paid');
    }

    const provider = this.providers.get(dto.provider);

    const payment = await this.paymentModel.create({
      merchantId: new Types.ObjectId(merchantId),
      invoiceId: invoice._id,
      amount: invoice.total,
      currency: invoice.currency,
      method: 'mobile_money',
      provider: dto.provider,
      status: 'pending',
      paidAt: new Date(),
    });

    const result = await provider.initiate({
      paymentId: payment._id.toString(),
      invoiceId: invoice._id.toString(),
      merchantId,
      amount: invoice.total,
      currency: invoice.currency,
      customerPhone: dto.customerPhone ?? invoice.customerPhone,
      customerName: invoice.customerName,
      description: dto.description,
    });

    payment.providerReference = result.providerReference;
    payment.checkoutUrl = result.checkoutUrl;
    payment.status = result.status;
    payment.providerPayload = result.raw;
    await payment.save();

    return {
      paymentId: payment._id.toString(),
      provider: dto.provider,
      providerReference: result.providerReference,
      checkoutUrl: result.checkoutUrl,
      status: result.status,
    };
  }

  async handleWebhook(
    providerName: string,
    rawBody: string,
    signature: string | undefined,
    payload: Record<string, unknown>,
  ): Promise<{ received: boolean; paymentId?: string; status?: string }> {
    const provider = this.providers.get(providerName);

    if (!provider.verifySignature(rawBody, signature)) {
      this.logger.warn(`Webhook signature verification failed for ${providerName}`);
      throw new UnauthorizedException('Invalid webhook signature');
    }

    const event = provider.parseWebhook(payload);
    const payment = await this.findByWebhookEvent(providerName, event);

    if (!payment) {
      this.logger.warn(
        `Webhook for unknown payment: ${providerName} ref=${event.providerReference}`,
      );
      return { received: true };
    }

    return this.applyWebhookEvent(payment, event);
  }

  private async findByWebhookEvent(
    providerName: string,
    event: NormalizedWebhookEvent,
  ): Promise<PaymentDocument | null> {
    if (event.paymentId && Types.ObjectId.isValid(event.paymentId)) {
      const byId = await this.paymentModel.findById(event.paymentId).exec();
      if (byId) return byId;
    }
    if (event.providerReference) {
      return this.paymentModel
        .findOne({
          provider: providerName,
          providerReference: event.providerReference,
        })
        .exec();
    }
    return null;
  }

  private async applyWebhookEvent(
    payment: PaymentDocument,
    event: NormalizedWebhookEvent,
  ): Promise<{ received: boolean; paymentId: string; status: string }> {
    const wasFinal = ['succeeded', 'failed', 'cancelled'].includes(payment.status);
    if (wasFinal) {
      return {
        received: true,
        paymentId: payment._id.toString(),
        status: payment.status,
      };
    }

    payment.status = event.status;
    if (event.paidAt) payment.paidAt = event.paidAt;
    if (event.failureReason) payment.failureReason = event.failureReason;
    payment.providerPayload = { ...payment.providerPayload, webhook: event.raw };
    await payment.save();

    if (event.status === 'succeeded') {
      try {
        await this.invoicesService.markAsPaid(
          payment.merchantId.toString(),
          payment.invoiceId.toString(),
        );
      } catch (err) {
        this.logger.warn(
          `markAsPaid skipped for invoice ${String(payment.invoiceId)}: ${(err as Error).message}`,
        );
      }
      this.eventEmitter.emit(
        'invoice.paid',
        new InvoicePaidEvent(
          payment.invoiceId.toString(),
          payment.merchantId.toString(),
          payment.amount,
          payment.currency,
        ),
      );
    }

    return {
      received: true,
      paymentId: payment._id.toString(),
      status: payment.status,
    };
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

  async findByInvoice(merchantId: string, invoiceId: string): Promise<PaymentDocument[]> {
    return this.paymentModel
      .find({
        merchantId: new Types.ObjectId(merchantId),
        invoiceId: new Types.ObjectId(invoiceId),
      })
      .sort({ paidAt: -1 })
      .exec();
  }

  async findById(merchantId: string, id: string): Promise<PaymentDocument> {
    const payment = await this.paymentModel
      .findOne({ _id: id, merchantId: new Types.ObjectId(merchantId) })
      .exec();
    if (!payment) throw new NotFoundException('Payment not found');
    return payment;
  }
}
