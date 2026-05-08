import { Injectable, OnModuleInit } from '@nestjs/common';
import { Registry, Counter, Histogram, Gauge, collectDefaultMetrics } from 'prom-client';

@Injectable()
export class MetricsService implements OnModuleInit {
  private readonly registry: Registry;

  readonly httpRequestsTotal: Counter<string>;
  readonly httpRequestDuration: Histogram<string>;
  readonly invoicesCreatedTotal: Counter<string>;
  readonly activeSessionsGauge: Gauge<string>;
  readonly aiExtractionConfidence: Histogram<string>;
  readonly aiExtractionTotal: Counter<string>;
  readonly aiClarificationEscalationsTotal: Counter<string>;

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

    this.aiExtractionConfidence = new Histogram({
      name: 'ai_extraction_confidence',
      help: 'Confidence scores returned by the NLU extraction step',
      labelNames: ['intent', 'language', 'provider'],
      buckets: [0.1, 0.25, 0.5, 0.7, 0.8, 0.85, 0.9, 0.95, 0.99],
      registers: [this.registry],
    });

    this.aiExtractionTotal = new Counter({
      name: 'ai_extraction_total',
      help: 'NLU extraction calls partitioned by outcome',
      labelNames: ['provider', 'outcome'],
      registers: [this.registry],
    });

    this.aiClarificationEscalationsTotal = new Counter({
      name: 'ai_clarification_escalations_total',
      help: 'Conversations escalated to a fallback form after repeated clarifications',
      registers: [this.registry],
    });
  }

  observeAiExtractionConfidence(
    intent: string,
    language: string,
    provider: string,
    confidence: number,
  ): void {
    this.aiExtractionConfidence.observe({ intent, language, provider }, confidence);
  }

  incrementAiExtraction(provider: string, outcome: 'success' | 'fallback' | 'error'): void {
    this.aiExtractionTotal.inc({ provider, outcome });
  }

  incrementClarificationEscalation(): void {
    this.aiClarificationEscalationsTotal.inc();
  }

  onModuleInit(): void {
    this.activeSessionsGauge.set(0);
  }

  incrementHttpRequests(method: string, route: string, statusCode: number): void {
    this.httpRequestsTotal.inc({ method, route, status_code: String(statusCode) });
  }

  observeRequestDuration(
    method: string,
    route: string,
    statusCode: number,
    durationSeconds: number,
  ): void {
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
