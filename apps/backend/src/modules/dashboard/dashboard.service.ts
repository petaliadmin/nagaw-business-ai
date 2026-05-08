import { Inject, Injectable } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { CACHE_MANAGER } from '@nestjs/cache-manager';
import type { Cache } from 'cache-manager';
import { Model, Types } from 'mongoose';
import { Invoice, InvoiceDocument } from '../invoices/schemas/invoice.schema';
import { Customer, CustomerDocument } from '../customers/schemas/customer.schema';
import { Quote, QuoteDocument } from '../quotes/schemas/quote.schema';

export type DashboardPeriod = 'day' | 'week' | 'month' | 'year' | 'all';

export interface SeriesDataPoint {
  month: string; // 'YYYY-MM'
  revenue: number;
}

export interface DashboardSeries {
  revenueByMonth: SeriesDataPoint[];
  invoiceStatusBreakdown: Record<string, number>;
  topClients: Array<{ name: string; totalPaid: number; invoiceCount: number }>;
  currency: string;
}

export interface DashboardStats {
  totalCustomers: number;
  totalInvoices: number;
  pendingInvoices: number;
  overdueInvoices: number;
  totalRevenue: number;
  periodRevenue: number;
  outstandingAmount: number;
  topCustomers: Array<{
    customerId: string;
    name: string;
    totalPaid: number;
    invoiceCount: number;
  }>;
  period: DashboardPeriod;
  currency: string;
}

export interface RecentItem {
  type: 'invoice' | 'quote' | 'customer';
  id: string;
  title: string;
  subtitle?: string;
  amount?: number;
  currency?: string;
  status?: string;
  createdAt: Date;
}

@Injectable()
export class DashboardService {
  constructor(
    @InjectModel(Invoice.name) private readonly invoiceModel: Model<InvoiceDocument>,
    @InjectModel(Customer.name) private readonly customerModel: Model<CustomerDocument>,
    @InjectModel(Quote.name) private readonly quoteModel: Model<QuoteDocument>,
    @Inject(CACHE_MANAGER) private readonly cache: Cache,
  ) {}

  async getStats(merchantId: string, period: DashboardPeriod = 'month'): Promise<DashboardStats> {
    const cacheKey = `dashboard:stats:${merchantId}:${period}`;
    const cached = await this.cache.get<DashboardStats>(cacheKey);
    if (cached) return cached;

    const merchantOid = new Types.ObjectId(merchantId);
    const periodStart = this.periodStart(period);

    const [
      totalCustomers,
      totalInvoices,
      pendingInvoices,
      paidInvoicesAgg,
      periodRevenueAgg,
      overdueInvoices,
      outstandingAgg,
      topCustomersAgg,
    ] = await Promise.all([
      this.customerModel.countDocuments({ merchantId: merchantOid, deletedAt: null }),
      this.invoiceModel.countDocuments({ merchantId: merchantOid, deletedAt: null }),
      this.invoiceModel.countDocuments({
        merchantId: merchantOid,
        status: { $in: ['draft', 'sent'] },
        deletedAt: null,
      }),
      this.invoiceModel.aggregate<{ _id: null; total: number }>([
        { $match: { merchantId: merchantOid, status: 'paid', deletedAt: null } },
        { $group: { _id: null, total: { $sum: '$total' } } },
      ]),
      this.invoiceModel.aggregate<{ _id: null; total: number }>([
        {
          $match: {
            merchantId: merchantOid,
            status: 'paid',
            ...(periodStart ? { paidAt: { $gte: periodStart } } : {}),
            deletedAt: null,
          },
        },
        { $group: { _id: null, total: { $sum: '$total' } } },
      ]),
      this.invoiceModel.countDocuments({
        merchantId: merchantOid,
        status: 'overdue',
        deletedAt: null,
      }),
      this.invoiceModel.aggregate<{ _id: null; total: number }>([
        {
          $match: {
            merchantId: merchantOid,
            status: { $in: ['sent', 'overdue'] },
            deletedAt: null,
          },
        },
        { $group: { _id: null, total: { $sum: '$total' } } },
      ]),
      this.invoiceModel.aggregate<{
        _id: Types.ObjectId;
        name: string;
        totalPaid: number;
        invoiceCount: number;
      }>([
        {
          $match: {
            merchantId: merchantOid,
            status: 'paid',
            deletedAt: null,
          },
        },
        {
          $group: {
            _id: '$customerId',
            name: { $first: '$customerName' },
            totalPaid: { $sum: '$total' },
            invoiceCount: { $sum: 1 },
          },
        },
        { $sort: { totalPaid: -1 } },
        { $limit: 5 },
      ]),
    ]);

    const stats: DashboardStats = {
      totalCustomers,
      totalInvoices,
      pendingInvoices,
      overdueInvoices,
      totalRevenue: paidInvoicesAgg[0]?.total ?? 0,
      periodRevenue: periodRevenueAgg[0]?.total ?? 0,
      outstandingAmount: outstandingAgg[0]?.total ?? 0,
      topCustomers: topCustomersAgg.map((c) => ({
        customerId: String(c._id),
        name: c.name,
        totalPaid: c.totalPaid,
        invoiceCount: c.invoiceCount,
      })),
      period,
      currency: 'XOF',
    };

    await this.cache.set(cacheKey, stats, 60_000);
    return stats;
  }

