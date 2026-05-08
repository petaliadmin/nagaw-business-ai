import {
  Controller,
  Get,
  Post,
  Delete,
  Body,
  Param,
  Query,
  UseGuards,
  HttpCode,
  HttpStatus,
  ForbiddenException,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth, ApiQuery } from '@nestjs/swagger';
import { ConfigService } from '@nestjs/config';
import { InvoicesService } from './invoices.service';
import { CreateInvoiceDto } from './dto/create-invoice.dto';
import { SendInvoiceDto } from './dto/send-invoice.dto';
import { ConfirmationTokenService } from '../common/confirmation-token.service';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../../common/guards/roles.guard';
import { UserRole } from '../users/schemas/user.schema';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { IdempotencyKey } from '../../common/decorators/idempotency-key.decorator';
import { JwtPayload } from '../auth/interfaces/jwt-payload.interface';

@ApiTags('invoices')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Controller({ path: 'invoices', version: '1' })
export class InvoicesController {
  constructor(
    private readonly invoicesService: InvoicesService,
    private readonly confirmationTokens: ConfirmationTokenService,
    private readonly config: ConfigService,
  ) {}

  /** STAFF cannot send invoices above this XOF threshold (configurable). */
  private staffSendCap(): number {
    return this.config.get<number>('app.staffInvoiceSendCap', 1_000_000);
  }

  @Post()
  @ApiOperation({
    summary: 'Create invoice (draft). Pass Idempotency-Key header (UUID v4) to safely retry.',
  })
  create(
    @CurrentUser() user: JwtPayload,
    @Body() dto: CreateInvoiceDto,
    @IdempotencyKey() idempotencyKey?: string,
  ) {
    return this.invoicesService.create(user.merchantId, dto, idempotencyKey);
  }

  @Get()
  @ApiOperation({ summary: 'List invoices' })
  @ApiQuery({ name: 'page', required: false })
  @ApiQuery({ name: 'limit', required: false })
  @ApiQuery({ name: 'status', required: false })
  findAll(
    @CurrentUser() user: JwtPayload,
    @Query('page') page = 1,
    @Query('limit') limit = 20,
    @Query('status') status?: string,
  ) {
    return this.invoicesService.findAll(user.merchantId, Number(page), Number(limit), status);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get invoice by id' })
  findOne(@CurrentUser() user: JwtPayload, @Param('id') id: string) {
    return this.invoicesService.findById(user.merchantId, id);
  }

  @Post(':id/prepare-send')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Issue a confirmation token (TTL 5 min) required to send the invoice' })
  async prepareSend(@CurrentUser() user: JwtPayload, @Param('id') id: string) {
    await this.invoicesService.findById(user.merchantId, id);
    const token = await this.confirmationTokens.issue({
      merchantId: user.merchantId,
      sessionId: 'rest-prepare',
      action: 'invoice.send',
      targetId: id,
    });
    return { confirmationToken: token, expiresInSeconds: 300 };
  }

  @Post(':id/send')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Send invoice (requires confirmationToken from /prepare-send or chat confirm).',
  })
  async send(
    @CurrentUser() user: JwtPayload,
    @Param('id') id: string,
    @Body() dto: SendInvoiceDto,
  ) {
    const invoice = await this.invoicesService.findById(user.merchantId, id);
    if (user.role === UserRole.STAFF && invoice.total > this.staffSendCap()) {
      throw new ForbiddenException(
        `STAFF role cannot send invoices above ${this.staffSendCap()} ${invoice.currency}`,
      );
    }
    await this.confirmationTokens.verifyAndConsume(dto.confirmationToken, {
      merchantId: user.merchantId,
      action: 'invoice.send',
      targetId: id,
    });
    return this.invoicesService.markAsSent(user.merchantId, id, dto.channel ?? 'whatsapp');
  }

  @Post(':id/pay')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Mark invoice as paid' })
  markPaid(@CurrentUser() user: JwtPayload, @Param('id') id: string) {
    return this.invoicesService.markAsPaid(user.merchantId, id);
  }

  @Post(':id/cancel')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Cancel invoice' })
  cancel(@CurrentUser() user: JwtPayload, @Param('id') id: string) {
    return this.invoicesService.cancel(user.merchantId, id);
  }

  @Delete(':id')
  @HttpCode(HttpStatus.NO_CONTENT)
  @ApiOperation({ summary: 'Delete invoice (soft)' })
  remove(@CurrentUser() user: JwtPayload, @Param('id') id: string) {
    return this.invoicesService.softDelete(user.merchantId, id);
  }
}
