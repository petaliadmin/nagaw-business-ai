export class InvoiceCreatedEvent {
  constructor(
    public readonly invoiceId: string,
    public readonly merchantId: string,
    public readonly customerId: string,
    public readonly customerPhone?: string,
    public readonly customerEmail?: string,
  ) {}
}

export class InvoiceSentEvent {
  constructor(
    public readonly invoiceId: string,
    public readonly merchantId: string,
    public readonly channel: string,
    public readonly customerPhone?: string,
  ) {}
}

export class InvoiceSendFailedEvent {
  constructor(
    public readonly invoiceId: string,
    public readonly merchantId: string,
    public readonly channel: string,
    public readonly reason: string,
    public readonly customerPhone?: string,
  ) {}
}

export class InvoicePaidEvent {
  constructor(
    public readonly invoiceId: string,
    public readonly merchantId: string,
    public readonly amount: number,
    public readonly currency: string,
  ) {}
}

export class QuoteCreatedEvent {
  constructor(
    public readonly quoteId: string,
    public readonly merchantId: string,
    public readonly customerId: string,
    public readonly customerPhone?: string,
    public readonly customerEmail?: string,
  ) {}
}

export class QuoteSentEvent {
  constructor(
    public readonly quoteId: string,
    public readonly merchantId: string,
    public readonly customerId: string,
    public readonly customerPhone?: string,
    public readonly customerEmail?: string,
  ) {}
}
