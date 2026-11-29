import { RateLimit } from '../common/rate-limit';
import { Body, Controller, Headers, NotFoundException, Post, UnauthorizedException } from '@nestjs/common';
import { IssuedTokens } from '../auth/session.service';
import { Public } from '../common/public.decorator';
import { TelegramVerifier } from '../telegram/telegram-verifier';
import { MemberView, MembersService } from './members.service';

@Controller('auth')
export class TelegramAuthController {
  constructor(
    private readonly members: MembersService,
    private readonly telegram: TelegramVerifier,
  ) {}

  /** Mini App sign-in: a Telegram user already bound in the group of [token] gets their session without a PIN. */
  @Public()
  @Post('telegram')
  @RateLimit('join')
  async login(
    @Body() body: { token?: string; initData?: unknown },
    @Headers('user-agent') userAgent = '',
  ): Promise<IssuedTokens & { member: MemberView }> {
    if (!this.telegram.enabled) {
      throw new NotFoundException();
    }
    const user = this.telegram.verify(body?.initData);
    if (!user) {
      throw new UnauthorizedException();
    }
    return this.members.loginWithTelegram(body?.token ?? '', user.id, userAgent);
  }
}
