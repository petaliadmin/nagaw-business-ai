import { Injectable, NotFoundException, BadRequestException } from '@nestjs/common';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { QuoteDocument, QuoteLineItem } from './schemas/quote.schema';
import { CreateQuoteDto } from './dto/create-quote.dto';
import { CustomersService } from '../customers/customers.service';
import { QuoteCreatedEvent, QuoteSentEvent } from '../events/events';
import { formatQuoteNumber } from '@nagaw/shared';
import { QuoteRepository } from './repositories/quote.repository';
import { InvoicesService } from '../invoices/invoices.service';
import { InvoiceDocument } from '../invoices/schemas/invoice.schema';

@Injectable()
export class QuotesService {
  constructor(
    private readonly quoteRepository: QuoteRepository,
    private readonly customersService: CustomersService,
    private readonly eventEmitter: EventEmitter2,
    private readonly invoicesService: InvoicesService,
  ) {}

  async convertToInvoice(merchantId: string, id: string): Promise<InvoiceDocument> {
    const quote = await this.findById(merchantId, id);
    if (['rejected', 'expired'].includes(quote.status)) {
      throw new BadRequestException(`Cannot convert quote with status: ${quote.status}`);
    }

    const invoice = await this.invoicesService.create(merchantId, {
      customerId: quote.customerId.toString(),
      lineItems: quote.lineItems.map((item) => ({
        productId: item.productId?.toString(),
        name: item.name,
        quantity: item.quantity,
        unitPrice: item.unitPrice,
      })),
      currency: quote.currency,
      language: quote.language as 'fr' | 'wo',
    });

    if (quote.status !== 'accepted') {
      await this.quoteRepository.update(id, { status: 'accepted' });
    }

    return invoice;
  }

  async create(
    merchantId: string,
    dto: CreateQuoteDto,
    idempotencyKey?: string,
  ): Promise<QuoteDocument> {
    if (idempotencyKey) {
      const existing = await this.quoteRepository.model
        .findOne({ merchantId, idempotencyKey })
        .exec();
      if (existing) return existing as QuoteDocument;
    }

    const customer = await this.customersService.findById(merchantId, dto.customerId);

    const lineItems: QuoteLineItem[] = dto.lineItems.map((item) => ({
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

    const sequence = await this.quoteRepository.model.countDocuments({ merchantId });
    const number = formatQuoteNumber(sequence + 1);

    let quote: QuoteDocument;
    try {
      quote = await this.quoteRepository.create({
        merchantId,
        number,
        customerId: customer._id,
        customerName: customer.name,
        customerPhone: customer.phone,
        lineItems,
        subtotal,
        total,
        currency: dto.currency ?? 'XOF',
        language: dto.language ?? 'fr',
        validUntil: dto.validUntil ? new Date(dto.validUntil) : undefined,
        status: 'draft',
        ...(idempotencyKey ? { idempotencyKey } : {}),
      });
    } catch (err: unknown) {
      if (idempotencyKey && (err as { code?: number }).code === 11000) {
        const dup = await this.quoteRepository.model.findOne({ merchantId, idempotencyKey }).exec();
        if (dup) return dup as QuoteDocument;
      }
      throw err;
    }

    this.eventEmitter.emit(
      'quote.created',
      new QuoteCreatedEvent(
        (quote._id as { toString(): string }).toString(),
        merchantId,
        customer._id.toString(),
        customer.phone,
        customer.email,
      ),
    );

    return quote;
  }

  async findAll(
    merchantId: string,
    page = 1,
    limit = 20,
    status?: string,
  ): Promise<{ data: QuoteDocument[]; total: number }> {
    const filter: Record<string, unknown> = { merchantId, deletedAt: null };
    if (status) filter['status'] = status;
    return this.quoteRepository.findAll(filter, page, limit, { createdAt: -1 }, 'customerId');
  }

  async findById(merchantId: string, id: string): Promise<QuoteDocument> {
    const quote = await this.quoteRepository.model
      .findOne({ _id: id, merchantId, deletedAt: null })
      .populate('customerId', 'name phone email')
      .exec();
    if (!quote) throw new NotFoundException('Quote not found');
    return quote as QuoteDocument;
  }

  async findByIdForPdf(id: string): Promise<QuoteDocument> {
    const quote = await this.quoteRepository.model
      .findById(id)
      .populate('customerId', 'name phone email')
      .exec();
    if (!quote) throw new NotFoundException('Quote not found');
    return quote as QuoteDocument;
  }

  async markAsSent(merchantId: string, id: string): Promise<QuoteDocument> {
    const quote = await this.findById(merchantId, id);
    if (quote.status !== 'draft') {
      throw new BadRequestException('Only draft quotes can be sent');
    }
    const saved = await this.quoteRepository.model
      .findByIdAndUpdate(id, { $set: { status: 'sent' } }, { new: true })
      .exec();
    if (!saved) throw new NotFoundException('Quote not found');

    this.eventEmitter.emit(
      'quote.sent',
      new QuoteSentEvent(
        (saved._id as { toString(): string }).toString(),
        merchantId,
        saved.customerId.toString(),
        saved.customerPhone,
        undefined,
      ),
    );

    return saved as QuoteDocument;
  }

  async accept(merchantId: string, id: string): Promise<QuoteDocument> {
    const quote = await this.findById(merchantId, id);
    if (!['sent', 'draft'].includes(quote.status)) {
      throw new BadRequestException(`Cannot accept quote with status: ${quote.status}`);
    }
    const updated = await this.quoteRepository.update(id, { status: 'accepted' });
    return updated as QuoteDocument;
  }

  async reject(merchantId: string, id: string): Promise<QuoteDocument> {
    const quote = await this.findById(merchantId, id);
    if (['accepted', 'rejected'].includes(quote.status)) {
      throw new BadRequestException(`Cannot reject quote with status: ${quote.status}`);
    }
    const updated = await this.quoteRepository.update(id, { status: 'rejected' });
    return updated as QuoteDocument;
  }

  async softDelete(merchantId: string, id: string): Promise<void> {
    const deleted = await this.quoteRepository.softDelete(id);
    if (!deleted) throw new NotFoundException('Quote not found');
  }

  async updatePdfUrl(id: string, pdfUrl: string): Promise<void> {
    await this.quoteRepository.update(id, { pdfUrl });
  }
}
