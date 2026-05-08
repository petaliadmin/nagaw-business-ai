import { Injectable, BadRequestException } from '@nestjs/common';
import { PaymentProvider, PaymentProviderName } from './payment-provider.interface';
import { WaveProvider } from './wave.provider';
import { OrangeMoneyProvider } from './orange-money.provider';
import { MockPaymentProvider } from './mock.provider';

@Injectable()
export class PaymentProviderRegistry {
  private readonly map: Record<PaymentProviderName, PaymentProvider>;

  constructor(wave: WaveProvider, orange: OrangeMoneyProvider, mock: MockPaymentProvider) {
    this.map = {
      wave,
      orange_money: orange,
      mock,
    };
  }

  get(name: string): PaymentProvider {
    const provider = this.map[name as PaymentProviderName];
    if (!provider) {
      throw new BadRequestException(`Unknown payment provider: ${name}`);
    }
    return provider;
  }
}
