import {
  Controller, Get, Post, Delete, Body, Param, Query,
  UseGuards, HttpCode, HttpStatus,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth, ApiQuery } from '@nestjs/swagger';
import { QuotesService } from './quotes.service';
import { CreateQuoteDto } from './dto/create-quote.dto';
import { SendQuoteDto } from './dto/send-quote.dto';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { JwtPayload } from '../auth/interfaces/jwt-payload.interface';

@ApiTags('quotes')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller({ path: 'quotes', version: '1' })
export class QuotesController {
  constructor(private readonly quotesService: QuotesService) {}

  @Post()
  @ApiOperation({ summary: 'Create quote (draft)' })
  create(@CurrentUser() user: JwtPayload, @Body() dto: CreateQuoteDto) {
    return this.quotesService.create(user.merchantId, dto);
  }

  @Get()
  @ApiOperation({ summary: 'List quotes' })
  @ApiQuery({ name: 'page', required: false })
  @ApiQuery({ name: 'limit', required: false })
  @ApiQuery({ name: 'status', required: false })
  findAll(
    @CurrentUser() user: JwtPayload,
    @Query('page') page = 1,
    @Query('limit') limit = 20,
    @Query('status') status?: string,
  ) {
    return this.quotesService.findAll(user.merchantId, Number(page), Number(limit), status);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get quote by id' })
  findOne(@CurrentUser() user: JwtPayload, @Param('id') id: string) {
    return this.quotesService.findById(user.merchantId, id);
  }

  @Post(':id/send')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Send quote to customer' })
  send(
    @CurrentUser() user: JwtPayload,
    @Param('id') id: string,
    @Body() _dto: SendQuoteDto,
  ) {
    return this.quotesService.markAsSent(user.merchantId, id);
  }

  @Post(':id/accept')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Mark quote as accepted' })
  accept(@CurrentUser() user: JwtPayload, @Param('id') id: string) {
    return this.quotesService.accept(user.merchantId, id);
  }

  @Post(':id/reject')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Mark quote as rejected' })
  reject(@CurrentUser() user: JwtPayload, @Param('id') id: string) {
    return this.quotesService.reject(user.merchantId, id);
  }

  @Delete(':id')
  @HttpCode(HttpStatus.NO_CONTENT)
  @ApiOperation({ summary: 'Delete quote (soft)' })
  remove(@CurrentUser() user: JwtPayload, @Param('id') id: string) {
    return this.quotesService.softDelete(user.merchantId, id);
  }
}
