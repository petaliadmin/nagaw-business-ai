import { Module } from '@nestjs/common';
import { EventEmitterModule } from '@nestjs/event-emitter';
import { BullModule } from '@nestjs/bull';
import { EventProcessor } from './event.processor';
import { InvoicesModule } from '../invoices/invoices.module';

@Module({
  imports: [
    EventEmitterModule,
    InvoicesModule,
    BullModule.registerQueue(
      { name: 'pdf-generate' },
      { name: 'reminders' },
      { name: 'whatsapp-send' },
      { name: 'email-send' },
    ),
  ],
  providers: [EventProcessor],
  exports: [EventProcessor],
})
export class EventsModule {}
