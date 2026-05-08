import {
  BadRequestException,
  Injectable,
  InternalServerErrorException,
  Logger,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import axios, { AxiosError, AxiosInstance } from 'axios';

export interface TranscriptionResult {
  text: string;
  language: string;
  durationMs?: number;
}

interface WhisperResponse {
  text?: string;
  language?: string;
  duration?: number;
}

@Injectable()
export class VoiceService {
  private readonly logger = new Logger(VoiceService.name);
  private readonly http: AxiosInstance;
  private readonly model: string;

  constructor(private readonly config: ConfigService) {
    const apiKey = this.config.get<string>('openai.apiKey') ?? '';
    this.model = this.config.get<string>('OPENAI_WHISPER_MODEL') ?? 'whisper-1';

    this.http = axios.create({
      baseURL: 'https://api.openai.com/v1',
      headers: { Authorization: `Bearer ${apiKey}` },
      timeout: 60_000,
    });
  }

  async transcribe(
    audio: Buffer,
    filename: string,
    mimeType: string,
    languageHint?: string,
  ): Promise<TranscriptionResult> {
    if (!audio || audio.length === 0) {
      throw new BadRequestException('Empty audio payload');
    }

    const FormData = (await import('form-data')).default;
    const form = new FormData();
    form.append('file', audio, { filename, contentType: mimeType });
    form.append('model', this.model);
    form.append('response_format', 'verbose_json');
    if (languageHint) form.append('language', languageHint);

    try {
      const { data } = await this.http.post<WhisperResponse>('/audio/transcriptions', form, {
        headers: form.getHeaders(),
        maxBodyLength: 25 * 1024 * 1024,
      });

      const text = data.text?.trim() ?? '';
      const detected = (data.language ?? '').toLowerCase();
      const language = this.normalizeLanguage(detected, text);

      return {
        text,
        language,
        durationMs: data.duration ? Math.round(data.duration * 1000) : undefined,
      };
    } catch (err) {
      const ax = err as AxiosError<{ error?: { message?: string } }>;
      const detail = ax.response?.data?.error?.message ?? ax.message;
      this.logger.error(`Whisper transcription failed: ${detail}`);
      throw new InternalServerErrorException('Voice transcription failed');
    }
  }

  private normalizeLanguage(detected: string, text: string): string {
    if (detected === 'fr' || detected === 'french') return 'fr';
    if (detected === 'wo' || detected === 'wolof') return 'wo';
    if (this.containsWolofMarkers(text)) return 'wo';
    return detected || 'fr';
  }

  private containsWolofMarkers(text: string): boolean {
    const t = text.toLowerCase();
    const markers = [' nañu ', ' bul ', ' ngir ', ' yaa ', ' baña ', ' jox ', ' jokk ', ' ñu '];
    return markers.some((m) => t.includes(m));
  }
}
