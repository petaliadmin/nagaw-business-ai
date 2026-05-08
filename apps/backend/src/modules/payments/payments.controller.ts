import {
  Controller,
  Get,
  Post,
  Body,
  Param,
  Query,
  UseGuards,
  HttpCode,
  HttpStatus,
  Req,
  Headers,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth, ApiQuery, ApiParam } from '@nestjs/swagger';
import { Request } from 'express';
import { PaymentsService } from './payments.service';
import { CreatePaymentDto } from './dto/create-payment.dto';
import { InitiatePaymentDto } from './dto/initiate-payment.dto';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { JwtPayload } from '../auth/interfaces/jwt-payload.interface';

interface RawBodyRequest extends Request {
  rawBody?: Buffer;
}

@ApiTags('payments')
@Controller({ version: '1' })
export class PaymentsController {
  constructor(private readonly paymentsService: PaymentsService) {}

  @Post('payments/webhook/:provider')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Receive payment provider webhook (HMAC verified)' })
  @ApiParam({ name: 'provider', enum: ['wave', 'orange_money', 'mock'] })
  async webhook(
    @Param('provider') provider: string,
    @Req() req: RawBodyRequest,
    @Headers('x-signature') xSignature?: string,
    @Headers('x-webhook-signature') xWebhookSignature?: string,
    @Headers('wave-signature') waveSignature?: string,
  ) {
    const rawBody = req.rawBody?.toString('utf8') ?? JSON.stringify(req.body ?? {});
    const signature = xSignature ?? xWebhookSignature ?? waveSignature;
    const payload = (req.body ?? {}) as Record<string, unknown>;
    return this.paymentsService.handleWebhook(provider, rawBody, signature, payload);
  }

  @Post('payments/initiate')
  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Initiate a Wave / Orange Money payment for an invoice' })
  initiate(@CurrentUser() user: JwtPayload, @Body() dto: InitiatePaymentDto) {
    return this.paymentsService.initiate(user.merchantId, dto);
  }

  @Post('payments')
  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Record a manual payment (cash, transfer, etc.)' })
  create(@CurrentUser() user: JwtPayload, @Body() dto: CreatePaymentDto) {
    return this.paymentsService.create(user.merchantId, dto);
  }

  @Get('payments')
  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @ApiOperation({ summary: 'List all payments for merchant' })
  @ApiQuery({ name: 'page', required: false })
  @ApiQuery({ name: 'limit', required: false })
  findAll(@CurrentUser() user: JwtPayload, @Query('page') page = 1, @Query('limit') limit = 20) {
    return this.paymentsService.findAll(user.merchantId, Number(page), Number(limit));
  }

  @Get('invoices/:invoiceId/payments')
  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @ApiOperation({ summary: 'List payments for a specific invoice' })
  findByInvoice(@CurrentUser() user: JwtPayload, @Param('invoiceId') invoiceId: string) {
    return this.paymentsService.findByInvoice(user.merchantId, invoiceId);
  }
}
