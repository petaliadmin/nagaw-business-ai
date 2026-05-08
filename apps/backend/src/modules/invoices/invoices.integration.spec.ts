import { Test, TestingModule } from '@nestjs/testing';
import { MongooseModule, getModelToken } from '@nestjs/mongoose';
import { EventEmitterModule, EventEmitter2 } from '@nestjs/event-emitter';
import { MongoMemoryServer } from 'mongodb-memory-server';
import mongoose, { Model, Types } from 'mongoose';
import { Invoice, InvoiceSchema, InvoiceDocument } from './schemas/invoice.schema';
import { Customer, CustomerSchema, CustomerDocument } from '../customers/schemas/customer.schema';
import { InvoicesService } from './invoices.service';
import { InvoiceRepository } from './repositories/invoice.repository';
import { CustomersService } from '../customers/customers.service';
import { CustomerRepository } from '../customers/repositories/customer.repository';

jest.setTimeout(120_000);

// Windows startup of mongod is slow; default 10s timeout is not enough.
process.env.MONGOMS_INSTANCE_START_TIMEOUT = process.env.MONGOMS_INSTANCE_START_TIMEOUT ?? '60000';
process.env.MONGOMS_INSTANCE_KILL_TIMEOUT = process.env.MONGOMS_INSTANCE_KILL_TIMEOUT ?? '30000';

describe('InvoicesService — integration (mongodb-memory-server)', () => {
  let mongod: MongoMemoryServer;
  let moduleRef: TestingModule;
  let invoicesService: InvoicesService;
  let customersService: CustomersService;
  let customerModel: Model<CustomerDocument>;
  let invoiceModel: Model<InvoiceDocument>;
  let emitter: EventEmitter2;

  beforeAll(async () => {
    mongod = await MongoMemoryServer.create({
      instance: { storageEngine: 'wiredTiger' },
    });
    const uri = mongod.getUri();

    moduleRef = await Test.createTestingModule({
      imports: [
        MongooseModule.forRoot(uri),
        MongooseModule.forFeature([
          { name: Invoice.name, schema: InvoiceSchema },
          { name: Customer.name, schema: CustomerSchema },
        ]),
        EventEmitterModule.forRoot({ wildcard: true, delimiter: '.' }),
      ],
      providers: [InvoicesService, InvoiceRepository, CustomersService, CustomerRepository],
    }).compile();

    invoicesService = moduleRef.get(InvoicesService);
    customersService = moduleRef.get(CustomersService);
    customerModel = moduleRef.get(getModelToken(Customer.name));
    invoiceModel = moduleRef.get(getModelToken(Invoice.name));
    emitter = moduleRef.get(EventEmitter2);
  });

  afterAll(async () => {
    await moduleRef.close();
    await mongoose.disconnect();
    await mongod.stop();
  });

  afterEach(async () => {
    await invoiceModel.deleteMany({});
    await customerModel.deleteMany({});
  });

  it('persists an invoice and emits invoice.created', async () => {
    const merchantId = new Types.ObjectId().toString();
    const customer = await customersService.create(merchantId, {
      name: 'Awa Diop',
      phone: '+221770000001',
    } as any);

    const events: unknown[] = [];
    emitter.on('invoice.created', (e) => events.push(e));

    const invoice = await invoicesService.create(merchantId, {
      customerId: customer._id.toString(),
      lineItems: [{ name: 'Riz parfumé', quantity: 2, unitPrice: 5000 }],
      currency: 'XOF',
      language: 'fr',
    } as any);

    expect(invoice.total).toBe(10000);
    expect(invoice.number).toMatch(/^FAC-/);
    expect(events.length).toBe(1);

    const reloaded = await invoiceModel.findById(invoice._id).lean();
    expect(reloaded?.customerName).toBe('Awa Diop');
  });

  it('returns the same invoice for repeated idempotency keys', async () => {
    const merchantId = new Types.ObjectId().toString();
    const customer = await customersService.create(merchantId, {
      name: 'Mariama Sow',
    } as any);

    const dto = {
      customerId: customer._id.toString(),
      lineItems: [{ name: 'Service', quantity: 1, unitPrice: 25000 }],
      currency: 'XOF',
      language: 'fr',
    };

    const a = await invoicesService.create(merchantId, dto as any, 'idem-1');
    const b = await invoicesService.create(merchantId, dto as any, 'idem-1');

    expect(a._id.toString()).toBe(b._id.toString());
    const count = await invoiceModel.countDocuments({});
    expect(count).toBe(1);
  });

  it('marks invoice as paid and emits invoice.paid', async () => {
    const merchantId = new Types.ObjectId().toString();
    const customer = await customersService.create(merchantId, {
      name: 'Cheikh',
    } as any);

    const invoice = await invoicesService.create(merchantId, {
      customerId: customer._id.toString(),
      lineItems: [{ name: 'X', quantity: 1, unitPrice: 1000 }],
      currency: 'XOF',
      language: 'fr',
    } as any);

    const events: unknown[] = [];
    emitter.on('invoice.paid', (e) => events.push(e));

    const paid = await invoicesService.markAsPaid(merchantId, invoice._id.toString());
    expect(paid.status).toBe('paid');
    expect(events.length).toBe(1);
  });
});
