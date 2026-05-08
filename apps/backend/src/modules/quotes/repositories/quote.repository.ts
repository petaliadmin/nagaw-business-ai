import { Injectable } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model } from 'mongoose';
import { BaseRepository } from '../../common/repositories/base.repository';
import { Quote, QuoteDocument } from '../schemas/quote.schema';

@Injectable()
export class QuoteRepository extends BaseRepository<QuoteDocument> {
  constructor(@InjectModel(Quote.name) private readonly quoteModel: Model<QuoteDocument>) {
    super(quoteModel);
  }
}
