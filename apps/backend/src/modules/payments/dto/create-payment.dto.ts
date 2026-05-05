import {
  IsMongoId,
  IsNumber,
  IsOptional,
  IsString,
  IsEnum,
  IsDateString,
  Min,
  MaxLength,
} from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { PaymentMethod } from '../schemas/payment.schema';

export class CreatePaymentDto {
  @ApiProperty({ example: '60d21b4667d0d8992e610c85' })
  @IsMongoId()
  invoiceId!: string;

  @ApiProperty({ example: 150000 })
  @IsNumber()
  @Min(0)
  amount!: number;

  @ApiPropertyOptional({ example: 'XOF', default: 'XOF' })
  @IsOptional()
  @IsString()
  currency?: string;

  @ApiProperty({ enum: ['cash', 'mobile_money', 'bank_transfer', 'cheque'] })
  @IsEnum(['cash', 'mobile_money', 'bank_transfer', 'cheque'])
  method!: PaymentMethod;

  @ApiPropertyOptional({ example: 'TXN-001' })
  @IsOptional()
  @IsString()
  @MaxLength(100)
  reference?: string;

  @ApiPropertyOptional({ example: 'Partial payment received' })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  notes?: string;

  @ApiPropertyOptional({ example: '2025-06-01T10:00:00Z' })
  @IsOptional()
  @IsDateString()
  paidAt?: string;
}
