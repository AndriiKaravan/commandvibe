#!/usr/bin/env bash
# Points the bot's webhook at the API. Reads both secrets from Secret Manager and never prints them;
# the bot token goes to curl through stdin, not the command line.
set -euo pipefail

project=commandvibe-ks
api_url=${API_URL:-https://commandvibe-api-889388170734.europe-central2.run.app}

secret() { gcloud secrets versions access latest --secret="$1" --project="$project"; }

token=$(secret telegram-bot-token)
hook_secret=$(secret telegram-webhook-secret)

# Everything secret goes through stdin as a curl config, so neither value shows in the process list.
{
  printf 'url = "https://api.telegram.org/bot%s/setWebhook"\n' "$token"
  printf 'data-urlencode = "url=%s/telegram/webhook"\n' "$api_url"
  printf 'data-urlencode = "secret_token=%s"\n' "$hook_secret"
  printf 'data-urlencode = "allowed_updates=[\\"message\\"]"\n'
} | curl -sS --config - -o /dev/null -w 'setWebhook → HTTP %{http_code}\n'
