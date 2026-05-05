import { Injectable, NotFoundException, ConflictException } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model } from 'mongoose';
import { Customer, CustomerDocument } from './schemas/customer.schema';
import { CreateCustomerDto } from './dto/create-customer.dto';
import { UpdateCustomerDto } from './dto/update-customer.dto';

@Injectable()
export class CustomersService {
  constructor(
    @InjectModel(Customer.name) private readonly customerModel: Model<CustomerDocument>,
  ) {}

  async create(merchantId: string, dto: CreateCustomerDto): Promise<CustomerDocument> {
    if (dto.phone) {
      const existing = await this.customerModel
        .findOne({ merchantId, phone: dto.phone, deletedAt: null })
        .exec();
      if (existing) throw new ConflictException('Customer with this phone already exists');
    }

    const customer = new this.customerModel({ ...dto, merchantId });
    return customer.save();
  }

  async findAll(
    merchantId: string,
    page = 1,
    limit = 20,
  ): Promise<{ data: CustomerDocument[]; total: number }> {
    const skip = (page - 1) * limit;
    const [data, total] = await Promise.all([
      this.customerModel
        .find({ merchantId, deletedAt: null })
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .exec(),
      this.customerModel.countDocuments({ merchantId, deletedAt: null }),
    ]);
    return { data, total };
  }

  async findById(merchantId: string, id: string): Promise<CustomerDocument> {
    const customer = await this.customerModel
      .findOne({ _id: id, merchantId, deletedAt: null })
      .exec();
    if (!customer) throw new NotFoundException('Customer not found');
    return customer;
  }

  async update(merchantId: string, id: string, dto: UpdateCustomerDto): Promise<CustomerDocument> {
    const customer = await this.customerModel
      .findOneAndUpdate(
        { _id: id, merchantId, deletedAt: null },
        { $set: dto },
        { new: true },
      )
      .exec();
    if (!customer) throw new NotFoundException('Customer not found');
    return customer;
  }

  async softDelete(merchantId: string, id: string): Promise<void> {
    const result = await this.customerModel
      .findOneAndUpdate(
        { _id: id, merchantId, deletedAt: null },
        { $set: { deletedAt: new Date() } },
      )
      .exec();
    if (!result) throw new NotFoundException('Customer not found');
  }

  async search(merchantId: string, query: string): Promise<CustomerDocument[]> {
    return this.customerModel
      .find({
        merchantId,
        deletedAt: null,
        $text: { $search: query },
      })
      .limit(10)
      .exec();
  }
}
