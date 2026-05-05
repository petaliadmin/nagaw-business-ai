import { Injectable, NotFoundException, BadRequestException } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model } from 'mongoose';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { Invoice, InvoiceDocument, LineItem } from './schemas/invoice.schema';
import { CreateInvoiceDto } from './dto/create-invoice.dto';
import { CustomersService } from '../customers/customers.service';
import { InvoiceCreatedEvent, InvoiceSentEvent, InvoicePaidEvent } from './events/invoice.events';
import { formatInvoiceNumber } from '@nagaw/shared';

@Injectable()
export class InvoicesService {
  constructor(
    @InjectModel(Invoice.name) private readonly invoiceModel: Model<InvoiceDocument>,
    private readonly customersService: CustomersService,
    private readonly eventEmitter: EventEmitter2,
  ) {}

  async create(merchantId: string, dto: CreateInvoiceDto): Promise<InvoiceDocument> {
    const customer = await this.customersService.findById(merchantId, dto.customerId);

    const lineItems: LineItem[] = dto.lineItems.map((item) => ({
      productId: item.productId ? (item.productId as unknown as import('mongoose').Types.ObjectId) : undefined,
      name: item.name,
      quantity: item.quantity,
      unitPrice: item.unitPrice,
      total: item.quantity * item.unitPrice,
    }));

    const subtotal = lineItems.reduce((sum, item) => sum + item.total, 0);
    const total = subtotal;

    const sequence = await this.invoiceModel.countDocuments({ merchantId });
    const number = formatInvoiceNumber(sequence + 1);

    const invoice = new this.invoiceModel({
      merchantId,
      number,
      customerId: customer._id,
      customerName: customer.name,
      customerPhone: customer.phone,
      lineItems,
      subtotal,
      taxAmount: 0,
      total,
      currency: dto.currency ?? customer.currency ?? 'XOF',
      language: dto.language ?? 'fr',
      dueDate: dto.dueDate ? new Date(dto.dueDate) : undefined,
      status: 'draft',
    });

    const saved = await invoice.save();

    this.eventEmitter.emit(
      'invoice.created',
      new InvoiceCreatedEvent(
        (saved._id as { toString(): string }).toString(),
        merchantId,
      ),
    );

    return saved;
  }

  async findAll(
    merchantId: string,
    page = 1,
    limit = 20,
    status?: string,
  ): Promise<{ data: InvoiceDocument[]; total: number }> {
    const filter: Record<string, unknown> = { merchantId, deletedAt: null };
    if (status) filter['status'] = status;

    const skip = (page - 1) * limit;
    const [data, total] = await Promise.all([
      this.invoiceModel
        .find(filter)
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .populate('customerId', 'name phone')
        .exec(),
      this.invoiceModel.countDocuments(filter),
    ]);
    return { data, total };
  }

  async findById(merchantId: string, id: string): Promise<InvoiceDocument> {
    const invoice = await this.invoiceModel
      .findOne({ _id: id, merchantId, deletedAt: null })
      .populate('customerId', 'name phone email')
      .exec();
    if (!invoice) throw new NotFoundException('Invoice not found');
    return invoice;
  }

  async markAsSent(merchantId: string, id: string, channel: string): Promise<InvoiceDocument> {
    const invoice = await this.findById(merchantId, id);
    if (invoice.status !== 'draft') {
      throw new BadRequestException('Only draft invoices can be sent');
    }

    invoice.status = 'sent';
    const saved = await invoice.save();

    this.eventEmitter.emit(
      'invoice.sent',
      new InvoiceSentEvent(
        (saved._id as { toString(): string }).toString(),
        merchantId,
        channel,
      ),
    );

    return saved;
  }

  async markAsPaid(merchantId: string, id: string): Promise<InvoiceDocument> {
    const invoice = await this.findById(merchantId, id);
    if (invoice.status === 'paid') {
      throw new BadRequestException('Invoice is already paid');
    }

    invoice.status = 'paid';
    invoice.paidAt = new Date();
    const saved = await invoice.save();

    await this.invoiceModel
      .db
      .model('Customer')
      .findByIdAndUpdate(invoice.customerId, {
        $inc: { totalPaid: invoice.total },
      })
      .exec()
      .catch(() => undefined);

    this.eventEmitter.emit(
      'invoice.paid',
      new InvoicePaidEvent(
        (saved._id as { toString(): string }).toString(),
        merchantId,
        invoice.total,
        invoice.currency,
      ),
    );

    return saved;
  }

  async cancel(merchantId: string, id: string): Promise<InvoiceDocument> {
    const invoice = await this.findById(merchantId, id);
    if (['paid', 'cancelled'].includes(invoice.status)) {
      throw new BadRequestException(`Cannot cancel invoice with status: ${invoice.status}`);
    }
    invoice.status = 'cancelled';
    return invoice.save();
  }

  async softDelete(merchantId: string, id: string): Promise<void> {
    const result = await this.invoiceModel
      .findOneAndUpdate(
        { _id: id, merchantId, deletedAt: null },
        { $set: { deletedAt: new Date() } },
      )
      .exec();
    if (!result) throw new NotFoundException('Invoice not found');
  }

  async updatePdfUrl(id: string, pdfUrl: string): Promise<void> {
    await this.invoiceModel.findByIdAndUpdate(id, { $set: { pdfUrl } }).exec();
  }
}
