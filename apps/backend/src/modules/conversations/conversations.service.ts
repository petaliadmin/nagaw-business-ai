import { Injectable, Logger } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model } from 'mongoose';
import { v4 as uuidv4 } from 'uuid';
import { AiService } from '../ai/ai.service';
import { InvoicesService } from '../invoices/invoices.service';
import { CustomersService } from '../customers/customers.service';
import { ContactResolverService } from '../customers/services/contact-resolver.service';
import { ProductResolverService } from '../products/services/product-resolver.service';
import { Conversation, ConversationDocument, Message } from './schemas/conversation.schema';
import { AIExtractionResult } from '@nagaw/shared';
import { AuditService } from '../audit/audit.service';
import { PaymentsService } from '../payments/payments.service';
import { RemindersService } from '../reminders/reminders.service';
import { MetricsService } from '../metrics/metrics.service';

export interface ConversationResponse {
  sessionId: string;
  reply: string;
  intent: string;
  requiresConfirmation: boolean;
  pendingAction?: Record<string, unknown>;
  data?: unknown;
}

@Injectable()
export class ConversationsService {
  private readonly logger = new Logger(ConversationsService.name);
  private static readonly CLARIFICATION_ESCALATION_THRESHOLD = 3;

  constructor(
    @InjectModel(Conversation.name) private readonly conversationModel: Model<ConversationDocument>,
    private readonly aiService: AiService,
    private readonly invoicesService: InvoicesService,
    private readonly customersService: CustomersService,
    private readonly contactResolver: ContactResolverService,
    private readonly productResolver: ProductResolverService,
    private readonly paymentsService: PaymentsService,
    private readonly remindersService: RemindersService,
    private readonly auditService: AuditService,
    private readonly metrics: MetricsService,
  ) {}

  async processMessage(
    merchantId: string,
    message: string,
    sessionId?: string,
  ): Promise<ConversationResponse> {
    const sid = sessionId ?? uuidv4();

    const session = await this.getOrCreateSession(merchantId, sid);
    const context = this.buildContext(session);

    const extraction = await this.aiService.extractIntent(message, context);

    this.addMessage(session, {
      role: 'user',
      content: message,
      intent: extraction.intent,
      timestamp: new Date(),
    });

    let response = await this.handleIntent(merchantId, extraction, session);

    if (response.intent === 'ask_clarification') {
      session.consecutiveClarifications = (session.consecutiveClarifications ?? 0) + 1;
      if (
        session.consecutiveClarifications >= ConversationsService.CLARIFICATION_ESCALATION_THRESHOLD
      ) {
        this.metrics.incrementClarificationEscalation();
        session.consecutiveClarifications = 0;
        response = {
          reply:
            "Je n'arrive pas à bien comprendre. Voulez-vous utiliser le formulaire classique pour saisir cette action ?",
          intent: 'request_form',
          requiresConfirmation: false,
          data: { reason: 'clarification_escalation' },
        };
      }
    } else {
      session.consecutiveClarifications = 0;
    }

    this.addMessage(session, {
      role: 'assistant',
      content: response.reply,
      timestamp: new Date(),
    });

    session.lastIntent = extraction.intent;
    await session.save();

    await this.auditService.log({
      merchantId,
      action: 'conversation.message',
      details: { intent: extraction.intent, sessionId: sid },
    });

    return { ...response, sessionId: sid };
  }

  async confirmPendingAction(merchantId: string, sessionId: string): Promise<ConversationResponse> {
    const session = await this.conversationModel.findOne({ merchantId, sessionId }).exec();

    if (!session?.pendingAction) {
      return {
        sessionId,
        reply: 'Aucune action en attente de confirmation.',
        intent: 'none',
        requiresConfirmation: false,
      };
    }

    const action = session.pendingAction;
    session.pendingAction = undefined;
    await session.save();

    return this.executePendingAction(merchantId, sessionId, action);
  }

