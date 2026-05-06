import { Injectable, Logger } from '@nestjs/common';
import puppeteer from 'puppeteer';
import * as QRCode from 'qrcode';
import { InvoiceDocument } from '../invoices/schemas/invoice.schema';
import { QuoteDocument } from '../quotes/schemas/quote.schema';

@Injectable()
export class PdfService {
  private readonly logger = new Logger(PdfService.name);

  private formatAmount(amount: number, currency = 'XOF'): string {
    return new Intl.NumberFormat('fr-FR', {
      style: 'decimal',
      minimumFractionDigits: 0,
      maximumFractionDigits: 0,
    }).format(amount) + ' ' + currency;
  }

  private formatDate(date?: Date | null): string {
    if (!date) return '-';
    return new Intl.DateTimeFormat('fr-FR', {
      day: '2-digit',
      month: '2-digit',
      year: 'numeric',
    }).format(new Date(date));
  }

  private async generateQrCode(data: string): Promise<string> {
    return QRCode.toDataURL(data, { width: 100, margin: 1 });
  }

  private buildLineItemsRows(lineItems: Array<{ name: string; quantity: number; unitPrice: number; total: number }>): string {
    return lineItems
      .map(
        (item) => `
        <tr>
          <td>${item.name}</td>
          <td style="text-align:center">${item.quantity}</td>
          <td style="text-align:right">${this.formatAmount(item.unitPrice)}</td>
          <td style="text-align:right">${this.formatAmount(item.total)}</td>
        </tr>`,
      )
      .join('');
  }

  private buildBaseHtml(params: {
    docType: 'FACTURE' | 'DEVIS';
    docNumber: string;
    customerName: string;
    customerPhone?: string;
    lineItemsHtml: string;
    subtotal: number;
    total: number;
    currency: string;
    issueDate: string;
    dueDateOrValidity: string;
    dueDateLabel: string;
    qrCodeDataUrl: string;
    statusBadge?: string;
  }): string {
    return `<!DOCTYPE html>
<html lang="fr">
<head>
  <meta charset="UTF-8"/>
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body { font-family: 'Helvetica Neue', Helvetica, Arial, sans-serif; font-size: 13px; color: #1a1a2e; background: #fff; padding: 32px; }
    .header { display: flex; justify-content: space-between; align-items: flex-start; margin-bottom: 32px; }
    .logo { font-size: 28px; font-weight: 900; letter-spacing: 2px; color: #2563eb; }
    .logo span { color: #1a1a2e; }
    .doc-meta { text-align: right; }
    .doc-meta .doc-type { font-size: 20px; font-weight: 700; color: #2563eb; text-transform: uppercase; }
    .doc-meta .doc-number { font-size: 14px; color: #555; margin-top: 4px; }
    .info-section { display: flex; gap: 32px; margin-bottom: 28px; }
    .info-block { flex: 1; background: #f8fafc; border-radius: 8px; padding: 16px; }
    .info-block h3 { font-size: 11px; text-transform: uppercase; letter-spacing: 1px; color: #888; margin-bottom: 8px; }
    .info-block p { font-size: 13px; font-weight: 600; color: #1a1a2e; margin-bottom: 2px; }
    .info-block small { color: #666; }
    .badge { display: inline-block; padding: 2px 10px; border-radius: 12px; font-size: 11px; font-weight: 600; background: #e0f2fe; color: #0369a1; margin-top: 6px; }
    table { width: 100%; border-collapse: collapse; margin-bottom: 20px; }
    thead th { background: #2563eb; color: #fff; padding: 10px 12px; text-align: left; font-size: 12px; }
    thead th:last-child, thead th:nth-child(3), thead th:nth-child(2) { text-align: right; }
    thead th:nth-child(2) { text-align: center; }
    tbody tr:nth-child(even) { background: #f8fafc; }
    tbody td { padding: 9px 12px; border-bottom: 1px solid #e5e7eb; }
    .totals { display: flex; justify-content: flex-end; margin-bottom: 28px; }
    .totals-box { width: 280px; }
    .totals-row { display: flex; justify-content: space-between; padding: 6px 0; border-bottom: 1px solid #e5e7eb; }
    .totals-row.total { font-weight: 700; font-size: 16px; color: #2563eb; border-bottom: none; padding-top: 10px; }
    .footer { display: flex; justify-content: space-between; align-items: flex-end; margin-top: 20px; border-top: 1px solid #e5e7eb; padding-top: 16px; }
    .footer small { color: #888; font-size: 11px; }
    .qr-section { text-align: center; }
    .qr-section small { display: block; color: #aaa; font-size: 10px; margin-top: 4px; }
  </style>
</head>
<body>
  <div class="header">
    <div class="logo">NAGAW<span>.</span></div>
    <div class="doc-meta">
      <div class="doc-type">${params.docType}</div>
      <div class="doc-number">#${params.docNumber}</div>
      ${params.statusBadge ? `<span class="badge">${params.statusBadge}</span>` : ''}
    </div>
  </div>

  <div class="info-section">
    <div class="info-block">
      <h3>Client</h3>
      <p>${params.customerName}</p>
      ${params.customerPhone ? `<small>${params.customerPhone}</small>` : ''}
    </div>
    <div class="info-block">
      <h3>Date d'émission</h3>
      <p>${params.issueDate}</p>
    </div>
    <div class="info-block">
      <h3>${params.dueDateLabel}</h3>
      <p>${params.dueDateOrValidity}</p>
    </div>
  </div>

  <table>
    <thead>
      <tr>
        <th>Description</th>
        <th>Qté</th>
        <th>Prix unitaire</th>
        <th>Total</th>
      </tr>
    </thead>
    <tbody>
      ${params.lineItemsHtml}
    </tbody>
  </table>

  <div class="totals">
    <div class="totals-box">
      <div class="totals-row">
        <span>Sous-total</span>
        <span>${this.formatAmount(params.subtotal, params.currency)}</span>
      </div>
      <div class="totals-row total">
        <span>Total</span>
        <span>${this.formatAmount(params.total, params.currency)}</span>
      </div>
    </div>
  </div>

  <div class="footer">
    <small>Généré par NAGAW Business AI &bull; nagaw.com</small>
    <div class="qr-section">
      <img src="${params.qrCodeDataUrl}" width="80" height="80" alt="QR Code"/>
      <small>Scanner pour vérifier</small>
    </div>
  </div>
</body>
</html>`;
  }

