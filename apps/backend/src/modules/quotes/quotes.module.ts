import { Module } from '@nestjs/common';
import { MongooseModule } from '@nestjs/mongoose';
import { QuotesController } from './quotes.controller';
import { QuotesService } from './quotes.service';
import { Quote, QuoteSchema } from './schemas/quote.schema';
import { CustomersModule } from '../customers/customers.module';
import { QuoteRepository } from './repositories/quote.repository';
import { InvoicesModule } from '../invoices/invoices.module';

@Module({
  imports: [
    MongooseModule.forFeature([{ name: Quote.name, schema: QuoteSchema }]),
    CustomersModule,
    InvoicesModule,
  ],
  controllers: [QuotesController],
  providers: [QuotesService, QuoteRepository],
  exports: [QuotesService, QuoteRepository],
})
export class QuotesModule {}