  private async handleIntent(
    merchantId: string,
    extraction: AIExtractionResult,
    session: ConversationDocument,
  ): Promise<Omit<ConversationResponse, 'sessionId'>> {
    switch (extraction.intent) {
      case 'ask_clarification':
        return {
          reply: extraction.clarification_needed ?? 'Pouvez-vous préciser votre demande ?',
          intent: 'ask_clarification',
          requiresConfirmation: false,
        };

      case 'create_invoice':
        return this.prepareInvoiceCreation(merchantId, extraction, session);

      case 'create_customer':
        return this.prepareCustomerCreation(merchantId, extraction, session);

      case 'payment_received':
        return this.preparePaymentRecording(merchantId, extraction, session);

      case 'schedule_reminder':
        return this.prepareReminderScheduling(merchantId, extraction, session);

      case 'search_document':
        return this.handleSearch(merchantId, extraction);

      case 'cancel_action':
        session.pendingAction = undefined;
        return {
          reply: 'Action annulée.',
          intent: 'cancel_action',
          requiresConfirmation: false,
        };

      default:
        return {
          reply: `Action "${extraction.intent}" reçue. Fonctionnalité en cours de déploiement.`,
          intent: extraction.intent,
          requiresConfirmation: false,
        };
    }
  }

  private async prepareInvoiceCreation(
    merchantId: string,
    extraction: AIExtractionResult,
    session: ConversationDocument,
  ): Promise<Omit<ConversationResponse, 'sessionId'>> {
    if (!extraction.customer_name) {
      return {
        reply: 'Pour quel client souhaitez-vous créer cette facture ?',
        intent: 'ask_clarification',
        requiresConfirmation: false,
      };
    }

    const contactResult = await this.contactResolver.resolve(
      merchantId,
      extraction.customer_name,
      extraction.customer_phone ?? undefined,
    );

    if (contactResult.status === 'not_found') {
      session.pendingAction = { ...extraction, awaitingCustomerPhone: true };
      await session.save();
      return {
        reply: `Client "${extraction.customer_name}" introuvable. Quel est son numéro de téléphone ?`,
        intent: 'ask_clarification',
        requiresConfirmation: false,
      };
    }

    if (contactResult.status === 'found_many') {
      const names = contactResult.candidates?.map((c) => c.name).join(', ') ?? '';
      return {
        reply: `Plusieurs clients trouvés : ${names}. Lequel souhaitez-vous ?`,
        intent: 'ask_clarification',
        requiresConfirmation: false,
      };
    }

    const customer = contactResult.customer!;

    if (!extraction.amount && (!extraction.product_name || !extraction.product_quantity)) {
      return {
        reply: 'Quel est le montant ou le produit pour cette facture ?',
        intent: 'ask_clarification',
        requiresConfirmation: false,
      };
    }

    let resolvedProductPrice: number | undefined;
    let resolvedProductName = extraction.product_name;
    if (extraction.product_name && !extraction.amount) {
      const productResult = await this.productResolver.resolve(merchantId, extraction.product_name);
      if (productResult.status === 'found_one' && productResult.product) {
        resolvedProductPrice = productResult.product.unitPrice;
        resolvedProductName = productResult.product.name;
      }
    }

    const pendingAction = {
      type: 'create_invoice',
      customerId: (customer._id as { toString(): string }).toString(),
      customerName: customer.name,
      amount: extraction.amount,
      productName: resolvedProductName,
      productQuantity: extraction.product_quantity,
      productUnitPrice: resolvedProductPrice,
      currency: extraction.currency ?? 'XOF',
      language: extraction.language,
    };

    session.pendingAction = pendingAction;
    await session.save();

    const amountStr = extraction.amount
      ? `${extraction.amount.toLocaleString('fr-SN')} XOF`
      : `${extraction.product_quantity ?? 1} x ${extraction.product_name}`;

    return {
      reply: `Confirmer la facture pour ${customer.name} : ${amountStr} ?\n\nRépondez OUI pour confirmer ou NON pour annuler.`,
      intent: 'create_invoice',
      requiresConfirmation: true,
      pendingAction,
    };
  }

