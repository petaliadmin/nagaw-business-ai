import { IsEnum, IsMongoId, IsOptional, IsString, MaxLength } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { PaymentProviderName } from '../schemas/payment.schema';

export class InitiatePaymentDto {
  @ApiProperty({ example: '60d21b4667d0d8992e610c85' })
  @IsMongoId()
  invoiceId!: string;

  @ApiProperty({ enum: ['wave', 'orange_money', 'mock'] })
  @IsEnum(['wave', 'orange_money', 'mock'])
  provider!: PaymentProviderName;

  @ApiPropertyOptional({ example: '+221770000000' })
  @IsOptional()
  @IsString()
  @MaxLength(32)
  customerPhone?: string;

  @ApiPropertyOptional({ example: 'Paiement facture #INV-2025-0001' })
  @IsOptional()
  @IsString()
  @MaxLength(200)
  description?: string;
}
