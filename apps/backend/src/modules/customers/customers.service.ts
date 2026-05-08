import { Injectable, NotFoundException, ConflictException } from '@nestjs/common';
import { CustomerDocument } from './schemas/customer.schema';
import { CreateCustomerDto } from './dto/create-customer.dto';
import { UpdateCustomerDto } from './dto/update-customer.dto';
import { CustomerRepository } from './repositories/customer.repository';

@Injectable()
export class CustomersService {
  constructor(private readonly customerRepository: CustomerRepository) {}

  async create(merchantId: string, dto: CreateCustomerDto): Promise<CustomerDocument> {
    if (dto.phone) {
      const existing = await this.customerRepository.findOne({
        merchantId,
        phone: dto.phone,
        deletedAt: null,
      });
      if (existing) throw new ConflictException('Customer with this phone already exists');
    }

    return this.customerRepository.create({ ...dto, merchantId });
  }

  async findAll(
    merchantId: string,
    page = 1,
    limit = 20,
  ): Promise<{ data: CustomerDocument[]; total: number }> {
    return this.customerRepository.findAll({ merchantId, deletedAt: null }, page, limit, {
      createdAt: -1,
    });
  }

  async findById(merchantId: string, id: string): Promise<CustomerDocument> {
    const customer = await this.customerRepository.findById(id);
    if (!customer) throw new NotFoundException('Customer not found');
    return customer;
  }

  async update(merchantId: string, id: string, dto: UpdateCustomerDto): Promise<CustomerDocument> {
    const customer = await this.customerRepository.update(id, dto);
    if (!customer) throw new NotFoundException('Customer not found');
    return customer;
  }

  async softDelete(merchantId: string, id: string): Promise<void> {
    const deleted = await this.customerRepository.softDelete(id);
    if (!deleted) throw new NotFoundException('Customer not found');
  }

  async search(merchantId: string, query: string): Promise<CustomerDocument[]> {
    return this.customerRepository.searchByName(merchantId, query);
  }
}
