import { IsString, IsOptional } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class SendInvoiceDto {
  @ApiPropertyOptional({ example: 'whatsapp', enum: ['whatsapp', 'email', 'sms'] })
  @IsOptional()
  @IsString()
  channel?: string;

  @ApiProperty({
    description:
      'Confirmation token issued by POST /conversations/sessions/:id/confirm or /invoices/:id/prepare-send',
  })
  @IsString()
  confirmationToken!: string;
}
