import { Module } from '@nestjs/common';
import { MongooseModule } from '@nestjs/mongoose';
import { DashboardController } from './dashboard.controller';
import { DashboardService } from './dashboard.service';
import { Invoice, InvoiceSchema } from '../invoices/schemas/invoice.schema';
import { Customer, CustomerSchema } from '../customers/schemas/customer.schema';
import { Quote, QuoteSchema } from '../quotes/schemas/quote.schema';

@Module({
  imports: [
    MongooseModule.forFeature([
      { name: Invoice.name, schema: InvoiceSchema },
      { name: Customer.name, schema: CustomerSchema },
      { name: Quote.name, schema: QuoteSchema },
    ]),
  ],
  controllers: [DashboardController],
  providers: [DashboardService],
})
export class DashboardModule {}