  private async prepareCustomerCreation(
    merchantId: string,
    extraction: AIExtractionResult,
    session: ConversationDocument,
  ): Promise<Omit<ConversationResponse, 'sessionId'>> {
    if (!extraction.customer_name) {
      return {
        reply: 'Quel est le nom du client à créer ?',
        intent: 'ask_clarification',
        requiresConfirmation: false,
      };
    }

    const pendingAction = {
      type: 'create_customer',
      name: extraction.customer_name,
      phone: extraction.customer_phone,
    };

    session.pendingAction = pendingAction;
    await session.save();

    return {
      reply: `Créer le client "${extraction.customer_name}"${extraction.customer_phone ? ` (${extraction.customer_phone})` : ''} ?\n\nRépondez OUI pour confirmer.`,
      intent: 'create_customer',
      requiresConfirmation: true,
      pendingAction,
    };
  }

  private async handleSearch(
    merchantId: string,
    _extraction: AIExtractionResult,
  ): Promise<Omit<ConversationResponse, 'sessionId'>> {
    const { data: invoices } = await this.invoicesService.findAll(merchantId, 1, 5);
    const summary = invoices
      .map(
        (inv) =>
          `• ${inv.number} - ${inv.customerName} - ${inv.total.toLocaleString('fr-SN')} ${inv.currency} (${inv.status})`,
      )
      .join('\n');

    return {
      reply:
        invoices.length > 0 ? `Vos dernières factures :\n${summary}` : 'Aucune facture trouvée.',
      intent: 'search_document',
      requiresConfirmation: false,
      data: invoices,
    };
  }

  private async executePendingAction(
    merchantId: string,
    sessionId: string,
    action: Record<string, unknown>,
  ): Promise<ConversationResponse> {
    if (action['type'] === 'create_invoice') {
      const lineItems = action['amount']
        ? [{ name: 'Service', quantity: 1, unitPrice: action['amount'] as number }]
        : [
            {
              name: (action['productName'] as string) ?? 'Produit',
              quantity: (action['productQuantity'] as number) ?? 1,
              unitPrice: (action['productUnitPrice'] as number) ?? 0,
            },
          ];

      const invoice = await this.invoicesService.create(merchantId, {
        customerId: action['customerId'] as string,
        lineItems,
        currency: (action['currency'] as string) ?? 'XOF',
        language: (action['language'] as 'fr' | 'wo') ?? 'fr',
      });

      return {
        sessionId,
        reply: `Facture ${invoice.number} créée avec succès pour ${invoice.customerName}. Total : ${invoice.total.toLocaleString('fr-SN')} ${invoice.currency}.\n\nVoulez-vous l'envoyer par WhatsApp ?`,
        intent: 'create_invoice',
        requiresConfirmation: false,
        data: invoice,
      };
    }

    if (action['type'] === 'payment_received') {
      await this.paymentsService.create(merchantId, {
        invoiceId: action['invoiceId'] as string,
        amount: action['amount'] as number,
        currency: action['currency'] as string,
        method: 'cash',
        notes: `Paiement enregistré via conversation`,
      });

      // Mark invoice as paid
      try {
        await this.invoicesService.markAsPaid(merchantId, action['invoiceId'] as string);
      } catch {
        // ignore if already paid
      }

      return {
        sessionId,
        reply: `Paiement de ${(action['amount'] as number).toLocaleString('fr-SN')} ${String(action['currency'])} enregistré pour la facture ${String(action['invoiceNumber'])}.`,
        intent: 'payment_received',
        requiresConfirmation: false,
      };
    }

    if (action['type'] === 'schedule_reminder') {
      const reminder = await this.remindersService.create(merchantId, {
        invoiceId: action['invoiceId'] as string,
        customerId: action['customerId'] as string,
        customerPhone: action['customerPhone'] as string,
        scheduledAt: action['dueDate'] as string,
        channel: 'whatsapp',
      });

      return {
        sessionId,
        reply: `Rappel programmé pour la facture ${String(reminder.invoiceId)} le ${new Date(reminder.scheduledAt).toLocaleDateString('fr-FR')}.`,
        intent: 'schedule_reminder',
        requiresConfirmation: false,
        data: reminder,
      };
    }

    if (action['type'] === 'create_customer') {
      const customer = await this.customersService.create(merchantId, {
        name: action['name'] as string,
        phone: action['phone'] as string | undefined,
      });

      return {
        sessionId,
        reply: `Client "${customer.name}" créé avec succès.`,
        intent: 'create_customer',
        requiresConfirmation: false,
        data: customer,
      };
    }

    return {
      sessionId,
      reply: 'Action effectuée.',
      intent: 'unknown',
      requiresConfirmation: false,
    };
  }

