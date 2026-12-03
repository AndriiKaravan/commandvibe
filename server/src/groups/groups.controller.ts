import { RateLimit } from '../common/rate-limit';
import { IdPipe } from '../common/id.pipe';
import { Body, Controller, Header, ForbiddenException, Get, HttpCode, Param, Patch, Post, Put } from '@nestjs/common';
import { CurrentAuth } from '../auth/current-subject.decorator';
import { VerifiedAccess } from '../auth/session.service';
import { Group, languageOf } from '../data/models';
import { announcedEraseAt } from '../retention/retention';
import { PrizesView, parsePrizes, prizesView } from './prizes';
import { CreateGroupInput, GroupSummary, GroupsService } from './groups.service';

/**
 * What clients see of a group: never the invite or big-screen hashes, and never the prizes, which
 * `/groups/:id/prizes` shows only as the organizer allows.
 */
export type GroupView = Omit<
  Group,
  | 'inviteTokenHash'
  | 'inviteEpoch'
  | 'inviteResets'
  | 'telegramChatId'
  | 'telegramLink'
  | 'retention'
  | 'chatQueue'
  | 'chatWebhook'
  | 'prizes'
  | 'screenSecretHash'
> & {
  telegramLinked: boolean;
  /** Which service the group news also goes to; the link itself stays on the server. */
  chatWebhookKind?: 'slack' | 'teams';
  /** When the finished game's data is erased; set once the first warning went out. */
  autoEraseAt?: Date;
};

export function groupView(group: Group): GroupView {
  /* eslint-disable @typescript-eslint/no-unused-vars */
  const {
    inviteTokenHash,
    inviteEpoch,
    inviteResets,
    telegramChatId,
    telegramLink,
    retention,
    chatQueue,
    chatWebhook,
    prizes,
    screenSecretHash,
    ...view
  } = group;
  /* eslint-enable @typescript-eslint/no-unused-vars */
  return {
    ...view,
    settings: { ...view.settings, language: languageOf(group) },
    telegramLinked: telegramChatId !== undefined,
    ...(chatWebhook ? { chatWebhookKind: chatWebhook.kind } : {}),
    autoEraseAt: announcedEraseAt(group),
  };
}

export function organizerUid(auth: VerifiedAccess): string {
  if (auth.subject.kind !== 'organizer') {
    throw new ForbiddenException('organizer_only');
  }
  return auth.subject.id;
}

@Controller('groups')
export class GroupsController {
  constructor(private readonly groups: GroupsService) {}

  @Post()
  @RateLimit('write')
  async create(
    @CurrentAuth() auth: VerifiedAccess,
    @Body() body: CreateGroupInput,
  ): Promise<{ group: GroupView; inviteUrl: string }> {
    const { group, inviteUrl } = await this.groups.create(organizerUid(auth), body ?? ({} as CreateGroupInput));
    return { group: groupView(group), inviteUrl };
  }

  @Get()
  async list(@CurrentAuth() auth: VerifiedAccess): Promise<{ items: GroupSummary[] }> {
    return { items: await this.groups.listOwned(organizerUid(auth)) };
  }

  @Get(':id')
  async get(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<GroupView> {
    return groupView(await this.groups.getFor(auth.subject, id));
  }

  @Patch(':id/settings')
  @HttpCode(204)
  async updateSettings(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
    @Body() body: unknown,
  ): Promise<void> {
    await this.groups.updateSettings(organizerUid(auth), id, body);
  }

  @Get(':id/invite')
  // The answer holds the live secret link.
  @Header('Cache-Control', 'private, no-store')
  async invite(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
  ): Promise<{ inviteUrl?: string; closed: boolean; resets: { at: Date; by: string }[] }> {
    return this.groups.currentInvite(organizerUid(auth), id);
  }

  @Post(':id/invite/rotate')
  @RateLimit('link')
  async rotate(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<{ inviteUrl: string }> {
    const { inviteUrl } = await this.groups.rotateInvite(organizerUid(auth), id);
    return { inviteUrl };
  }

  @Post(':id/invite/close')
  @HttpCode(204)
  async close(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<void> {
    await this.groups.closeInvite(organizerUid(auth), id);
  }

  @Get(':id/prizes')
  async prizes(@CurrentAuth() auth: VerifiedAccess, @Param('id', IdPipe) id: string): Promise<PrizesView> {
    const group = await this.groups.getFor(auth.subject, id);
    const isOwner = auth.subject.kind === 'organizer' && auth.subject.id === group.ownerUid;
    return prizesView(group, isOwner);
  }

  @Put(':id/prizes')
  async setPrizes(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
    @Body() body: Record<string, unknown>,
  ): Promise<PrizesView> {
    const group = await this.groups.owned(organizerUid(auth), id);
    const prizes = parsePrizes(body);
    await this.groups.setPrizes(group.id, prizes);
    return prizesView({ ...group, prizes }, true);
  }

  @Post(':id/personal-links')
  @RateLimit('link')
  async personalLinks(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
    @Body() body: { names?: unknown },
  ): Promise<{ items: { name: string; url: string }[] }> {
    return { items: await this.groups.createPersonalLinks(organizerUid(auth), id, body?.names) };
  }

  @Get(':id/personal-links')
  async listPersonalLinks(
    @CurrentAuth() auth: VerifiedAccess,
    @Param('id', IdPipe) id: string,
  ): Promise<{ items: { name: string; used: boolean }[] }> {
    return { items: await this.groups.listPersonalLinks(organizerUid(auth), id) };
  }
}
