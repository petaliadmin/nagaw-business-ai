import { Injectable, Logger, InternalServerErrorException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import axios, { AxiosInstance, AxiosError } from 'axios';

interface BrevoSender {
  name?: string;
  email: string;
}

interface BrevoRecipient {
  name?: string;
  email: string;
}

interface BrevoAttachment {
  name: string;
  content: string;
}

interface BrevoEmailPayload {
  sender: BrevoSender;
  to: BrevoRecipient[];
  subject: string;
  htmlContent: string;
  attachment?: BrevoAttachment[];
}

@Injectable()
export class EmailService {
  private readonly logger = new Logger(EmailService.name);
  private readonly http: AxiosInstance;
  private readonly fromEmail: string;
  private readonly fromName: string;

  constructor(private readonly configService: ConfigService) {
    const apiKey = this.configService.get<string>('BREVO_API_KEY', '');
    this.fromEmail = this.configService.get<string>('BREVO_SENDER_EMAIL', 'noreply@nagaw.sn');
    this.fromName = this.configService.get<string>('BREVO_SENDER_NAME', 'NAGAW Business AI');

    this.http = axios.create({
      baseURL: 'https://api.brevo.com/v3',
      headers: {
        'api-key': apiKey,
        'content-type': 'application/json',
        accept: 'application/json',
      },
      timeout: 15000,
    });
  }

  async sendInvoice(to: string, invoicePdf: Buffer, invoiceNumber: string): Promise<void> {
    await this.send({
      sender: { name: this.fromName, email: this.fromEmail },
      to: [{ email: to }],
      subject: `Votre facture ${invoiceNumber} - NAGAW`,
      htmlContent: this.buildInvoiceEmailHtml(invoiceNumber),
      attachment: [
        {
          name: `facture-${invoiceNumber}.pdf`,
          content: invoicePdf.toString('base64'),
        },
      ],
    });
    this.logger.log(`Invoice email sent to ${to} for invoice ${invoiceNumber}`);
  }

  async sendQuote(to: string, quotePdf: Buffer, quoteNumber: string): Promise<void> {
    await this.send({
      sender: { name: this.fromName, email: this.fromEmail },
      to: [{ email: to }],
      subject: `Votre devis ${quoteNumber} - NAGAW`,
      htmlContent: this.buildQuoteEmailHtml(quoteNumber),
      attachment: [
        {
          name: `devis-${quoteNumber}.pdf`,
          content: quotePdf.toString('base64'),
        },
      ],
    });
    this.logger.log(`Quote email sent to ${to} for quote ${quoteNumber}`);
  }

  async sendReminder(
    to: string,
    invoiceNumber: string,
    amount: number,
    currency: string,
  ): Promise<void> {
    const formattedAmount =
      new Intl.NumberFormat('fr-FR', {
        style: 'decimal',
        minimumFractionDigits: 0,
        maximumFractionDigits: 0,
      }).format(amount) +
      ' ' +
      currency;

    await this.send({
      sender: { name: this.fromName, email: this.fromEmail },
      to: [{ email: to }],
      subject: `Rappel de paiement - Facture ${invoiceNumber}`,
      htmlContent: this.buildReminderEmailHtml(invoiceNumber, formattedAmount),
    });
    this.logger.log(`Reminder email sent to ${to} for invoice ${invoiceNumber}`);
  }

  private async send(payload: BrevoEmailPayload): Promise<void> {
    try {
      await this.http.post('/smtp/email', payload);
    } catch (err) {
      const error = err as AxiosError<{ message?: string; code?: string }>;
      const status = error.response?.status;
      const data = error.response?.data;
      this.logger.error(
        `Brevo API error (status=${status}): ${JSON.stringify(data) || error.message}`,
      );
      throw new InternalServerErrorException('Failed to send email via Brevo');
    }
  }

  private buildInvoiceEmailHtml(invoiceNumber: string): string {
    return `
      <div style="font-family:Arial,sans-serif;max-width:600px;margin:0 auto;">
        <h2 style="color:#2563eb;">Votre facture est disponible</h2>
        <p>Bonjour,</p>
        <p>Veuillez trouver ci-joint votre facture <strong>${invoiceNumber}</strong>.</p>
        <p>Merci de votre confiance.</p>
        <hr style="border:none;border-top:1px solid #e5e7eb;margin:24px 0;"/>
        <p style="color:#888;font-size:12px;">NAGAW Business AI &bull; nagaw.sn</p>
      </div>
    `;
  }

  private buildQuoteEmailHtml(quoteNumber: string): string {
    return `
      <div style="font-family:Arial,sans-serif;max-width:600px;margin:0 auto;">
        <h2 style="color:#2563eb;">Votre devis est disponible</h2>
        <p>Bonjour,</p>
        <p>Veuillez trouver ci-joint votre devis <strong>${quoteNumber}</strong>.</p>
        <p>N'hésitez pas à nous contacter pour toute question.</p>
        <hr style="border:none;border-top:1px solid #e5e7eb;margin:24px 0;"/>
        <p style="color:#888;font-size:12px;">NAGAW Business AI &bull; nagaw.sn</p>
      </div>
    `;
  }

  private buildReminderEmailHtml(invoiceNumber: string, formattedAmount: string): string {
    return `
      <div style="font-family:Arial,sans-serif;max-width:600px;margin:0 auto;">
        <h2 style="color:#dc2626;">Rappel de paiement</h2>
        <p>Bonjour,</p>
        <p>Ceci est un rappel concernant votre facture <strong>${invoiceNumber}</strong>.</p>
        <p>Montant dû : <strong style="color:#dc2626;">${formattedAmount}</strong></p>
        <p>Merci de procéder au règlement dès que possible.</p>
        <hr style="border:none;border-top:1px solid #e5e7eb;margin:24px 0;"/>
        <p style="color:#888;font-size:12px;">NAGAW Business AI &bull; nagaw.sn</p>
      </div>
    `;
  }
}