  private async prepareReminderScheduling(
    merchantId: string,
    extraction: AIExtractionResult,
    session: ConversationDocument,
  ): Promise<Omit<ConversationResponse, 'sessionId'>> {
    if (!extraction.customer_name) {
      return {
        reply: 'Pour quel client souhaitez-vous programmer un rappel ?',
        intent: 'ask_clarification',
        requiresConfirmation: false,
      };
    }

    const contactResult = await this.contactResolver.resolve(
      merchantId,
      extraction.customer_name,
      extraction.customer_phone ?? undefined,
    );

    let customerId: string;
    let customerName: string;
    let customerPhone: string | undefined;

    if (contactResult.status === 'found_one' && contactResult.customer) {
      customerId = contactResult.customer._id.toString();
      customerName = contactResult.customer.name;
      customerPhone = contactResult.customer.phone;
    } else if (contactResult.status === 'found_many') {
      const names = contactResult.candidates?.map((c) => c.name).join(', ') ?? '';
      return {
        reply: `Plusieurs clients trouvés : ${names}. Lequel souhaitez-vous ?`,
        intent: 'ask_clarification',
        requiresConfirmation: false,
      };
    } else {
      session.pendingAction = { ...extraction, awaitingCustomerPhone: true };
      await session.save();
      return {
        reply: `Client "${extraction.customer_name}" introuvable. Quel est son numéro de téléphone ?`,
        intent: 'ask_clarification',
        requiresConfirmation: false,
      };
    }

    if (!extraction.amount) {
      return {
        reply: 'Quel est le montant de la facture concernée ?',
        intent: 'ask_clarification',
        requiresConfirmation: false,
      };
    }

    // Try to find invoice for this customer with matching amount
    const { data: invoices } = await this.invoicesService.findAll(merchantId, 1, 5);
    const matchingInvoice = invoices.find(
      (inv) =>
        inv.customerId.toString() === customerId &&
        inv.total === extraction.amount &&
        inv.status !== 'paid' &&
        inv.status !== 'cancelled',
    );

    if (!matchingInvoice) {
      return {
        reply: `Aucune facture en attente trouvée pour ${customerName} d'un montant de ${extraction.amount?.toLocaleString('fr-SN')} XOF.`,
        intent: 'ask_clarification',
        requiresConfirmation: false,
      };
    }

    const dueDate = extraction.due_date
      ? new Date(extraction.due_date)
      : new Date(Date.now() + 7 * 24 * 60 * 60 * 1000); // default 1 week

    const pendingAction = {
      type: 'schedule_reminder',
      invoiceId: matchingInvoice._id.toString(),
      customerId,
      customerPhone,
      amount: extraction.amount,
      dueDate: dueDate.toISOString(),
      language: extraction.language ?? 'fr',
    };

    session.pendingAction = pendingAction;
    await session.save();

    const formattedDate = dueDate.toLocaleDateString('fr-FR');
    return {
      reply: `Programmer un rappel pour la facture ${matchingInvoice.number} (${extraction.amount?.toLocaleString('fr-SN')} XOF) à ${formattedDate} pour ${customerName} ?\n\nRépondez OUI pour confirmer.`,
      intent: 'schedule_reminder',
      requiresConfirmation: true,
      pendingAction,
    };
  }

