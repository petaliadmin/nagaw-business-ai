import { Injectable, BadRequestException, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import OpenAI from 'openai';
import { AIExtractionResult } from '@nagaw/shared';
import { EXTRACTION_SYSTEM_PROMPT, buildExtractionPrompt } from './prompts/extraction.prompt';

@Injectable()
export class AiService {
  private readonly openai: OpenAI;
  private readonly model: string;
  private readonly maxTokens: number;
  private readonly confidenceThreshold: number;
  private readonly logger = new Logger(AiService.name);

  constructor(private readonly config: ConfigService) {
    this.openai = new OpenAI({
      apiKey: config.getOrThrow<string>('openai.apiKey'),
    });
    this.model = config.get<string>('openai.model', 'gpt-4o');
    this.maxTokens = config.get<number>('openai.maxTokens', 1024);
    this.confidenceThreshold = config.get<number>('openai.confidenceThreshold', 0.9);
  }

  async extractIntent(
    message: string,
    context?: string,
  ): Promise<AIExtractionResult> {
    const userContent = buildExtractionPrompt(message, context);

    const response = await this.openai.chat.completions.create({
      model: this.model,
      max_tokens: this.maxTokens,
      temperature: 0,
      response_format: { type: 'json_object' },
      messages: [
        { role: 'system', content: EXTRACTION_SYSTEM_PROMPT },
        { role: 'user', content: userContent },
      ],
    });

    const raw = response.choices[0]?.message?.content;
    if (!raw) {
      throw new BadRequestException('AI returned empty response');
    }

    let parsed: AIExtractionResult;
    try {
      parsed = JSON.parse(raw) as AIExtractionResult;
    } catch {
      this.logger.error(`Failed to parse AI response: ${raw}`);
      throw new BadRequestException('AI returned invalid JSON');
    }

    this.validateExtraction(parsed);

    if (parsed.confidence < this.confidenceThreshold) {
      parsed.intent = 'ask_clarification';
    }

    return parsed;
  }

  private validateExtraction(data: AIExtractionResult): void {
    if (!data.intent) throw new BadRequestException('AI missing intent');
    if (typeof data.confidence !== 'number' || data.confidence < 0 || data.confidence > 1) {
      throw new BadRequestException('AI invalid confidence score');
    }
    if (!['fr', 'wo'].includes(data.language)) {
      data.language = 'fr';
    }
  }
}
