import { RateLimit } from '../common/rate-limit';
import {
  Body,
  Controller,
  Get,
  Header,
  Headers,
  HttpCode,
  Logger,
  Param,
  Post,
  UnauthorizedException,
} from '@nestjs/common';
import { IssuedTokens, SessionService } from '../auth/session.service';
import { Public } from '../common/public.decorator';
import { TelegramVerifier } from '../telegram/telegram-verifier';
import { AccountGroup, InvitePreview, MemberView, MembersService } from './members.service';

@Controller('join')
export class JoinController {
  private readonly logger = new Logger(JoinController.name);

  constructor(
    private readonly members: MembersService,
    private readonly telegram: TelegramVerifier,
    private readonly sessions: SessionService,
  ) {}

  @Public()
  @Get(':token')
  // The answer differs for the owner, so no shared cache may keep it.
  @Header('Cache-Control', 'private, no-store')
  @Header('Vary', 'Authorization')
  async preview(
    @Param('token') token: string,
    @Headers('authorization') authorization?: string,
  ): Promise<InvitePreview> {
    return this.members.preview(token, await this.organizerUid(authorization));
  }

  /** The route is public; a valid organizer session only adds what that organizer may know. */
  private async organizerUid(authorization?: string): Promise<string | undefined> {
    if (!authorization?.startsWith('Bearer ')) {
      return undefined;
    }
    try {
      const { subject } = await this.sessions.verifyAccess(authorization.slice('Bearer '.length));
      return subject.kind === 'organizer' ? subject.id : undefined;
    } catch (error) {
      // A bad or expired token is the common case; anything else is worth a trace but must not break the preview.
      if (!(error instanceof UnauthorizedException)) {
        this.logger.warn(`organizer lookup for an invite preview failed: ${String(error)}`);
      }
      return undefined;
    }
  }

  @Public()
  @Post()
  @RateLimit('join')
  join(
    @Body()
    body: {
      token?: string;
      displayName?: string;
      department?: string;
      consent?: { version?: unknown };
      telegram?: { initData?: unknown };
    },
    @Headers('user-agent') userAgent = '',
  ): Promise<IssuedTokens & { member: MemberView }> {
    const telegramUserId = this.verifiedTelegramId(body?.telegram);
    return this.members.join(
      body?.token ?? '',
      body?.displayName ?? '',
      body?.department,
      userAgent,
      body?.consent?.version,
      telegramUserId,
    );
  }

  @Public()
  @Post('returning')
  @RateLimit('join')
  returning(
    @Body() body: { token?: string; displayName?: string; pin?: string; telegram?: { initData?: unknown } },
    @Headers('user-agent') userAgent = '',
  ): Promise<IssuedTokens & { member: MemberView }> {
    return this.members.returning(
      body?.token ?? '',
      body?.displayName ?? '',
      body?.pin ?? '',
      userAgent,
      this.verifiedTelegramId(body?.telegram),
    );
  }

  @Public()
  @Post('account')
  @RateLimit('join')
  account(
    @Body() body: { token?: string; idToken?: unknown },
    @Headers('user-agent') userAgent = '',
  ): Promise<IssuedTokens & { member: MemberView }> {
    return this.members.loginWithAccount(body?.token ?? '', body?.idToken, userAgent);
  }

  @Public()
  @Post('account/groups')
  @HttpCode(200)
  @RateLimit('join')
  async accountGroups(@Body() body: { idToken?: unknown }): Promise<{ groups: AccountGroup[] }> {
    return { groups: await this.members.accountGroups(body?.idToken) };
  }

  @Public()
  @Post('account/enter')
  @RateLimit('join')
  enter(
    @Body() body: { idToken?: unknown; groupId?: unknown },
    @Headers('user-agent') userAgent = '',
  ): Promise<IssuedTokens & { member: MemberView }> {
    return this.members.enterByAccount(body?.idToken, body?.groupId, userAgent);
  }

  /** Undefined when no usable Telegram data came along; stale or foreign data only skips the binding. */
  private verifiedTelegramId(telegram: { initData?: unknown } | undefined): string | undefined {
    return telegram === undefined ? undefined : this.telegram.verify(telegram?.initData)?.id;
  }
}
