import { Global, Module } from '@nestjs/common';
import { ConfirmationTokenService } from './confirmation-token.service';

@Global()
@Module({
  providers: [ConfirmationTokenService],
  exports: [ConfirmationTokenService],
})
export class CommonModule {}
