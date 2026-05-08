import { Injectable, NotFoundException, ConflictException } from '@nestjs/common';
import { ProductDocument } from './schemas/product.schema';
import { CreateProductDto } from './dto/create-product.dto';
import { UpdateProductDto } from './dto/update-product.dto';
import { ProductRepository } from './repositories/product.repository';

@Injectable()
export class ProductsService {
  constructor(private readonly productRepository: ProductRepository) {}

  async create(merchantId: string, dto: CreateProductDto): Promise<ProductDocument> {
    const existing = await this.productRepository.findOne({
      merchantId,
      name: dto.name,
      deletedAt: null,
    });
    if (existing) throw new ConflictException('Product with this name already exists');

    return this.productRepository.create({ ...dto, merchantId });
  }

  async findAll(
    merchantId: string,
    page = 1,
    limit = 20,
  ): Promise<{ data: ProductDocument[]; total: number }> {
    return this.productRepository.findAll({ merchantId, deletedAt: null }, page, limit, {
      name: 1,
    });
  }

  async findById(merchantId: string, id: string): Promise<ProductDocument> {
    const product = await this.productRepository.findOne({ _id: id, merchantId, deletedAt: null });
    if (!product) throw new NotFoundException('Product not found');
    return product;
  }

  async update(merchantId: string, id: string, dto: UpdateProductDto): Promise<ProductDocument> {
    const product = await this.productRepository.update(id, dto);
    if (!product) throw new NotFoundException('Product not found');
    return product;
  }

  async softDelete(merchantId: string, id: string): Promise<void> {
    const deleted = await this.productRepository.softDelete(id);
    if (!deleted) throw new NotFoundException('Product not found');
  }
}
