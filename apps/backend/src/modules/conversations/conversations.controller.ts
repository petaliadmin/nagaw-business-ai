import { Controller, Post, Body, Param, UseGuards, HttpCode, HttpStatus } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { ConversationsService } from './conversations.service';
import { ProcessMessageDto } from './dto/process-message.dto';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { JwtPayload } from '../auth/interfaces/jwt-payload.interface';

@ApiTags('conversations')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller({ path: 'conversations', version: '1' })
export class ConversationsController {
  constructor(private readonly conversationsService: ConversationsService) {}

  @Post('message')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Process a natural language message (FR/Wolof)' })
  processMessage(@CurrentUser() user: JwtPayload, @Body() dto: ProcessMessageDto) {
    return this.conversationsService.processMessage(
      user.merchantId,
      dto.message,
      dto.sessionId,
    );
  }

  @Post('sessions/:sessionId/confirm')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Confirm pending action in session' })
  confirm(@CurrentUser() user: JwtPayload, @Param('sessionId') sessionId: string) {
    return this.conversationsService.confirmPendingAction(user.merchantId, sessionId);
  }
}
