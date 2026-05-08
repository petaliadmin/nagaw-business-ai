import { Processor, Process } from '@nestjs/bull';
import { Logger } from '@nestjs/common';
import { Job } from 'bull';
import { RemindersService } from '../../reminders/reminders.service';
import { InvoicesService } from '../../invoices/invoices.service';
import { NotificationsService } from '../../notifications/notifications.service';

@Processor('reminders')
export class ReminderProcessor {
  private readonly logger = new Logger(ReminderProcessor.name);

  constructor(
    private readonly remindersService: RemindersService,
    private readonly notificationsService: NotificationsService,
    private readonly invoicesService: InvoicesService,
  ) {}

  @Process()
  async processReminder(job: Job<{ reminderId: string }>) {
    const { reminderId } = job.data;
    this.logger.log(`Processing reminder ${reminderId}`);

    const reminder = await this.remindersService.findById(reminderId);
    if (!reminder) {
      this.logger.warn(`Reminder ${reminderId} not found`);
      return;
    }

    try {
      const invoice = await this.invoicesService.findById(
        reminder.merchantId.toString(),
        reminder.invoiceId.toString(),
      );

      await this.notificationsService.notifyReminder({
        customerPhone: reminder.customerPhone,
        customerEmail: undefined,
        preferredChannel: reminder.channel,
        invoiceNumber: invoice.number,
        amount: invoice.total,
        currency: invoice.currency,
      });

      await this.remindersService.markSent(reminderId);
      this.logger.log(`Reminder ${reminderId} sent successfully`);
    } catch (error) {
      this.logger.error(`Failed to send reminder ${reminderId}: ${(error as Error).message}`);
      await this.remindersService.markFailed(reminderId);
      throw error;
    }
  }
}
