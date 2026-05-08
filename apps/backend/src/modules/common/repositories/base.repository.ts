import { Model } from 'mongoose';

export abstract class BaseRepository<T> {
  constructor(public readonly model: Model<T>) {}

  async findById(id: string): Promise<T | null> {
    return this.model.findById(id).exec();
  }

  async findOne(filter: Record<string, unknown>): Promise<T | null> {
    return this.model.findOne(filter).exec();
  }

  async findAll(
    filter: Record<string, unknown> = {},
    page = 1,
    limit = 20,
    sort = { createdAt: -1 } as Record<string, 1 | -1>,
    populate?: string,
  ): Promise<{ data: T[]; total: number }> {
    const skip = (page - 1) * limit;
    const query = this.model.find(filter).sort(sort).skip(skip).limit(limit);
    if (populate) {
      void query.populate(populate);
    }
    const [data, total] = await Promise.all([query.exec(), this.model.countDocuments(filter)]);
    return { data, total };
  }

  async create(data: Record<string, unknown> | object): Promise<T> {
    const doc = new this.model(data as Record<string, unknown>);
    return doc.save() as Promise<T>;
  }

  async update(id: string, data: Record<string, unknown> | object): Promise<T | null> {
    return this.model.findByIdAndUpdate(id, { $set: data }, { new: true }).exec();
  }

  async softDelete(id: string): Promise<boolean> {
    const result = await this.model
      .findOneAndUpdate({ _id: id, deletedAt: null }, { $set: { deletedAt: new Date() } })
      .exec();
    return !!result;
  }

  async hardDelete(id: string): Promise<boolean> {
    const result = await this.model.findByIdAndDelete(id).exec();
    return !!result;
  }
}
