import { Processor, Process } from '@nestjs/bull';
import { Logger } from '@nestjs/common';
import { Job } from 'bull';
import { EmailService } from '../../email/email.service';

@Processor('email-send')
export class EmailProcessor {
  private readonly logger = new Logger(EmailProcessor.name);

  constructor(private readonly emailService: EmailService) {}

  @Process('invoice')
  async sendInvoice(job: Job<{ to: string; pdfBuffer: Buffer; invoiceNumber: string }>) {
    const { to, pdfBuffer, invoiceNumber } = job.data;
    this.logger.log(`Sending invoice email to ${to}`);

    try {
      await this.emailService.sendInvoice(to, pdfBuffer, invoiceNumber);
      this.logger.log(`Invoice email sent to ${to}`);
    } catch (error) {
      this.logger.error(`Failed to send invoice email to ${to}: ${(error as Error).message}`);
      throw error;
    }
  }

  @Process('quote')
  async sendQuote(job: Job<{ to: string; pdfBuffer: Buffer; quoteNumber: string }>) {
    const { to, pdfBuffer, quoteNumber } = job.data;
    this.logger.log(`Sending quote email to ${to}`);

    try {
      await this.emailService.sendQuote(to, pdfBuffer, quoteNumber);
      this.logger.log(`Quote email sent to ${to}`);
    } catch (error) {
      this.logger.error(`Failed to send quote email to ${to}: ${(error as Error).message}`);
      throw error;
    }
  }

  @Process('reminder')
  async sendReminder(
    job: Job<{ to: string; invoiceNumber: string; amount: number; currency: string }>,
  ) {
    const { to, invoiceNumber, amount, currency } = job.data;
    this.logger.log(`Sending reminder email to ${to}`);

    try {
      await this.emailService.sendReminder(to, invoiceNumber, amount, currency);
      this.logger.log(`Reminder email sent to ${to}`);
    } catch (error) {
      this.logger.error(`Failed to send reminder email to ${to}: ${(error as Error).message}`);
      throw error;
    }
  }
}
