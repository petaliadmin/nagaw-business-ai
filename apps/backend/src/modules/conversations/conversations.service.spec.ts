import { Types } from 'mongoose';
import { ConversationsService } from './conversations.service';
import { AIExtractionResult } from '@nagaw/shared';

function makeSession(overrides: Partial<Record<string, unknown>> = {}) {
  const session: Record<string, unknown> = {
    _id: new Types.ObjectId(),
    merchantId: new Types.ObjectId(),
    sessionId: 'sess-1',
    messages: [],
    pendingAction: undefined,
    save: jest.fn().mockImplementation(function (this: Record<string, unknown>) {
      return Promise.resolve(this);
    }),
    ...overrides,
  };
  return session;
}

function makeConversationModel(initial?: Record<string, unknown>) {
  const sessionRef = initial ?? makeSession();
  return {
    findOne: jest.fn(() => ({
      exec: jest.fn().mockResolvedValue(sessionRef),
    })),
    new: jest.fn(),
  };
}

function buildService(
  extraction: AIExtractionResult,
  overrides: Partial<{
    contactResolverResult: any;
    productResolverResult: any;
    invoicesFindAll: any;
  }> = {},
) {
  const session = makeSession();

  const conversationModel: any = jest.fn().mockImplementation(() => session);
  conversationModel.findOne = jest.fn(() => ({
    exec: jest.fn().mockResolvedValue(session),
  }));

  const aiService = {
    extractIntent: jest.fn().mockResolvedValue(extraction),
  };
  const invoicesService = {
    findAll: jest.fn().mockResolvedValue(overrides.invoicesFindAll ?? { data: [], total: 0 }),
    create: jest.fn(),
    markAsPaid: jest.fn(),
  };
  const customersService = {
    create: jest.fn(),
  };
  const contactResolver = {
    resolve: jest
      .fn()
      .mockResolvedValue(overrides.contactResolverResult ?? { status: 'not_found' }),
  };
  const productResolver = {
    resolve: jest
      .fn()
      .mockResolvedValue(overrides.productResolverResult ?? { status: 'not_found' }),
  };
  const paymentsService = { create: jest.fn() };
  const remindersService = { create: jest.fn() };
  const auditService = { log: jest.fn().mockResolvedValue(undefined) };
  const metrics = {
    incrementClarificationEscalation: jest.fn(),
    observeAiExtractionConfidence: jest.fn(),
    incrementAiExtraction: jest.fn(),
  };

  const svc = new ConversationsService(
    conversationModel as any,
    aiService as any,
    invoicesService as any,
    customersService as any,
    contactResolver as any,
    productResolver as any,
    paymentsService as any,
    remindersService as any,
    auditService as any,
    metrics as any,
  );

  return {
    svc,
    session,
    aiService,
    invoicesService,
    customersService,
    contactResolver,
    productResolver,
    paymentsService,
    remindersService,
    auditService,
    metrics,
  };
}

