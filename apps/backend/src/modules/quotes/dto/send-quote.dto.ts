import { IsOptional, IsString, IsEnum } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class SendQuoteDto {
  @ApiPropertyOptional({ enum: ['whatsapp', 'email'], default: 'whatsapp' })
  @IsOptional()
  @IsEnum(['whatsapp', 'email'])
  channel?: 'whatsapp' | 'email';

  @ApiPropertyOptional({ example: 'Please find our quote attached.' })
  @IsOptional()
  @IsString()
  message?: string;

  @ApiProperty({
    description:
      'Confirmation token issued by POST /conversations/sessions/:id/confirm or /quotes/:id/prepare-send',
  })
  @IsString()
  confirmationToken!: string;
}
