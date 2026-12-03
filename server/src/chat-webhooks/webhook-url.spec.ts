import { BadRequestException } from '@nestjs/common';
import { parseWebhookUrl, webhookHint } from './webhook-url';

const refusal = (work: () => unknown): string => {
  try {
    work();
  } catch (error) {
    expect(error).toBeInstanceOf(BadRequestException);
    return (error as BadRequestException).message;
  }
  throw new Error('expected a refusal');
};

const slack = 'https://hooks.slack.com/services/T000/B000/abcdWXYZ';
const azure = 'https://prod-12.westeurope.logic.azure.com:443/workflows/1a2b/triggers/manual/paths/invoke?sig=s3cr';
const office = 'https://acme.webhook.office.com/webhookb2/abc@def/IncomingWebhook/123/456';

describe('parseWebhookUrl', () => {
  it('should accept the incoming webhooks of Slack and Teams', () => {
    expect(parseWebhookUrl(slack, 'slack')).toEqual({ kind: 'slack', url: slack });
    expect(parseWebhookUrl(azure, 'teams')).toEqual({ kind: 'teams', url: azure });
    expect(parseWebhookUrl(`  ${office} `, 'teams')).toEqual({ kind: 'teams', url: office });
  });

  it('should refuse anything that only looks like an allowed host', () => {
    for (const url of [
      'https://hooks.slack.com.evil.com/services/x',
      'https://evil.com/hooks.slack.com/services/x',
      'https://user@hooks.slack.com/services/x',
      'https://user:pw@hooks.slack.com/services/x',
      'http://hooks.slack.com/services/x',
      'https://hooks.slack.com:8443/services/x',
      'https://34.120.0.1/services/x',
      'https://[::1]/services/x',
      'https://webhook.office.com/x',
      'https://evil-webhook.office.com.evil.com/x',
      'https://xlogic.azure.com/x',
      'ftp://hooks.slack.com/x',
      'not a url',
      `https://hooks.slack.com/services/${'a'.repeat(2048)}`,
    ]) {
      expect(refusal(() => parseWebhookUrl(url, 'slack'))).toBe('invalid_webhook_url');
    }
  });

  it('should accept the links of the new Teams workflows on Power Platform, and only on its own domain', () => {
    const power =
      'https://default0a1b2c3d.4e.environment.api.powerplatform.com:443/powerautomate/automations/direct/workflows/9f8e/triggers/manual/paths/invoke?api-version=1&sig=s3cr';
    expect(parseWebhookUrl(power, 'teams')).toEqual({ kind: 'teams', url: power });
    for (const url of [
      'https://environment.api.powerplatform.com/x',
      'https://a.environment.api.powerplatform.com.evil.com/x',
      'https://a.environment-api.powerplatform.com/x',
      'https://a.api.powerplatform.com/x',
      'http://a.environment.api.powerplatform.com/x',
      'https://a.environment.api.powerplatform.com:8443/x',
    ]) {
      expect(refusal(() => parseWebhookUrl(url, 'teams'))).toBe('invalid_webhook_url');
    }
  });

  it('should refuse a link of one service sent as the other', () => {
    expect(refusal(() => parseWebhookUrl(slack, 'teams'))).toBe('wrong_kind');
    expect(refusal(() => parseWebhookUrl(office, 'slack'))).toBe('wrong_kind');
  });

  it('should refuse what is not text or names no service', () => {
    expect(refusal(() => parseWebhookUrl(42, 'slack'))).toBe('invalid_webhook_url');
    expect(refusal(() => parseWebhookUrl(slack, 'discord'))).toBe('wrong_kind');
  });
});

describe('webhookHint', () => {
  it('should show the host and the last four characters only', () => {
    expect(webhookHint(slack)).toBe('hooks.slack.com…/WXYZ');
    expect(webhookHint(azure)).toBe('prod-12.westeurope.logic.azure.com…/voke');
  });
});
