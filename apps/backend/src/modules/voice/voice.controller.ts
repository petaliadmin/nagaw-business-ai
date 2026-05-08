import {
  BadRequestException,
  Controller,
  Post,
  UploadedFile,
  UseGuards,
  UseInterceptors,
  Body,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';

interface MulterFile {
  buffer: Buffer;
  originalname: string;
  mimetype: string;
  size: number;
}
import { ApiBearerAuth, ApiBody, ApiConsumes, ApiOperation, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { VoiceService } from './voice.service';

const MAX_AUDIO_BYTES = 20 * 1024 * 1024; // 20 MB

@ApiTags('voice')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller({ path: 'voice', version: '1' })
export class VoiceController {
  constructor(private readonly voiceService: VoiceService) {}

  @Post('transcribe')
  @ApiOperation({
    summary: 'Transcribe an audio file (Whisper). Returns text + detected language.',
  })
  @ApiConsumes('multipart/form-data')
  @ApiBody({
    schema: {
      type: 'object',
      properties: {
        file: { type: 'string', format: 'binary' },
        languageHint: { type: 'string', enum: ['fr', 'wo'], nullable: true },
      },
    },
  })
  @UseInterceptors(FileInterceptor('file', { limits: { fileSize: MAX_AUDIO_BYTES } }))
  async transcribe(@UploadedFile() file: MulterFile, @Body('languageHint') languageHint?: string) {
    if (!file) {
      throw new BadRequestException('Audio file is required (form field "file")');
    }
    return this.voiceService.transcribe(
      file.buffer,
      file.originalname || 'audio.webm',
      file.mimetype || 'audio/webm',
      languageHint === 'fr' || languageHint === 'wo' ? languageHint : undefined,
    );
  }
}