describe('ConversationsService.processMessage by intent', () => {
  const merchantId = new Types.ObjectId().toString();

  it('returns clarification reply for ask_clarification intent', async () => {
    const { svc } = buildService({
      intent: 'ask_clarification',
      confidence: 0.95,
      language: 'fr',
      clarification_needed: 'Quel client ?',
      raw_input: '',
    });
    const r = await svc.processMessage(merchantId, 'fait un truc', 'sess-1');
    expect(r.intent).toBe('ask_clarification');
    expect(r.requiresConfirmation).toBe(false);
    expect(r.reply).toContain('Quel client');
  });

  it('asks for client when create_invoice has no customer_name', async () => {
    const { svc } = buildService({
      intent: 'create_invoice',
      confidence: 0.95,
      language: 'fr',
      raw_input: '',
    });
    const r = await svc.processMessage(merchantId, 'créer facture', 'sess-1');
    expect(r.intent).toBe('ask_clarification');
    expect(r.requiresConfirmation).toBe(false);
  });

  it('returns ask_clarification when create_invoice client unknown', async () => {
    const { svc } = buildService(
      {
        intent: 'create_invoice',
        confidence: 0.95,
        language: 'fr',
        customer_name: 'Inconnu',
        amount: 5000,
        raw_input: '',
      },
      { contactResolverResult: { status: 'not_found' } },
    );
    const r = await svc.processMessage(merchantId, 'facture inconnu 5000', 'sess-1');
    expect(r.intent).toBe('ask_clarification');
  });

  it('asks to disambiguate when multiple customers match', async () => {
    const { svc } = buildService(
      {
        intent: 'create_invoice',
        confidence: 0.95,
        language: 'fr',
        customer_name: 'Awa',
        amount: 5000,
        raw_input: '',
      },
      {
        contactResolverResult: {
          status: 'found_many',
          candidates: [{ name: 'Awa Diop' }, { name: 'Awa Sow' }],
        },
      },
    );
    const r = await svc.processMessage(merchantId, 'facture awa 5000', 'sess-1');
    expect(r.intent).toBe('ask_clarification');
    expect(r.reply.toLowerCase()).toContain('awa');
  });

  it('produces a pending invoice action requiring confirmation when client + amount resolved', async () => {
    const { svc, session } = buildService(
      {
        intent: 'create_invoice',
        confidence: 0.95,
        language: 'fr',
        customer_name: 'Awa Diop',
        amount: 50000,
        raw_input: '',
      },
      {
        contactResolverResult: {
          status: 'found_one',
          customer: { _id: new Types.ObjectId(), name: 'Awa Diop' },
        },
      },
    );

    const r = await svc.processMessage(merchantId, 'facture pour Awa 50000', 'sess-1');

    expect(r.intent).toBe('create_invoice');
    expect(r.requiresConfirmation).toBe(true);
    expect(session.pendingAction).toBeDefined();
    expect((session.pendingAction as any).type).toBe('create_invoice');
  });

  it('prepares create_customer pending action', async () => {
    const { svc, session } = buildService({
      intent: 'create_customer',
      confidence: 0.95,
      language: 'fr',
      customer_name: 'Cheikh Ndiaye',
      customer_phone: '+221770000005',
      raw_input: '',
    });

    const r = await svc.processMessage(merchantId, 'créer client', 'sess-1');
    expect(r.intent).toBe('create_customer');
    expect(r.requiresConfirmation).toBe(true);
    expect((session.pendingAction as any).name).toBe('Cheikh Ndiaye');
  });

  it('cancels any pending action for cancel_action intent', async () => {
    const { svc, session } = buildService({
      intent: 'cancel_action',
      confidence: 0.99,
      language: 'fr',
      raw_input: 'annule',
    });
    session.pendingAction = { type: 'create_invoice' };

    const r = await svc.processMessage(merchantId, 'annule', 'sess-1');
    expect(r.intent).toBe('cancel_action');
    expect(r.requiresConfirmation).toBe(false);
  });

  it('escalates to form fallback after 3 consecutive clarifications', async () => {
    const { svc, session, metrics } = buildService({
      intent: 'ask_clarification',
      confidence: 0.95,
      language: 'fr',
      clarification_needed: 'Quel client ?',
      raw_input: '',
    });

    await svc.processMessage(merchantId, 'truc 1', 'sess-1');
    expect((session as any).consecutiveClarifications).toBe(1);

    await svc.processMessage(merchantId, 'truc 2', 'sess-1');
    expect((session as any).consecutiveClarifications).toBe(2);

    const r3 = await svc.processMessage(merchantId, 'truc 3', 'sess-1');
    expect(r3.intent).toBe('request_form');
    expect(r3.reply).toContain('formulaire');
    expect((session as any).consecutiveClarifications).toBe(0);
    expect(metrics.incrementClarificationEscalation).toHaveBeenCalledTimes(1);
  });

  it('falls back to a generic reply for unhandled intents', async () => {
    const { svc } = buildService({
      intent: 'send_invoice' as any,
      confidence: 0.95,
      language: 'fr',
      raw_input: '',
    });
    const r = await svc.processMessage(merchantId, 'envoyer la facture', 'sess-1');
    expect(r.intent).toBe('send_invoice');
    expect(r.requiresConfirmation).toBe(false);
  });
});
