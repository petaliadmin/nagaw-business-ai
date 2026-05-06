import { Injectable, NotFoundException, BadRequestException } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model } from 'mongoose';
import { Quote, QuoteDocument, QuoteLineItem } from './schemas/quote.schema';
import { CreateQuoteDto } from './dto/create-quote.dto';
import { CustomersService } from '../customers/customers.service';
import { formatQuoteNumber } from '@nagaw/shared';

@Injectable()
export class QuotesService {
  constructor(
    @InjectModel(Quote.name) private readonly quoteModel: Model<QuoteDocument>,
    private readonly customersService: CustomersService,
  ) {}

  async create(merchantId: string, dto: CreateQuoteDto): Promise<QuoteDocument> {
    const customer = await this.customersService.findById(merchantId, dto.customerId);

    const lineItems: QuoteLineItem[] = dto.lineItems.map((item) => ({
      productId: item.productId ? (item.productId as unknown as import('mongoose').Types.ObjectId) : undefined,
      name: item.name,
      quantity: item.quantity,
      unitPrice: item.unitPrice,
      total: item.quantity * item.unitPrice,
    }));

    const subtotal = lineItems.reduce((sum, item) => sum + item.total, 0);
    const total = subtotal;

    const sequence = await this.quoteModel.countDocuments({ merchantId });
    const number = formatQuoteNumber(sequence + 1);

    const quote = new this.quoteModel({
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
    });

    return quote.save();
  }

  async findAll(
    merchantId: string,
    page = 1,
    limit = 20,
    status?: string,
  ): Promise<{ data: QuoteDocument[]; total: number }> {
    const filter: Record<string, unknown> = { merchantId, deletedAt: null };
    if (status) filter['status'] = status;

    const skip = (page - 1) * limit;
    const [data, total] = await Promise.all([
      this.quoteModel
        .find(filter)
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .populate('customerId', 'name phone')
        .exec(),
      this.quoteModel.countDocuments(filter),
    ]);
    return { data, total };
  }

  async findById(merchantId: string, id: string): Promise<QuoteDocument> {
    const quote = await this.quoteModel
      .findOne({ _id: id, merchantId, deletedAt: null })
      .populate('customerId', 'name phone email')
      .exec();
    if (!quote) throw new NotFoundException('Quote not found');
    return quote;
  }

  async markAsSent(merchantId: string, id: string): Promise<QuoteDocument> {
    const quote = await this.findById(merchantId, id);
    if (quote.status !== 'draft') {
      throw new BadRequestException('Only draft quotes can be sent');
    }
    quote.status = 'sent';
    return quote.save();
  }

  async accept(merchantId: string, id: string): Promise<QuoteDocument> {
    const quote = await this.findById(merchantId, id);
    if (!['sent', 'draft'].includes(quote.status)) {
      throw new BadRequestException(`Cannot accept quote with status: ${quote.status}`);
    }
    quote.status = 'accepted';
    return quote.save();
  }

  async reject(merchantId: string, id: string): Promise<QuoteDocument> {
    const quote = await this.findById(merchantId, id);
    if (['accepted', 'rejected'].includes(quote.status)) {
      throw new BadRequestException(`Cannot reject quote with status: ${quote.status}`);
    }
    quote.status = 'rejected';
    return quote.save();
  }

  async softDelete(merchantId: string, id: string): Promise<void> {
    const result = await this.quoteModel
      .findOneAndUpdate(
        { _id: id, merchantId, deletedAt: null },
        { $set: { deletedAt: new Date() } },
      )
      .exec();
    if (!result) throw new NotFoundException('Quote not found');
  }

  async updatePdfUrl(id: string, pdfUrl: string): Promise<void> {
    await this.quoteModel.findByIdAndUpdate(id, { $set: { pdfUrl } }).exec();
  }
}