  private periodStart(period: DashboardPeriod): Date | null {
    const now = new Date();
    switch (period) {
      case 'day': {
        const d = new Date(now);
        d.setHours(0, 0, 0, 0);
        return d;
      }
      case 'week': {
        const d = new Date(now);
        const day = d.getDay() === 0 ? 6 : d.getDay() - 1;
        d.setDate(d.getDate() - day);
        d.setHours(0, 0, 0, 0);
        return d;
      }
      case 'month': {
        const d = new Date(now);
        d.setDate(1);
        d.setHours(0, 0, 0, 0);
        return d;
      }
      case 'year': {
        const d = new Date(now);
        d.setMonth(0, 1);
        d.setHours(0, 0, 0, 0);
        return d;
      }
      case 'all':
      default:
        return null;
    }
  }

  async getSeries(merchantId: string): Promise<DashboardSeries> {
    const cacheKey = `dashboard:series:${merchantId}`;
    const cached = await this.cache.get<DashboardSeries>(cacheKey);
    if (cached) return cached;

    const merchantOid = new Types.ObjectId(merchantId);
    const since = new Date();
    since.setFullYear(since.getFullYear() - 1); // last 12 months

    const [monthlyRevenue, statusBreakdown, topClientsAgg] = await Promise.all([
      this.invoiceModel.aggregate<{ _id: string; revenue: number }>([
        {
          $match: {
            merchantId: merchantOid,
            status: 'paid',
            deletedAt: null,
            paidAt: { $gte: since },
          },
        },
        {
          $group: {
            _id: { $dateToString: { format: '%Y-%m', date: '$paidAt' } },
            revenue: { $sum: '$total' },
          },
        },
        { $sort: { _id: 1 } },
      ]),
      this.invoiceModel.aggregate<{ _id: string; count: number }>([
        { $match: { merchantId: merchantOid, deletedAt: null } },
        { $group: { _id: '$status', count: { $sum: 1 } } },
      ]),
      this.invoiceModel.aggregate<{
        _id: Types.ObjectId;
        name: string;
        totalPaid: number;
        invoiceCount: number;
      }>([
        { $match: { merchantId: merchantOid, status: 'paid', deletedAt: null } },
        {
          $group: {
            _id: '$customerId',
            name: { $first: '$customerName' },
            totalPaid: { $sum: '$total' },
            invoiceCount: { $sum: 1 },
          },
        },
        { $sort: { totalPaid: -1 } },
        { $limit: 5 },
      ]),
    ]);

    const series: DashboardSeries = {
      revenueByMonth: monthlyRevenue.map((d) => ({ month: d._id, revenue: d.revenue })),
      invoiceStatusBreakdown: statusBreakdown.reduce<Record<string, number>>((acc, s) => {
        acc[s._id] = s.count;
        return acc;
      }, {}),
      topClients: topClientsAgg.map((c) => ({
        name: c.name,
        totalPaid: c.totalPaid,
        invoiceCount: c.invoiceCount,
      })),
      currency: 'XOF',
    };

    await this.cache.set(cacheKey, series, 120_000); // 2 min TTL
    return series;
  }

  async getRecent(merchantId: string, limit = 10): Promise<RecentItem[]> {
    const merchantOid = new Types.ObjectId(merchantId);

    const [invoices, quotes, customers] = await Promise.all([
      this.invoiceModel
        .find({ merchantId: merchantOid, deletedAt: null })
        .sort({ createdAt: -1 })
        .limit(limit)
        .lean(),
      this.quoteModel
        .find({ merchantId: merchantOid, deletedAt: null })
        .sort({ createdAt: -1 })
        .limit(limit)
        .lean(),
      this.customerModel
        .find({ merchantId: merchantOid, deletedAt: null })
        .sort({ createdAt: -1 })
        .limit(limit)
        .lean(),
    ]);

    const items: RecentItem[] = [
      ...invoices.map((i) => ({
        type: 'invoice' as const,
        id: String(i._id),
        title: `Facture ${i.number}`,
        subtitle: i.customerName,
        amount: i.total,
        currency: i.currency,
        status: i.status,
        createdAt: (i as { createdAt?: Date }).createdAt ?? new Date(),
      })),
      ...quotes.map((q) => ({
        type: 'quote' as const,
        id: String(q._id),
        title: `Devis ${(q as { number?: string }).number ?? ''}`.trim(),
        subtitle: (q as { customerName?: string }).customerName,
        amount: (q as { total?: number }).total,
        currency: (q as { currency?: string }).currency,
        status: (q as { status?: string }).status,
        createdAt: (q as { createdAt?: Date }).createdAt ?? new Date(),
      })),
      ...customers.map((c) => ({
        type: 'customer' as const,
        id: String(c._id),
        title: (c as { name?: string }).name ?? 'Client',
        subtitle: (c as { phone?: string }).phone,
        createdAt: (c as { createdAt?: Date }).createdAt ?? new Date(),
      })),
    ];

    return items.sort((a, b) => b.createdAt.getTime() - a.createdAt.getTime()).slice(0, limit);
  }
}
