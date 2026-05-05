import { Injectable } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model } from 'mongoose';
import Fuse from 'fuse.js';
import { Product, ProductDocument } from '../schemas/product.schema';

export interface ProductResolveResult {
  status: 'found_one' | 'found_many' | 'not_found';
  product?: ProductDocument;
  candidates?: ProductDocument[];
}

@Injectable()
export class ProductResolverService {
  constructor(
    @InjectModel(Product.name) private readonly productModel: Model<ProductDocument>,
  ) {}

  async resolve(merchantId: string, name: string): Promise<ProductResolveResult> {
    const allProducts = await this.productModel
      .find({ merchantId, deletedAt: null, isActive: true })
      .lean()
      .exec();

    const fuse = new Fuse(allProducts, {
      keys: ['name', 'description'],
      threshold: 0.4,
      includeScore: true,
    });

    const results = fuse.search(name);

    if (results.length === 0) return { status: 'not_found' };
    if (results.length === 1) {
      return { status: 'found_one', product: results[0]!.item as unknown as ProductDocument };
    }

    const topScore = results[0]!.score ?? 1;
    const topMatches = results.filter((r) => (r.score ?? 1) <= topScore + 0.05);

    if (topMatches.length === 1) {
      return { status: 'found_one', product: topMatches[0]!.item as unknown as ProductDocument };
    }

    return {
      status: 'found_many',
      candidates: topMatches.slice(0, 5).map((r) => r.item as unknown as ProductDocument),
    };
  }
}
