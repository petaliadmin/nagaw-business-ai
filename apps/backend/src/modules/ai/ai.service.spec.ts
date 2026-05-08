import { ConfigService } from '@nestjs/config';
import { BadRequestException } from '@nestjs/common';
import { AiService } from './ai.service';

type ChatCompletionMock = ReturnType<typeof jest.fn>;

jest.mock('openai', () => {
  return jest.fn().mockImplementation(() => ({
    chat: {
      completions: {
        create: (global as any).__openaiCreate,
      },
    },
  }));
});

function makeConfig(overrides: Partial<Record<string, unknown>> = {}): ConfigService {
  const map: Record<string, unknown> = {
    'openai.apiKey': 'sk-test',
    'openai.model': 'gpt-4o',
    'openai.maxTokens': 1024,
    'openai.confidenceThreshold': 0.9,
    ...overrides,
  };
  return {
    get: (key: string, def?: unknown) => map[key] ?? def,
    getOrThrow: (key: string) => {
      const v = map[key];
      if (v === undefined) throw new Error(`Missing ${key}`);
      return v;
    },
  } as unknown as ConfigService;
}

function setOpenAIResponse(content: string | null) {
  const create: ChatCompletionMock = jest.fn().mockResolvedValue({
    choices: [{ message: { content } }],
  });
  (global as any).__openaiCreate = create;
  return create;
}

describe('AiService.extractIntent', () => {
  beforeEach(() => {
    jest.resetModules();
  });

  it('returns parsed extraction when JSON is valid and confidence >= threshold', async () => {
    setOpenAIResponse(
      JSON.stringify({
        intent: 'create_invoice',
        confidence: 0.95,
        language: 'fr',
        customer_name: 'Awa Diop',
        amount: 50000,
        raw_input: 'Facture pour Awa 50000',
      }),
    );

    const svc = new AiService(makeConfig());
    const result = await svc.extractIntent('Facture pour Awa 50000');

    expect(result.intent).toBe('create_invoice');
    expect(result.customer_name).toBe('Awa Diop');
    expect(result.amount).toBe(50000);
    expect(result.language).toBe('fr');
  });

  it('downgrades intent to ask_clarification when confidence below threshold', async () => {
    setOpenAIResponse(
      JSON.stringify({
        intent: 'create_invoice',
        confidence: 0.4,
        language: 'fr',
        raw_input: 'fait un truc',
      }),
    );

    const svc = new AiService(makeConfig());
    const result = await svc.extractIntent('fait un truc');

    expect(result.intent).toBe('ask_clarification');
  });

  it('throws BadRequest when JSON is invalid', async () => {
    setOpenAIResponse('not-json{');
    const svc = new AiService(makeConfig());
    await expect(svc.extractIntent('hello')).rejects.toThrow(BadRequestException);
  });

  it('throws BadRequest when content is empty', async () => {
    setOpenAIResponse(null);
    const svc = new AiService(makeConfig());
    await expect(svc.extractIntent('hello')).rejects.toThrow(BadRequestException);
  });

  it('throws BadRequest when intent is missing', async () => {
    setOpenAIResponse(JSON.stringify({ confidence: 0.95, language: 'fr', raw_input: 'x' }));
    const svc = new AiService(makeConfig());
    await expect(svc.extractIntent('x')).rejects.toThrow(BadRequestException);
  });

  it('throws BadRequest when confidence is out of range', async () => {
    setOpenAIResponse(
      JSON.stringify({
        intent: 'create_invoice',
        confidence: 2,
        language: 'fr',
        raw_input: 'x',
      }),
    );
    const svc = new AiService(makeConfig());
    await expect(svc.extractIntent('x')).rejects.toThrow(BadRequestException);
  });

  it('falls back to fr when language is not fr/wo', async () => {
    setOpenAIResponse(
      JSON.stringify({
        intent: 'create_invoice',
        confidence: 0.95,
        language: 'en',
        raw_input: 'x',
      }),
    );
    const svc = new AiService(makeConfig());
    const result = await svc.extractIntent('x');
    expect(result.language).toBe('fr');
  });

  it('preserves wolof language hint', async () => {
    setOpenAIResponse(
      JSON.stringify({
        intent: 'create_invoice',
        confidence: 0.95,
        language: 'wo',
        customer_name: 'Mariama',
        raw_input: 'Defal facture pour Mariama',
      }),
    );
    const svc = new AiService(makeConfig());
    const result = await svc.extractIntent('Defal facture pour Mariama');
    expect(result.language).toBe('wo');
    expect(result.customer_name).toBe('Mariama');
  });
});
