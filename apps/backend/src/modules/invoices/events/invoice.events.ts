export class InvoiceCreatedEvent {
  constructor(
    public readonly invoiceId: string,
    public readonly merchantId: string,
  ) {}
}

export class InvoiceSentEvent {
  constructor(
    public readonly invoiceId: string,
    public readonly merchantId: string,
    public readonly channel: string,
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