  private async preparePaymentRecording(
    merchantId: string,
    extraction: AIExtractionResult,
    session: ConversationDocument,
  ): Promise<Omit<ConversationResponse, 'sessionId'>> {
    if (!extraction.customer_name && !extraction.amount) {
      return {
        reply: 'Pour quel client et quel montant souhaitez-vous enregistrer un paiement ?',
        intent: 'ask_clarification',
        requiresConfirmation: false,
      };
    }

    // Resolve customer
    if (!extraction.customer_name) {
      return {
        reply: 'Quel est le client concerné ?',
        intent: 'ask_clarification',
        requiresConfirmation: false,
      };
    }

    const contactResult = await this.contactResolver.resolve(
      merchantId,
      extraction.customer_name,
      extraction.customer_phone ?? undefined,
    );

    let customerId: string;
    let customerName: string;

    if (contactResult.status === 'found_one' && contactResult.customer) {
      customerId = contactResult.customer._id.toString();
      customerName = contactResult.customer.name;
    } else if (contactResult.status === 'found_many') {
      const names = contactResult.candidates?.map((c) => c.name).join(', ') ?? '';
      return {
        reply: `Plusieurs clients trouvés : ${names}. Lequel souhaitez-vous ?`,
        intent: 'ask_clarification',
        requiresConfirmation: false,
      };
    } else {
      session.pendingAction = { ...extraction, awaitingCustomerPhone: true };
      await session.save();
      return {
        reply: `Client "${extraction.customer_name}" introuvable. Quel est son numéro de téléphone ?`,
        intent: 'ask_clarification',
        requiresConfirmation: false,
      };
    }

    // Find pending invoices for this customer
    const { data: invoices } = await this.invoicesService.findAll(merchantId, 1, 10);
    const pendingInvoices = invoices.filter(
      (inv) =>
        inv.customerId.toString() === customerId &&
        inv.status !== 'paid' &&
        inv.status !== 'cancelled',
    );

    if (pendingInvoices.length === 0) {
      return {
        reply: `Aucune facture en attente trouvée pour ${customerName}.`,
        intent: 'ask_clarification',
        requiresConfirmation: false,
      };
    }

    // If amount provided, try to match
    let targetInvoice = pendingInvoices[0];
    if (extraction.amount) {
      const match = pendingInvoices.find(
        (inv) => inv.total <= extraction.amount! + 0.01 && inv.total >= extraction.amount! - 0.01,
      );
      if (match) {
        targetInvoice = match;
      } else {
        const amounts = pendingInvoices
          .map((i) => `${i.number}: ${i.total.toLocaleString('fr-SN')} XOF`)
          .join(', ');
        return {
          reply: `Aucune facture de ${extraction.amount?.toLocaleString('fr-SN')} XOF trouvée pour ${customerName}. Factures en attente: ${amounts}.`,
          intent: 'ask_clarification',
          requiresConfirmation: false,
        };
      }
    } else if (pendingInvoices.length > 1) {
      const list = pendingInvoices
        .map((i) => `${i.number}: ${i.total.toLocaleString('fr-SN')} XOF`)
        .join('\n');
      return {
        reply: `Plusieurs factures en attente pour ${customerName}:\n${list}\n\nLaquelle souhaitez-vous marquer comme payée ?`,
        intent: 'ask_clarification',
        requiresConfirmation: false,
      };
    }

    const pendingAction = {
      type: 'payment_received',
      invoiceId: targetInvoice._id.toString(),
      invoiceNumber: targetInvoice.number,
      amount: extraction.amount ?? targetInvoice.total,
      currency: extraction.currency ?? 'XOF',
      language: extraction.language ?? 'fr',
    };

    session.pendingAction = pendingAction;
    await session.save();

    return {
      reply: `Enregistrer le paiement de ${(extraction.amount ?? targetInvoice.total).toLocaleString('fr-SN')} ${pendingAction.currency} pour la facture ${targetInvoice.number} (${customerName}) ?\n\nRépondez OUI pour confirmer.`,
      intent: 'payment_received',
      requiresConfirmation: true,
      pendingAction,
    };
  }

  private async getOrCreateSession(
    merchantId: string,
    sessionId: string,
  ): Promise<ConversationDocument> {
    const existing = await this.conversationModel.findOne({ merchantId, sessionId }).exec();
    if (existing) return existing;

    const session = new this.conversationModel({ merchantId, sessionId, messages: [] });
    return session.save();
  }

  private buildContext(session: ConversationDocument): string | undefined {
    const recent = session.messages.slice(-6);
    if (recent.length === 0) return undefined;
    return recent.map((m) => `${m.role}: ${m.content}`).join('\n');
  }

  private addMessage(session: ConversationDocument, message: Message): void {
    session.messages.push(message);
    if (session.messages.length > 50) {
      session.messages = session.messages.slice(-50);
    }
  }
}
