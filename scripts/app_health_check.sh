#!/usr/bin/env bash
# Application Health Checker: reports UP or DOWN based on the HTTP status code.
# Usage: ./app_health_check.sh <url> [timeout_seconds]

URL=${1:-http://localhost:4499}
TIMEOUT=${2:-5}

code=$(curl -s -o /dev/null -m "$TIMEOUT" -w '%{http_code}' "$URL")

if [[ "$code" =~ ^(2|3)[0-9][0-9]$ ]]; then
  echo "$(date '+%F %T') UP   $URL (HTTP $code)"
  exit 0
else
  echo "$(date '+%F %T') DOWN $URL (HTTP ${code:-none})"
  exit 1
fi
