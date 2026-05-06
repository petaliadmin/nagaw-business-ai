import { Injectable, Logger } from '@nestjs/common';
import { WhatsAppService } from '../whatsapp/whatsapp.service';
import { EmailService } from '../email/email.service';

export interface NotifyInvoiceSentParams {
  customerPhone?: string;
  customerEmail?: string;
  preferredChannel: string;
  invoiceNumber: string;
  invoicePdf: Buffer;
  merchantName?: string;
}

export interface NotifyInvoicePaidParams {
  customerPhone?: string;
  customerEmail?: string;
  preferredChannel: string;
  invoiceNumber: string;
  amount: number;
  currency: string;
}

export interface NotifyReminderParams {
  customerPhone?: string;
  customerEmail?: string;
  preferredChannel: string;
  invoiceNumber: string;
  amount: number;
  currency: string;
}

@Injectable()
export class NotificationsService {
  private readonly logger = new Logger(NotificationsService.name);

  constructor(
    private readonly whatsappService: WhatsAppService,
    private readonly emailService: EmailService,
  ) {}

  async notifyInvoiceSent(params: NotifyInvoiceSentParams): Promise<void> {
    try {
      if (params.preferredChannel === 'whatsapp' && params.customerPhone) {
        await this.whatsappService.sendDocument(
          params.customerPhone,
          params.invoicePdf,
          `facture-${params.invoiceNumber}.pdf`,
        );
        this.logger.log(`Invoice ${params.invoiceNumber} sent via WhatsApp to ${params.customerPhone}`);
      } else if (params.customerEmail) {
        await this.emailService.sendInvoice(params.customerEmail, params.invoicePdf, params.invoiceNumber);
        this.logger.log(`Invoice ${params.invoiceNumber} sent via Email to ${params.customerEmail}`);
      } else if (params.customerPhone) {
        const message = `Bonjour, votre facture ${params.invoiceNumber} est disponible. Merci de votre confiance.`;
        await this.whatsappService.sendMessage(params.customerPhone, message);
      } else {
        this.logger.warn(`No contact info available for invoice ${params.invoiceNumber}`);
      }
    } catch (error) {
      this.logger.error(
        `Failed to notify invoice sent (${params.invoiceNumber}): ${(error as Error).message}`,
      );
    }
  }

  async notifyInvoicePaid(params: NotifyInvoicePaidParams): Promise<void> {
    try {
      const formattedAmount = new Intl.NumberFormat('fr-FR', {
        style: 'decimal',
        minimumFractionDigits: 0,
        maximumFractionDigits: 0,
      }).format(params.amount) + ' ' + params.currency;

      const message = `Merci ! Votre paiement de ${formattedAmount} pour la facture ${params.invoiceNumber} a bien été reçu.`;

      if (params.preferredChannel === 'whatsapp' && params.customerPhone) {
        await this.whatsappService.sendMessage(params.customerPhone, message);
      } else if (params.customerEmail) {
        await this.emailService.sendReminder(
          params.customerEmail,
          params.invoiceNumber,
          params.amount,
          params.currency,
        );
      } else if (params.customerPhone) {
        await this.whatsappService.sendMessage(params.customerPhone, message);
      } else {
        this.logger.warn(`No contact info available for invoice paid notification (${params.invoiceNumber})`);
      }
    } catch (error) {
      this.logger.error(
        `Failed to notify invoice paid (${params.invoiceNumber}): ${(error as Error).message}`,
      );
    }
  }

  async notifyReminder(params: NotifyReminderParams): Promise<void> {
    try {
      const formattedAmount = new Intl.NumberFormat('fr-FR', {
        style: 'decimal',
        minimumFractionDigits: 0,
        maximumFractionDigits: 0,
      }).format(params.amount) + ' ' + params.currency;

      const message = `Rappel: Votre facture ${params.invoiceNumber} d'un montant de ${formattedAmount} est en attente de paiement.`;

      if (params.preferredChannel === 'whatsapp' && params.customerPhone) {
        await this.whatsappService.sendMessage(params.customerPhone, message);
      } else if (params.customerEmail) {
        await this.emailService.sendReminder(
          params.customerEmail,
          params.invoiceNumber,
          params.amount,
          params.currency,
        );
      } else if (params.customerPhone) {
        await this.whatsappService.sendMessage(params.customerPhone, message);
      } else {
        this.logger.warn(`No contact info available for reminder (${params.invoiceNumber})`);
      }
    } catch (error) {
      this.logger.error(
        `Failed to send reminder (${params.invoiceNumber}): ${(error as Error).message}`,
      );
    }
  }
}
