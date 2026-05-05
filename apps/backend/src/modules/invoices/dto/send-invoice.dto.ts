import { IsString, IsOptional } from 'class-validator';
import { ApiPropertyOptional } from '@nestjs/swagger';

export class SendInvoiceDto {
  @ApiPropertyOptional({ example: 'whatsapp', enum: ['whatsapp', 'email', 'sms'] })
  @IsOptional()
  @IsString()
  channel?: string;
}
