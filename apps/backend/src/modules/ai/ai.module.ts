import { Module } from '@nestjs/common';
import { AiService } from './ai.service';
import { MetricsModule } from '../metrics/metrics.module';

@Module({
  imports: [MetricsModule],
  providers: [AiService],
  exports: [AiService],
})
export class AiModule {}
