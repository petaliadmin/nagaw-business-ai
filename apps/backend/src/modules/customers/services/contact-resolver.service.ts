import { Injectable } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model } from 'mongoose';
import Fuse from 'fuse.js';
import { Customer, CustomerDocument } from '../schemas/customer.schema';

export interface ResolveResult {
  status: 'found_one' | 'found_many' | 'not_found';
  customer?: CustomerDocument;
  candidates?: CustomerDocument[];
}

@Injectable()
export class ContactResolverService {
  constructor(
    @InjectModel(Customer.name) private readonly customerModel: Model<CustomerDocument>,
  ) {}

  async resolve(merchantId: string, name: string, phone?: string): Promise<ResolveResult> {
    if (phone) {
      const byPhone = await this.customerModel
        .findOne({ merchantId, phone, deletedAt: null })
        .exec();
      if (byPhone) return { status: 'found_one', customer: byPhone };
    }

    const allCustomers = await this.customerModel
      .find({ merchantId, deletedAt: null })
      .lean()
      .exec();

    const fuse = new Fuse(allCustomers, {
      keys: ['name'],
      threshold: 0.4,
      includeScore: true,
    });

    const results = fuse.search(name);

    if (results.length === 0) return { status: 'not_found' };
    if (results.length === 1) {
      return {
        status: 'found_one',
        customer: results[0]!.item as unknown as CustomerDocument,
      };
    }

    const topScore = results[0]!.score ?? 1;
    const exactMatches = results.filter(
      (r) => (r.score ?? 1) <= topScore + 0.05,
    );

    if (exactMatches.length === 1) {
      return {
        status: 'found_one',
        customer: exactMatches[0]!.item as unknown as CustomerDocument,
      };
    }

    return {
      status: 'found_many',
      candidates: exactMatches.slice(0, 5).map((r) => r.item as unknown as CustomerDocument),
    };
  }
}
