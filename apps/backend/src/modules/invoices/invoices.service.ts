import { Injectable, NotFoundException, BadRequestException, Logger } from '@nestjs/common';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { InvoiceDocument, LineItem } from './schemas/invoice.schema';
import { CreateInvoiceDto } from './dto/create-invoice.dto';
import { CustomersService } from '../customers/customers.service';
import { InvoiceCreatedEvent, InvoiceSentEvent, InvoicePaidEvent } from '../events/events';
import { formatInvoiceNumber } from '@nagaw/shared';
import { InvoiceRepository } from './repositories/invoice.repository';

@Injectable()
export class InvoicesService {
  private readonly logger = new Logger(InvoicesService.name);

  constructor(
    private readonly invoiceRepository: InvoiceRepository,
    private readonly customersService: CustomersService,
    private readonly eventEmitter: EventEmitter2,
  ) {}

  async create(
    merchantId: string,
    dto: CreateInvoiceDto,
    idempotencyKey?: string,
  ): Promise<InvoiceDocument> {
    if (idempotencyKey) {
      const existing = await this.invoiceRepository.model
        .findOne({ merchantId, idempotencyKey })
        .exec();
      if (existing) return existing as InvoiceDocument;
    }

    const customer = await this.customersService.findById(merchantId, dto.customerId);

    const lineItems: LineItem[] = dto.lineItems.map((item) => ({
      productId: item.productId
        ? (item.productId as unknown as import('mongoose').Types.ObjectId)
        : undefined,
      name: item.name,
      quantity: item.quantity,
      unitPrice: item.unitPrice,
      total: item.quantity * item.unitPrice,
    }));

    const subtotal = lineItems.reduce((sum, item) => sum + item.total, 0);
    const total = subtotal;

    const sequence = await this.invoiceRepository.model.countDocuments({ merchantId });
    const number = formatInvoiceNumber(sequence + 1);

    let invoice: InvoiceDocument;
    try {
      const payload: Record<string, unknown> = {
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
        ...(idempotencyKey ? { idempotencyKey } : {}),
      };
      invoice = await this.invoiceRepository.create(payload);
    } catch (err: unknown) {
      if (idempotencyKey && (err as { code?: number }).code === 11000) {
        const dup = await this.invoiceRepository.model
          .findOne({ merchantId, idempotencyKey })
          .exec();
        if (dup) return dup as InvoiceDocument;
      }
      throw err;
    }

    this.eventEmitter.emit(
      'invoice.created',
      new InvoiceCreatedEvent(
        (invoice._id as { toString(): string }).toString(),
        merchantId,
        customer._id.toString(),
        customer.phone,
        customer.email,
      ),
    );

    return invoice;
  }

  async findAll(
    merchantId: string,
    page = 1,
    limit = 20,
    status?: string,
  ): Promise<{ data: InvoiceDocument[]; total: number }> {
    const filter: Record<string, unknown> = { merchantId, deletedAt: null };
    if (status) filter['status'] = status;
    return this.invoiceRepository.findAll(filter, page, limit, { createdAt: -1 }, 'customerId');
  }

  async findById(merchantId: string, id: string): Promise<InvoiceDocument> {
    const invoice = await this.invoiceRepository.model
      .findOne({ _id: id, merchantId, deletedAt: null })
      .populate('customerId', 'name phone email')
      .exec();
    if (!invoice) throw new NotFoundException('Invoice not found');
    return invoice as InvoiceDocument;
  }

  async findByIdForPdf(id: string): Promise<InvoiceDocument> {
    const invoice = await this.invoiceRepository.model
      .findById(id)
      .populate('customerId', 'name phone email')
      .exec();
    if (!invoice) throw new NotFoundException('Invoice not found');
    return invoice as InvoiceDocument;
  }

  async markAsSent(merchantId: string, id: string, channel: string): Promise<InvoiceDocument> {
    const invoice = await this.findById(merchantId, id);
    if (invoice.status !== 'draft') {
      throw new BadRequestException('Only draft invoices can be sent');
    }

    const saved = await this.invoiceRepository.model
      .findByIdAndUpdate(id, { $set: { status: 'sent' } }, { new: true })
      .exec();
    if (!saved) throw new NotFoundException('Invoice not found');

    this.eventEmitter.emit(
      'invoice.sent',
      new InvoiceSentEvent(
        (saved._id as { toString(): string }).toString(),
        merchantId,
        channel,
        invoice.customerPhone,
      ),
    );

    return saved as InvoiceDocument;
  }

  async markAsPaid(merchantId: string, id: string): Promise<InvoiceDocument> {
    const invoice = await this.findById(merchantId, id);
    if (invoice.status === 'paid') {
      throw new BadRequestException('Invoice is already paid');
    }

    const saved = await this.invoiceRepository.model
      .findByIdAndUpdate(id, { $set: { status: 'paid', paidAt: new Date() } }, { new: true })
      .exec();
    if (!saved) throw new NotFoundException('Invoice not found');

    await this.invoiceRepository.model.db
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

    return saved as InvoiceDocument;
  }

  /**
   * Compensatory transition used when WhatsApp/email dispatch retries all fail.
   * Flips a `sent` invoice back to `failed_to_send` so the merchant sees the
   * failure in the chat instead of a silent error.
   */
  async markAsFailedToSend(
    merchantId: string,
    id: string,
    reason: string,
  ): Promise<InvoiceDocument> {
    const invoice = await this.findById(merchantId, id);
    if (!['sent', 'draft'].includes(invoice.status)) {
      this.logger.warn(
        `Refusing to mark invoice ${id} as failed_to_send (current status=${invoice.status})`,
      );
      return invoice;
    }
    const saved = await this.invoiceRepository.model
      .findByIdAndUpdate(
        id,
        {
          $set: {
            status: 'failed_to_send',
            metadata: { ...(invoice.metadata ?? {}), failedToSendReason: reason },
          },
        },
        { new: true },
      )
      .exec();
    if (!saved) throw new NotFoundException('Invoice not found');
    return saved as InvoiceDocument;
  }

  async cancel(merchantId: string, id: string): Promise<InvoiceDocument> {
    const invoice = await this.findById(merchantId, id);
    if (['paid', 'cancelled'].includes(invoice.status)) {
      throw new BadRequestException(`Cannot cancel invoice with status: ${invoice.status}`);
    }
    const updated = await this.invoiceRepository.update(id, { status: 'cancelled' });
    return updated as InvoiceDocument;
  }

  async softDelete(merchantId: string, id: string): Promise<void> {
    const deleted = await this.invoiceRepository.softDelete(id);
    if (!deleted) throw new NotFoundException('Invoice not found');
  }

  async updatePdfUrl(id: string, pdfUrl: string): Promise<void> {
    await this.invoiceRepository.update(id, { pdfUrl });
  }
}
