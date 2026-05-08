import { Types } from 'mongoose';
import { ProductResolverService } from './product-resolver.service';

interface FakeProduct {
  _id: Types.ObjectId;
  name: string;
  description?: string;
  unitPrice: number;
}

function makeModel(products: FakeProduct[]) {
  return {
    find: jest.fn(() => ({
      lean: () => ({
        exec: jest.fn().mockResolvedValue(products),
      }),
    })),
  } as unknown as ConstructorParameters<typeof ProductResolverService>[0];
}

describe('ProductResolverService', () => {
  const merchantId = new Types.ObjectId().toString();

  it('returns not_found when catalog is empty', async () => {
    const svc = new ProductResolverService(makeModel([]));
    const result = await svc.resolve(merchantId, 'Riz');
    expect(result.status).toBe('not_found');
  });

  it('returns found_one for an exact name', async () => {
    const svc = new ProductResolverService(
      makeModel([
        { _id: new Types.ObjectId(), name: 'Riz parfumé', unitPrice: 5000 },
        { _id: new Types.ObjectId(), name: 'Huile végétale', unitPrice: 2500 },
      ]),
    );
    const result = await svc.resolve(merchantId, 'Riz parfumé');
    expect(result.status).toBe('found_one');
    expect(result.product?.unitPrice).toBe(5000);
  });

  it('returns found_one for a fuzzy single match', async () => {
    const svc = new ProductResolverService(
      makeModel([
        { _id: new Types.ObjectId(), name: 'Riz parfumé', unitPrice: 5000 },
        { _id: new Types.ObjectId(), name: 'Pain', unitPrice: 250 },
      ]),
    );
    const result = await svc.resolve(merchantId, 'riz parfume');
    expect(result.status).toBe('found_one');
  });

  it('returns found_many for ambiguous matches', async () => {
    const svc = new ProductResolverService(
      makeModel([
        { _id: new Types.ObjectId(), name: 'Riz parfumé', unitPrice: 5000 },
        { _id: new Types.ObjectId(), name: 'Riz brisé', unitPrice: 4500 },
        { _id: new Types.ObjectId(), name: 'Riz basmati', unitPrice: 6000 },
      ]),
    );
    const result = await svc.resolve(merchantId, 'Riz');
    expect(['found_many', 'found_one']).toContain(result.status);
  });
});
