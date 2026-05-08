import { Injectable, BadRequestException, Logger, Optional } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import OpenAI from 'openai';
import { AIExtractionResult } from '@nagaw/shared';
import { EXTRACTION_SYSTEM_PROMPT, buildExtractionPrompt } from './prompts/extraction.prompt';
import {
  EXTRACTION_SYSTEM_PROMPT_V2,
  buildExtractionPromptV2,
} from './prompts/extraction.v2.prompt';
import { MetricsService } from '../metrics/metrics.service';

type PromptVersion = 'v1' | 'v2';

@Injectable()
export class AiService {
  private readonly openai: OpenAI;
  private readonly model: string;
  private readonly fallbackModel: string;
  private readonly maxTokens: number;
  private readonly confidenceThreshold: number;
  private readonly promptVersion: PromptVersion;
  private readonly logger = new Logger(AiService.name);

  constructor(
    private readonly config: ConfigService,
    @Optional() private readonly metrics?: MetricsService,
  ) {
    this.openai = new OpenAI({
      apiKey: config.getOrThrow<string>('openai.apiKey'),
    });
    this.model = config.get<string>('openai.model', 'gpt-4o');
    this.fallbackModel = config.get<string>('openai.fallbackModel', 'gpt-4o-mini');
    this.maxTokens = config.get<number>('openai.maxTokens', 1024);
    this.confidenceThreshold = config.get<number>('openai.confidenceThreshold', 0.9);
    const requested = config.get<string>('openai.promptVersion', 'v2');
    this.promptVersion = requested === 'v1' ? 'v1' : 'v2';
  }

  async extractIntent(message: string, context?: string): Promise<AIExtractionResult> {
    const { system, user } = this.buildPrompt(message, context);

    const primary = await this.callProvider(this.model, system, user, 'primary');
    if (primary.parsed) return primary.parsed;

    this.logger.warn(
      `Primary model ${this.model} failed (${primary.reason}); trying fallback ${this.fallbackModel}`,
    );
    const fallback = await this.callProvider(this.fallbackModel, system, user, 'fallback');
    if (fallback.parsed) return fallback.parsed;

    this.metrics?.incrementAiExtraction('fallback', 'error');
    throw new BadRequestException(
      `AI extraction failed (primary: ${primary.reason}, fallback: ${fallback.reason})`,
    );
  }

  private buildPrompt(message: string, context?: string): { system: string; user: string } {
    if (this.promptVersion === 'v2') {
      return {
        system: EXTRACTION_SYSTEM_PROMPT_V2,
        user: buildExtractionPromptV2(message, context),
      };
    }
    return { system: EXTRACTION_SYSTEM_PROMPT, user: buildExtractionPrompt(message, context) };
  }

  private async callProvider(
    model: string,
    system: string,
    user: string,
    label: 'primary' | 'fallback',
  ): Promise<{ parsed?: AIExtractionResult; reason?: string }> {
    try {
      const response = await this.openai.chat.completions.create({
        model,
        max_tokens: this.maxTokens,
        temperature: 0,
        response_format: { type: 'json_object' },
        messages: [
          { role: 'system', content: system },
          { role: 'user', content: user },
        ],
      });

      const raw = response.choices[0]?.message?.content;
      if (!raw) {
        this.metrics?.incrementAiExtraction(label, 'error');
        return { reason: 'empty_response' };
      }

      let parsed: AIExtractionResult;
      try {
        parsed = JSON.parse(raw) as AIExtractionResult;
      } catch {
        this.logger.error(`Failed to parse AI response (${label}): ${raw}`);
        this.metrics?.incrementAiExtraction(label, 'error');
        return { reason: 'invalid_json' };
      }

      this.validateExtraction(parsed);

      this.metrics?.observeAiExtractionConfidence(
        parsed.intent ?? 'unknown',
        parsed.language ?? 'fr',
        label,
        parsed.confidence,
      );

      if (parsed.confidence < this.confidenceThreshold) {
        parsed.intent = 'ask_clarification';
      }

      this.metrics?.incrementAiExtraction(label, label === 'fallback' ? 'fallback' : 'success');
      return { parsed };
    } catch (err) {
      this.metrics?.incrementAiExtraction(label, 'error');
      const reason = err instanceof Error ? err.message : 'unknown_error';
      this.logger.error(`Provider ${label}/${model} threw: ${reason}`);
      return { reason };
    }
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
