import { Injectable } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model } from 'mongoose';
import { BaseRepository } from '../../common/repositories/base.repository';
import { Customer, CustomerDocument } from '../schemas/customer.schema';

@Injectable()
export class CustomerRepository extends BaseRepository<CustomerDocument> {
  constructor(@InjectModel(Customer.name) private readonly customerModel: Model<CustomerDocument>) {
    super(customerModel);
  }

  async searchByName(merchantId: string, query: string): Promise<CustomerDocument[]> {
    if (!query || query.trim().length === 0) return [];
    const regex = new RegExp(query.trim().replace(/[.*+?^${}()|[\]\\]/g, '\\$&'), 'i');
    return this.customerModel
      .find({
        merchantId,
        deletedAt: null,
        $or: [{ name: regex }, { phone: regex }, { email: regex }],
      })
      .sort({ name: 1 })
      .limit(20)
      .exec();
  }
}
