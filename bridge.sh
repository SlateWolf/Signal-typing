#!/usr/bin/env bash
set -euo pipefail

: "${SIGNAL_ACCOUNT:?e164 of your Signal account, e.g. +15551230000}"
: "${SIGNAL_CONTACT:?e164 or UUID of the contact to watch}"
: "${NTFY_TOPIC:?your ntfy topic, e.g. my-secret-typing-xyz}"
NTFY_URL="${NTFY_URL:-https://ntfy.sh}"

while true; do
  signal-cli -a "$SIGNAL_ACCOUNT" receive --json -t -1 \
    | jq --unbuffered -r --arg c "$SIGNAL_CONTACT" '
        select(.envelope.typingMessage.action == "STARTED")
        | select(
            .envelope.sourceNumber == $c
            or .envelope.sourceUuid  == $c
            or .envelope.source      == $c
          )
        | .envelope.sourceName // .envelope.sourceNumber // .envelope.source
      ' \
    | while IFS= read -r name; do
        curl -fsS -H "Title: Signal typing" \
          -d "$name is typing..." \
          "$NTFY_URL/$NTFY_TOPIC" >/dev/null || true
      done
  sleep 5
done
