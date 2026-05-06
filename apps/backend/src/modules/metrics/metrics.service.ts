import { Injectable, OnModuleInit } from '@nestjs/common';
import {
  Registry,
  Counter,
  Histogram,
  Gauge,
  collectDefaultMetrics,
} from 'prom-client';

@Injectable()
export class MetricsService implements OnModuleInit {
  private readonly registry: Registry;

  readonly httpRequestsTotal: Counter<string>;
  readonly httpRequestDuration: Histogram<string>;
  readonly invoicesCreatedTotal: Counter<string>;
  readonly activeSessionsGauge: Gauge<string>;

  constructor() {
    this.registry = new Registry();

    collectDefaultMetrics({ register: this.registry });

    this.httpRequestsTotal = new Counter({
      name: 'http_requests_total',
      help: 'Total number of HTTP requests',
      labelNames: ['method', 'route', 'status_code'],
      registers: [this.registry],
    });

    this.httpRequestDuration = new Histogram({
      name: 'http_request_duration_seconds',
      help: 'HTTP request duration in seconds',
      labelNames: ['method', 'route', 'status_code'],
      buckets: [0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5, 10],
      registers: [this.registry],
    });

    this.invoicesCreatedTotal = new Counter({
      name: 'invoices_created_total',
      help: 'Total number of invoices created',
      labelNames: ['merchant_id', 'currency'],
      registers: [this.registry],
    });

    this.activeSessionsGauge = new Gauge({
      name: 'active_sessions',
      help: 'Number of currently active sessions',
      registers: [this.registry],
    });
  }

  onModuleInit(): void {
    this.activeSessionsGauge.set(0);
  }

  incrementHttpRequests(method: string, route: string, statusCode: number): void {
    this.httpRequestsTotal.inc({ method, route, status_code: String(statusCode) });
  }

  observeRequestDuration(method: string, route: string, statusCode: number, durationSeconds: number): void {
    this.httpRequestDuration.observe(
      { method, route, status_code: String(statusCode) },
      durationSeconds,
    );
  }

  incrementInvoicesCreated(merchantId: string, currency: string): void {
    this.invoicesCreatedTotal.inc({ merchant_id: merchantId, currency });
  }

  incrementActiveSessions(): void {
    this.activeSessionsGauge.inc();
  }

  decrementActiveSessions(): void {
    this.activeSessionsGauge.dec();
  }

  async getMetrics(): Promise<string> {
    return this.registry.metrics();
  }

  getContentType(): string {
    return this.registry.contentType;
  }
}
