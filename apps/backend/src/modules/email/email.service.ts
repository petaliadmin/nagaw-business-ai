import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as nodemailer from 'nodemailer';
import { Transporter } from 'nodemailer';

@Injectable()
export class EmailService {
  private readonly logger = new Logger(EmailService.name);
  private readonly transporter: Transporter;
  private readonly from: string;

  constructor(private readonly configService: ConfigService) {
    this.from = this.configService.get<string>('SMTP_FROM', 'noreply@nagaw.com');

    this.transporter = nodemailer.createTransport({
      host: this.configService.get<string>('SMTP_HOST', 'smtp.gmail.com'),
      port: this.configService.get<number>('SMTP_PORT', 587),
      secure: this.configService.get<boolean>('SMTP_SECURE', false),
      auth: {
        user: this.configService.get<string>('SMTP_USER', ''),
        pass: this.configService.get<string>('SMTP_PASS', ''),
      },
    });
  }

  async sendInvoice(to: string, invoicePdf: Buffer, invoiceNumber: string): Promise<void> {
    await this.transporter.sendMail({
      from: this.from,
      to,
      subject: `Votre facture ${invoiceNumber} - NAGAW`,
      html: this.buildInvoiceEmailHtml(invoiceNumber),
      attachments: [
        {
          filename: `facture-${invoiceNumber}.pdf`,
          content: invoicePdf,
          contentType: 'application/pdf',
        },
      ],
    });

    this.logger.log(`Invoice email sent to ${to} for invoice ${invoiceNumber}`);
  }

  async sendQuote(to: string, quotePdf: Buffer, quoteNumber: string): Promise<void> {
    await this.transporter.sendMail({
      from: this.from,
      to,
      subject: `Votre devis ${quoteNumber} - NAGAW`,
      html: this.buildQuoteEmailHtml(quoteNumber),
      attachments: [
        {
          filename: `devis-${quoteNumber}.pdf`,
          content: quotePdf,
          contentType: 'application/pdf',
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
    const formattedAmount = new Intl.NumberFormat('fr-FR', {
      style: 'decimal',
      minimumFractionDigits: 0,
      maximumFractionDigits: 0,
    }).format(amount) + ' ' + currency;

    await this.transporter.sendMail({
      from: this.from,
      to,
      subject: `Rappel de paiement - Facture ${invoiceNumber}`,
      html: this.buildReminderEmailHtml(invoiceNumber, formattedAmount),
    });

    this.logger.log(`Reminder email sent to ${to} for invoice ${invoiceNumber}`);
  }

  private buildInvoiceEmailHtml(invoiceNumber: string): string {
    return `
      <div style="font-family:Arial,sans-serif;max-width:600px;margin:0 auto;">
        <h2 style="color:#2563eb;">Votre facture est disponible</h2>
        <p>Bonjour,</p>
        <p>Veuillez trouver ci-joint votre facture <strong>${invoiceNumber}</strong>.</p>
        <p>Merci de votre confiance.</p>
        <hr style="border:none;border-top:1px solid #e5e7eb;margin:24px 0;"/>
        <p style="color:#888;font-size:12px;">NAGAW Business AI &bull; nagaw.com</p>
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
        <p style="color:#888;font-size:12px;">NAGAW Business AI &bull; nagaw.com</p>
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
        <p style="color:#888;font-size:12px;">NAGAW Business AI &bull; nagaw.com</p>
      </div>
    `;
  }
}
