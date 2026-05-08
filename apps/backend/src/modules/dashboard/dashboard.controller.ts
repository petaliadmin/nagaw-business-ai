import { Controller, Get, UseGuards, Query } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth, ApiQuery } from '@nestjs/swagger';
import { DashboardService, DashboardPeriod, DashboardSeries } from './dashboard.service';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { JwtPayload } from '../auth/interfaces/jwt-payload.interface';

const VALID_PERIODS: DashboardPeriod[] = ['day', 'week', 'month', 'year', 'all'];

@ApiTags('dashboard')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller({ path: 'dashboard', version: '1' })
export class DashboardController {
  constructor(private readonly dashboardService: DashboardService) {}

  @Get('stats')
  @ApiOperation({ summary: 'Dashboard summary stats for current merchant' })
  @ApiQuery({ name: 'period', required: false, enum: VALID_PERIODS })
  getStats(@CurrentUser() user: JwtPayload, @Query('period') period?: string) {
    const p: DashboardPeriod = VALID_PERIODS.includes(period as DashboardPeriod)
      ? (period as DashboardPeriod)
      : 'month';
    return this.dashboardService.getStats(user.merchantId, p);
  }

  @Get('series')
  @ApiOperation({ summary: 'Time-series data for dashboard charts (last 12 months)' })
  getSeries(@CurrentUser() user: JwtPayload): Promise<DashboardSeries> {
    return this.dashboardService.getSeries(user.merchantId);
  }

  @Get('recent')
  @ApiOperation({ summary: 'Recent activity (invoices, quotes, customers)' })
  @ApiQuery({ name: 'limit', required: false, type: Number })
  getRecent(@CurrentUser() user: JwtPayload, @Query('limit') limit = 10) {
    return this.dashboardService.getRecent(user.merchantId, Number(limit));
  }
}
