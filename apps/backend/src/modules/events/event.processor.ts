import { Logger, OnModuleInit } from '@nestjs/common';
import { OnEvent } from '@nestjs/event-emitter';
import { InjectQueue } from '@nestjs/bull';
import { Queue } from 'bull';
import { InvoicesService } from '../invoices/invoices.service';
import { InvoiceSendFailedEvent } from './events';

export class EventProcessor implements OnModuleInit {
  private readonly logger = new Logger(EventProcessor.name);

  constructor(
    @InjectQueue('pdf-generate')
    private readonly pdfQueue: Queue,
    @InjectQueue('reminders')
    private readonly remindersQueue: Queue,
    @InjectQueue('whatsapp-send')
    private readonly whatsappQueue: Queue,
    @InjectQueue('email-send')
    private readonly emailQueue: Queue,
    private readonly invoicesService: InvoicesService,
  ) {}

  onModuleInit() {
    this.logger.log('Event processor initialized');
  }

  @OnEvent('invoice.created')
  async handleInvoiceCreated(event: { invoiceId: string }) {
    this.logger.log(`Invoice created event: ${event.invoiceId}`);
    await this.pdfQueue.add(
      'invoice',
      { invoiceId: event.invoiceId },
      { jobId: `pdf-invoice-${event.invoiceId}` },
    );
  }

  @OnEvent('invoice.sent')
  async handleInvoiceSent(event: {
    invoiceId: string;
    merchantId: string;
    channel: string;
    customerPhone?: string;
  }) {
    this.logger.log(`Invoice sent event: ${event.invoiceId} via ${event.channel}`);
    const message = `Votre facture ${event.invoiceId} a été envoyée. Merci de votre confiance.`;

    if (event.channel === 'whatsapp' && event.customerPhone) {
      // Pass invoiceId/merchantId on the job so the worker can emit a
      // compensatory event if every retry fails.
      await this.whatsappQueue.add(
        'message',
        {
          to: event.customerPhone,
          message,
          invoiceId: event.invoiceId,
          merchantId: event.merchantId,
        },
        { attempts: 3, backoff: { type: 'exponential', delay: 60_000 } },
      );
    }
  }

  /**
   * Compensatory handler — flips the invoice to `failed_to_send` after
   * every retry of the WhatsApp dispatch has been exhausted.
   */
  @OnEvent('invoice.send_failed')
  async handleInvoiceSendFailed(event: InvoiceSendFailedEvent): Promise<void> {
    this.logger.warn(
      `Invoice send failed: ${event.invoiceId} via ${event.channel} — ${event.reason}`,
    );
    try {
      await this.invoicesService.markAsFailedToSend(
        event.merchantId,
        event.invoiceId,
        event.reason,
      );
    } catch (err) {
      this.logger.error(
        `Could not mark invoice ${event.invoiceId} as failed_to_send: ${(err as Error).message}`,
      );
    }
  }

  @OnEvent('invoice.paid')
  handleInvoicePaid(event: { invoiceId: string; amount: number; currency: string }): void {
    this.logger.log(`Invoice paid event: ${event.invoiceId}`);
  }

  @OnEvent('quote.created')
  async handleQuoteCreated(event: { quoteId: string }) {
    this.logger.log(`Quote created event: ${event.quoteId}`);
    await this.pdfQueue.add(
      'quote',
      { quoteId: event.quoteId },
      { jobId: `pdf-quote-${event.quoteId}` },
    );
  }

  @OnEvent('quote.sent')
  async handleQuoteSent(event: { quoteId: string; channel: string; customerPhone?: string }) {
    this.logger.log(`Quote sent event: ${event.quoteId} via ${event.channel}`);
    const message = `Votre devis ${event.quoteId} a été envoyé. N'hésitez pas à nous contacter pour toute question.`;

    if (event.channel === 'whatsapp' && event.customerPhone) {
      await this.whatsappQueue.add('message', { to: event.customerPhone, message });
    }
  }
}
