import { Controller, Get, Post, Query, Body, Logger } from '@nestjs/common';
import { ApiTags, ApiOperation } from '@nestjs/swagger';
import { WhatsAppService } from './whatsapp.service';
import { ConversationsService } from '../conversations/conversations.service';
import { UsersService } from '../users/users.service';

interface WhatsAppWebhookBody {
  object?: string;
  entry?: Array<{
    id?: string;
    changes?: Array<{
      value?: {
        messaging_product?: string;
        metadata?: {
          display_phone_number?: string;
          phone_number_id?: string;
        };
        messages?: Array<{
          from: string;
          type: string;
          text?: { body: string };
        }>;
      };
    }>;
  }>;
}

@ApiTags('whatsapp')
@Controller({ path: 'whatsapp', version: '1' })
export class WhatsAppController {
  private readonly logger = new Logger(WhatsAppController.name);

  constructor(
    private readonly whatsappService: WhatsAppService,
    private readonly conversationsService: ConversationsService,
    private readonly usersService: UsersService,
  ) {}

  @Get('webhook')
  @ApiOperation({ summary: 'Verify WhatsApp webhook' })
  verifyWebhook(
    @Query('hub.mode') mode: string,
    @Query('hub.verify_token') token: string,
    @Query('hub.challenge') challenge: string,
  ): string {
    return this.whatsappService.verifyWebhook(mode, token, challenge);
  }

  @Post('webhook')
  @ApiOperation({ summary: 'Receive WhatsApp webhook events' })
  async receiveWebhook(@Body() body: WhatsAppWebhookBody): Promise<{ status: string }> {
    if (body.object === 'whatsapp_business_account') {
      for (const entry of body.entry ?? []) {
        for (const change of entry.changes ?? []) {
          const value = change.value;
          if (!value) continue;

          const messages = value.messages;
          if (!messages || messages.length === 0) continue;

          // Extract business phone number from metadata to identify merchant
          const businessPhoneNumber = value.metadata?.display_phone_number;
          if (!businessPhoneNumber) {
            this.logger.warn('No business phone number in webhook metadata');
            continue;
          }

          // Find merchant by phone number (normalized)
          const merchant = await this.usersService.findByPhone(businessPhoneNumber);
          if (!merchant) {
            this.logger.warn(`Merchant not found for WhatsApp number ${businessPhoneNumber}`);
            continue;
          }

          for (const message of messages) {
            if (message.type === 'text' && message.text?.body) {
              const clientPhone = message.from;
              const text = message.text.body;

              this.logger.log(
                `Received WhatsApp from ${clientPhone} to ${businessPhoneNumber}: ${text}`,
              );

              try {
                // Process message through AI conversation
                const response = await this.conversationsService.processMessage(
                  (merchant._id as { toString(): string }).toString(),
                  text,
                  // optional: use clientPhone as sessionId to maintain conversation continuity
                );

                // Send reply back to client via WhatsApp
                if (response.reply) {
                  await this.whatsappService.sendMessage(clientPhone, response.reply);
                }
              } catch (error) {
                this.logger.error(
                  `Failed to process WhatsApp message: ${(error as Error).message}`,
                );
                // Send error message to user
                await this.whatsappService.sendMessage(
                  clientPhone,
                  'Désolé, une erreur est survenue. Veuillez réessayer plus tard.',
                );
              }
            }
          }
        }
      }
    }
    return { status: 'ok' };
  }
}
