#!/usr/bin/env bash
set -euo pipefail

valid_ipv4() {
  local address="$1" octet
  local -a octets
  IFS=. read -r -a octets <<< "$address"
  [[ "${#octets[@]}" -eq 4 ]] || return 1
  for octet in "${octets[@]}"; do
    [[ "$octet" =~ ^[0-9]{1,3}$ ]] && (( 10#$octet <= 255 )) || return 1
  done
}

valid_ipv6() {
  local address="$1" left right part count=0 compressed=false
  local -a parts
  if [[ "$address" == *::* ]]; then
    compressed=true
    left="${address%%::*}"
    right="${address#*::}"
    [[ "$right" != *::* ]] || return 1
    address="${left}${left:+:}${right}"
  fi
  [[ "$address" != :* && "$address" != *: ]] || return 1
  IFS=: read -r -a parts <<< "$address"
  for part in "${parts[@]}"; do
    [[ "$part" =~ ^[0-9a-f]{1,4}$ ]] || return 1
    (( count += 1 ))
  done
  if [[ "$compressed" == true ]]; then
    (( count < 8 ))
  else
    (( count == 8 ))
  fi
}

url="${SERVER_URL:?SERVER_URL must be a non-empty HTTP(S) URL or hostname}"
protocol=""
case "$url" in
  http://*) protocol="http"; url="${url#http://}" ;;
  https://*) protocol="https"; url="${url#https://}" ;;
  *://*) echo "Unsupported URL protocol; expected http or https." >&2; exit 1 ;;
esac

authority="${url%%[/?#]*}"
authority="${authority##*@}"
port=""
if [[ "$authority" == \[* ]]; then
  if [[ ! "$authority" =~ ^\[([0-9a-fA-F:.]+)\](:([0-9]+))?$ ]]; then
    echo "Invalid IPv6 URL authority." >&2
    exit 1
  fi
  domain="${BASH_REMATCH[1],,}"
  port="${BASH_REMATCH[3]}"
  if ! valid_ipv6 "$domain"; then
    echo "Invalid IPv6 address." >&2
    exit 1
  fi
  is_ip=true
else
  if [[ ! "$authority" =~ ^([a-zA-Z0-9.-]+)(:([0-9]+))?$ ]]; then
    echo "Invalid URL hostname or port." >&2
    exit 1
  fi
  domain="${BASH_REMATCH[1],,}"
  port="${BASH_REMATCH[3]}"
  domain="${domain%.}"
  if [[ ! "$domain" =~ ^[a-z0-9]+([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]+([a-z0-9-]*[a-z0-9])?)*$ ]]; then
    echo "Invalid URL hostname." >&2
    exit 1
  fi
  is_ip=false
  if [[ "$domain" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    if ! valid_ipv4 "$domain"; then
      echo "Invalid IPv4 address." >&2
      exit 1
    fi
    is_ip=true
  fi
fi

if [[ -n "$port" ]] && { (( ${#port} > 5 )) || (( 10#$port > 65535 )); }; then
  echo "Invalid URL port." >&2
  exit 1
fi

root_domain="$domain"
subdomain=""
if [[ "$is_ip" == false && "$domain" == *.* ]]; then
  last_label="${domain##*.}"
  remainder="${domain%.*}"
  root_domain="${remainder##*.}.$last_label"
  if [[ "$domain" != "$root_domain" ]]; then
    subdomain="${domain%."$root_domain"}"
  fi
fi

{
  printf 'protocol=%s\n' "$protocol"
  printf 'domain=%s\n' "$domain"
  printf 'root_domain=%s\n' "$root_domain"
  printf 'subdomain=%s\n' "$subdomain"
  printf 'port=%s\n' "$port"
} >> "$GITHUB_OUTPUT"
