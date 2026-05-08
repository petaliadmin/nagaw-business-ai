import { Processor, Process, OnQueueFailed } from '@nestjs/bull';
import { Logger } from '@nestjs/common';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { Job } from 'bull';
import { WhatsAppService } from '../../whatsapp/whatsapp.service';
import { InvoiceSendFailedEvent } from '../../events/events';

interface MessageJobData {
  to: string;
  message: string;
  invoiceId?: string;
  merchantId?: string;
}

@Processor('whatsapp-send')
export class WhatsAppProcessor {
  private readonly logger = new Logger(WhatsAppProcessor.name);

  constructor(
    private readonly whatsappService: WhatsAppService,
    private readonly eventEmitter: EventEmitter2,
  ) {}

  @Process('message')
  async sendMessage(job: Job<MessageJobData>): Promise<void> {
    const { to, message } = job.data;
    this.logger.log(`Sending WhatsApp to ${to}`);

    try {
      await this.whatsappService.sendMessage(to, message);
      this.logger.log(`WhatsApp sent to ${to}`);
    } catch (error) {
      this.logger.error(`Failed to send WhatsApp to ${to}: ${(error as Error).message}`);
      throw error;
    }
  }

  @Process('document')
  async sendDocument(job: Job<{ to: string; pdfBuffer: Buffer; filename: string }>) {
    const { to, pdfBuffer, filename } = job.data;
    this.logger.log(`Sending WhatsApp document to ${to}`);

    try {
      await this.whatsappService.sendDocument(to, pdfBuffer, filename);
      this.logger.log(`WhatsApp document sent to ${to}`);
    } catch (error) {
      this.logger.error(`Failed to send WhatsApp document to ${to}: ${(error as Error).message}`);
      throw error;
    }
  }

  /**
   * Fires on every failed attempt. We only emit the compensatory
   * `invoice.send_failed` event once the final retry has been consumed —
   * otherwise the invoice would flip status mid-retry-loop.
   */
  @OnQueueFailed()
  onJobFailed(job: Job<MessageJobData>, err: Error): void {
    const maxAttempts = job.opts.attempts ?? 1;
    const exhausted = job.attemptsMade >= maxAttempts;
    if (!exhausted) return;

    const data = job.data;
    if (job.name !== 'message' || !data.invoiceId || !data.merchantId) return;

    this.logger.error(
      `WhatsApp send for invoice ${data.invoiceId} exhausted ${maxAttempts} attempts; emitting invoice.send_failed`,
    );
    this.eventEmitter.emit(
      'invoice.send_failed',
      new InvoiceSendFailedEvent(data.invoiceId, data.merchantId, 'whatsapp', err.message, data.to),
    );
  }
}
