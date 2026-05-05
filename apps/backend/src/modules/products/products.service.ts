import { Injectable, NotFoundException, ConflictException } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model } from 'mongoose';
import { Product, ProductDocument } from './schemas/product.schema';
import { CreateProductDto } from './dto/create-product.dto';
import { UpdateProductDto } from './dto/update-product.dto';

@Injectable()
export class ProductsService {
  constructor(
    @InjectModel(Product.name) private readonly productModel: Model<ProductDocument>,
  ) {}

  async create(merchantId: string, dto: CreateProductDto): Promise<ProductDocument> {
    const existing = await this.productModel
      .findOne({ merchantId, name: dto.name, deletedAt: null })
      .exec();
    if (existing) throw new ConflictException('Product with this name already exists');

    const product = new this.productModel({ ...dto, merchantId });
    return product.save();
  }

  async findAll(
    merchantId: string,
    page = 1,
    limit = 20,
  ): Promise<{ data: ProductDocument[]; total: number }> {
    const skip = (page - 1) * limit;
    const [data, total] = await Promise.all([
      this.productModel
        .find({ merchantId, deletedAt: null })
        .sort({ name: 1 })
        .skip(skip)
        .limit(limit)
        .exec(),
      this.productModel.countDocuments({ merchantId, deletedAt: null }),
    ]);
    return { data, total };
  }

  async findById(merchantId: string, id: string): Promise<ProductDocument> {
    const product = await this.productModel
      .findOne({ _id: id, merchantId, deletedAt: null })
      .exec();
    if (!product) throw new NotFoundException('Product not found');
    return product;
  }

  async update(merchantId: string, id: string, dto: UpdateProductDto): Promise<ProductDocument> {
    const product = await this.productModel
      .findOneAndUpdate(
        { _id: id, merchantId, deletedAt: null },
        { $set: dto },
        { new: true },
      )
      .exec();
    if (!product) throw new NotFoundException('Product not found');
    return product;
  }

  async softDelete(merchantId: string, id: string): Promise<void> {
    const result = await this.productModel
      .findOneAndUpdate(
        { _id: id, merchantId, deletedAt: null },
        { $set: { deletedAt: new Date() } },
      )
      .exec();
    if (!result) throw new NotFoundException('Product not found');
  }
}
