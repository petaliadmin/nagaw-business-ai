import { IsString, IsOptional, MaxLength } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class ProcessMessageDto {
  @ApiProperty({ example: 'Facture de 200000 pour Abdou Faye pour 10 PC' })
  @IsString()
  @MaxLength(2000)
  message!: string;

  @ApiPropertyOptional({ example: 'conv_abc123' })
  @IsOptional()
  @IsString()
  sessionId?: string;

  @ApiPropertyOptional({ example: 'fr', enum: ['fr', 'wo'] })
  @IsOptional()
  @IsString()
  language?: string;
}
