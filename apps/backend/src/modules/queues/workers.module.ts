import { Module } from '@nestjs/common';
import { BullModule } from '@nestjs/bull';
import { ReminderProcessor } from './workers/reminder.processor';
import { WhatsAppProcessor } from './workers/whatsapp.processor';
import { EmailProcessor } from './workers/email.processor';
import { PdfProcessor } from './workers/pdf.processor';
import { RemindersModule } from '../reminders/reminders.module';
import { NotificationsModule } from '../notifications/notifications.module';
import { InvoicesModule } from '../invoices/invoices.module';
import { QuotesModule } from '../quotes/quotes.module';
import { WhatsAppModule } from '../whatsapp/whatsapp.module';
import { EmailModule } from '../email/email.module';
import { PdfModule } from '../pdf/pdf.module';

@Module({
  imports: [
    BullModule.registerQueue(
      { name: 'pdf-generate' },
      { name: 'reminders' },
      { name: 'whatsapp-send' },
      { name: 'email-send' },
    ),
    RemindersModule,
    NotificationsModule,
    InvoicesModule,
    QuotesModule,
    WhatsAppModule,
    EmailModule,
    PdfModule,
  ],
  providers: [ReminderProcessor, WhatsAppProcessor, EmailProcessor, PdfProcessor],
})
export class WorkersModule {}
