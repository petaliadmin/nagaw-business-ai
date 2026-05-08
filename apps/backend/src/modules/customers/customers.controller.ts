import {
  Controller,
  Get,
  Post,
  Patch,
  Delete,
  Body,
  Param,
  Query,
  UseGuards,
  HttpCode,
  HttpStatus,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth, ApiQuery } from '@nestjs/swagger';
import { CustomersService } from './customers.service';
import { CreateCustomerDto } from './dto/create-customer.dto';
import { UpdateCustomerDto } from './dto/update-customer.dto';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../../common/guards/roles.guard';
import { Roles } from '../../common/decorators/roles.decorator';
import { UserRole } from '../users/schemas/user.schema';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { JwtPayload } from '../auth/interfaces/jwt-payload.interface';

@ApiTags('customers')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Controller({ path: 'customers', version: '1' })
export class CustomersController {
  constructor(private readonly customersService: CustomersService) {}

  @Post()
  @ApiOperation({ summary: 'Create customer' })
  create(@CurrentUser() user: JwtPayload, @Body() dto: CreateCustomerDto) {
    return this.customersService.create(user.merchantId, dto);
  }

  @Get()
  @ApiOperation({ summary: 'List customers' })
  @ApiQuery({ name: 'page', required: false, type: Number })
  @ApiQuery({ name: 'limit', required: false, type: Number })
  findAll(@CurrentUser() user: JwtPayload, @Query('page') page = 1, @Query('limit') limit = 20) {
    return this.customersService.findAll(user.merchantId, Number(page), Number(limit));
  }

  @Get('search')
  @ApiOperation({ summary: 'Search customers' })
  search(@CurrentUser() user: JwtPayload, @Query('q') query: string) {
    return this.customersService.search(user.merchantId, query);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get customer by id' })
  findOne(@CurrentUser() user: JwtPayload, @Param('id') id: string) {
    return this.customersService.findById(user.merchantId, id);
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Update customer' })
  update(@CurrentUser() user: JwtPayload, @Param('id') id: string, @Body() dto: UpdateCustomerDto) {
    return this.customersService.update(user.merchantId, id, dto);
  }

  @Delete(':id')
  @HttpCode(HttpStatus.NO_CONTENT)
  @Roles(UserRole.OWNER)
  @ApiOperation({ summary: 'Delete customer (soft) — OWNER only' })
  remove(@CurrentUser() user: JwtPayload, @Param('id') id: string) {
    return this.customersService.softDelete(user.merchantId, id);
  }
}
