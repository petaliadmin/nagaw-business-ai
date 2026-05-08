import { Processor, Process } from '@nestjs/bull';
import { Logger } from '@nestjs/common';
import { Job } from 'bull';
import { PdfService } from '../../pdf/pdf.service';
import { InvoicesService } from '../../invoices/invoices.service';
import { QuotesService } from '../../quotes/quotes.service';

@Processor('pdf-generate')
export class PdfProcessor {
  private readonly logger = new Logger(PdfProcessor.name);

  constructor(
    private readonly pdfService: PdfService,
    private readonly invoicesService: InvoicesService,
    private readonly quotesService: QuotesService,
  ) {}

  @Process('invoice')
  async generateInvoicePdf(job: Job<{ invoiceId: string }>) {
    const { invoiceId } = job.data;
    this.logger.log(`Generating PDF for invoice ${invoiceId}`);

    try {
      const invoice = await this.invoicesService.findByIdForPdf(invoiceId);
      const pdfBuffer = await this.pdfService.generateInvoicePdf(invoice);
      this.logger.log(`Invoice PDF generated: ${pdfBuffer.length} bytes`);
      return { success: true, size: pdfBuffer.length };
    } catch (error) {
      this.logger.error(
        `Failed to generate PDF for invoice ${invoiceId}: ${(error as Error).message}`,
      );
      throw error;
    }
  }

  @Process('quote')
  async generateQuotePdf(job: Job<{ quoteId: string }>) {
    const { quoteId } = job.data;
    this.logger.log(`Generating PDF for quote ${quoteId}`);

    try {
      const quote = await this.quotesService.findByIdForPdf(quoteId);
      const pdfBuffer = await this.pdfService.generateQuotePdf(quote);
      this.logger.log(`Quote PDF generated: ${pdfBuffer.length} bytes`);
      return { success: true, size: pdfBuffer.length };
    } catch (error) {
      this.logger.error(`Failed to generate PDF for quote ${quoteId}: ${(error as Error).message}`);
      throw error;
    }
  }
}