  async generateInvoicePdf(invoice: InvoiceDocument): Promise<Buffer> {
    const qrCodeDataUrl = await this.generateQrCode(
      `https://nagaw.com/verify/invoice/${(invoice._id as { toString(): string }).toString()}`,
    );

    const lineItemsHtml = this.buildLineItemsRows(
      invoice.lineItems.map((item) => ({
        name: item.name,
        quantity: item.quantity,
        unitPrice: item.unitPrice,
        total: item.total,
      })),
    );

    const html = this.buildBaseHtml({
      docType: 'FACTURE',
      docNumber: invoice.number,
      customerName: invoice.customerName,
      customerPhone: invoice.customerPhone,
      lineItemsHtml,
      subtotal: invoice.subtotal,
      total: invoice.total,
      currency: invoice.currency,
      issueDate: this.formatDate((invoice as unknown as { createdAt?: Date }).createdAt),
      dueDateOrValidity: this.formatDate(invoice.dueDate),
      dueDateLabel: 'Date d\'échéance',
      qrCodeDataUrl,
      statusBadge: invoice.status,
    });

    return this.renderPdf(html);
  }

  async generateQuotePdf(quote: QuoteDocument): Promise<Buffer> {
    const qrCodeDataUrl = await this.generateQrCode(
      `https://nagaw.com/verify/quote/${(quote._id as { toString(): string }).toString()}`,
    );

    const lineItemsHtml = this.buildLineItemsRows(
      quote.lineItems.map((item) => ({
        name: item.name,
        quantity: item.quantity,
        unitPrice: item.unitPrice,
        total: item.total,
      })),
    );

    const html = this.buildBaseHtml({
      docType: 'DEVIS',
      docNumber: quote.number,
      customerName: quote.customerName,
      customerPhone: quote.customerPhone,
      lineItemsHtml,
      subtotal: quote.subtotal,
      total: quote.total,
      currency: quote.currency,
      issueDate: this.formatDate((quote as unknown as { createdAt?: Date }).createdAt),
      dueDateOrValidity: this.formatDate(quote.validUntil),
      dueDateLabel: 'Valable jusqu\'au',
      qrCodeDataUrl,
      statusBadge: quote.status,
    });

    return this.renderPdf(html);
  }

  private async renderPdf(html: string): Promise<Buffer> {
    const browser = await puppeteer.launch({
      headless: true,
      args: ['--no-sandbox', '--disable-setuid-sandbox', '--disable-dev-shm-usage'],
    });

    try {
      const page = await browser.newPage();
      await page.setContent(html, { waitUntil: 'networkidle0' });
      const pdfUint8Array = await page.pdf({
        format: 'A4',
        printBackground: true,
        margin: { top: '16px', bottom: '16px', left: '16px', right: '16px' },
      });
      return Buffer.from(pdfUint8Array);
    } finally {
      await browser.close();
    }
  }
}
