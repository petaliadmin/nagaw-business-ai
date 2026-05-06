import {
  IsMongoId, IsDateString, IsOptional, IsString, IsEnum,
} from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { ReminderChannel } from '../schemas/reminder.schema';

export class CreateReminderDto {
  @ApiProperty({ example: '60d21b4667d0d8992e610c85' })
  @IsMongoId()
  invoiceId!: string;

  @ApiProperty({ example: '60d21b4667d0d8992e610c85' })
  @IsMongoId()
  customerId!: string;

  @ApiPropertyOptional({ example: '+221771234567' })
  @IsOptional()
  @IsString()
  customerPhone?: string;

  @ApiProperty({ example: '2025-06-15T09:00:00Z' })
  @IsDateString()
  scheduledAt!: string;

  @ApiPropertyOptional({ enum: ['whatsapp', 'email', 'sms'], default: 'whatsapp' })
  @IsOptional()
  @IsEnum(['whatsapp', 'email', 'sms'])
  channel?: ReminderChannel;
}
