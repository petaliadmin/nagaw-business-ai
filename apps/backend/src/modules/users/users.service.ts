import {
  Injectable,
  NotFoundException,
  Logger,
  OnApplicationBootstrap,
  OnModuleDestroy,
} from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model } from 'mongoose';
import { User, UserDocument } from './schemas/user.schema';
import { UpdateUserDto } from './dto/update-user.dto';

const PURGE_GRACE_DAYS = 30;
const PURGE_SCAN_INTERVAL_MS = 24 * 60 * 60 * 1000; // 24h

@Injectable()
export class UsersService implements OnApplicationBootstrap, OnModuleDestroy {
  private readonly logger = new Logger(UsersService.name);
  private purgeTimer?: NodeJS.Timeout;

  constructor(@InjectModel(User.name) private readonly userModel: Model<UserDocument>) {}

  onApplicationBootstrap(): void {
    if (process.env['NODE_ENV'] === 'test') return;
    this.purgeTimer = setInterval(() => {
      this.purgeSoftDeleted().catch((err: unknown) => {
        this.logger.error(`User purge failed: ${(err as Error).message}`);
      });
    }, PURGE_SCAN_INTERVAL_MS);
    if (this.purgeTimer.unref) this.purgeTimer.unref();
  }

  onModuleDestroy(): void {
    if (this.purgeTimer) clearInterval(this.purgeTimer);
  }

  async findById(id: string): Promise<UserDocument | null> {
    return this.userModel.findOne({ _id: id, deletedAt: null }).exec();
  }

  async findByPhone(phone: string): Promise<UserDocument | null> {
    return this.userModel.findOne({ phone, deletedAt: null }).exec();
  }

  async createFromPhone(phone: string): Promise<UserDocument> {
    const user = new this.userModel({ phone, isVerified: true });
    return user.save();
  }

  async update(id: string, dto: UpdateUserDto): Promise<UserDocument> {
    const user = await this.userModel
      .findOneAndUpdate({ _id: id, deletedAt: null }, { $set: dto }, { new: true })
      .exec();
    if (!user) throw new NotFoundException('User not found');
    return user;
  }

  async softDelete(id: string): Promise<void> {
    await this.userModel
      .findOneAndUpdate({ _id: id }, { $set: { deletedAt: new Date(), isActive: false } })
      .exec();
  }

  async purgeSoftDeleted(now: Date = new Date()): Promise<number> {
    const cutoff = new Date(now.getTime() - PURGE_GRACE_DAYS * 24 * 60 * 60 * 1000);
    const res = await this.userModel.deleteMany({ deletedAt: { $ne: null, $lte: cutoff } }).exec();
    if (res.deletedCount && res.deletedCount > 0) {
      this.logger.log(
        `Purged ${res.deletedCount} user(s) soft-deleted before ${cutoff.toISOString()}`,
      );
    }
    return res.deletedCount ?? 0;
  }
}
