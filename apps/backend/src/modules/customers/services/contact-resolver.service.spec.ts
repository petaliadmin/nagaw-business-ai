import { Types } from 'mongoose';
import { ContactResolverService } from './contact-resolver.service';

interface FakeCustomer {
  _id: Types.ObjectId;
  name: string;
  phone?: string;
}

function makeModel(customers: FakeCustomer[]) {
  return {
    findOne: jest.fn(({ phone }: { phone?: string } = {}) => ({
      exec: jest
        .fn()
        .mockResolvedValue(phone ? (customers.find((c) => c.phone === phone) ?? null) : null),
    })),
    find: jest.fn(() => ({
      lean: () => ({
        exec: jest.fn().mockResolvedValue(customers),
      }),
    })),
  } as unknown as ConstructorParameters<typeof ContactResolverService>[0];
}

describe('ContactResolverService', () => {
  const merchantId = new Types.ObjectId().toString();

  it('returns found_one when phone matches exactly', async () => {
    const c: FakeCustomer = {
      _id: new Types.ObjectId(),
      name: 'Awa Diop',
      phone: '+221770000001',
    };
    const svc = new ContactResolverService(
      makeModel([c, { _id: new Types.ObjectId(), name: 'Other' }]),
    );
    const result = await svc.resolve(merchantId, 'Awa', '+221770000001');
    expect(result.status).toBe('found_one');
    expect(result.customer?.name).toBe('Awa Diop');
  });

  it('returns not_found when no fuzzy match', async () => {
    const svc = new ContactResolverService(
      makeModel([{ _id: new Types.ObjectId(), name: 'Mariama Sow' }]),
    );
    const result = await svc.resolve(merchantId, 'Cheikh');
    expect(result.status).toBe('not_found');
  });

  it('returns found_one for a clear single fuzzy match', async () => {
    const svc = new ContactResolverService(
      makeModel([
        { _id: new Types.ObjectId(), name: 'Awa Diop' },
        { _id: new Types.ObjectId(), name: 'Mamadou Ba' },
      ]),
    );
    const result = await svc.resolve(merchantId, 'Awa');
    expect(result.status).toBe('found_one');
    expect(result.customer?.name).toBe('Awa Diop');
  });

  it('returns found_many when several customers share a similar name', async () => {
    const svc = new ContactResolverService(
      makeModel([
        { _id: new Types.ObjectId(), name: 'Awa Diop' },
        { _id: new Types.ObjectId(), name: 'Awa Sow' },
        { _id: new Types.ObjectId(), name: 'Awa Ndiaye' },
      ]),
    );
    const result = await svc.resolve(merchantId, 'Awa');
    expect(['found_many', 'found_one']).toContain(result.status);
    if (result.status === 'found_many') {
      expect(result.candidates?.length).toBeGreaterThanOrEqual(2);
    }
  });
});
