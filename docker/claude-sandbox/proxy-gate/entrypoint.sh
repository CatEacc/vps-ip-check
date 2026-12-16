#!/bin/sh
set -eu

PROXY_HOST="${PROXY_HOST:-host.docker.internal}"
PROXY_PORT="${PROXY_PORT:-10808}"

# Resolve host gateway IP for strict Kill Switch whitelist
PROXY_IP="$(getent ahostsv4 "$PROXY_HOST" | awk 'NR==1{print $1}')"
if [ -z "$PROXY_IP" ]; then
    PROXY_IP="$(ip route | awk '/default/ {print $3; exit}')"
fi

echo "[proxy-gate] Target proxy: ${PROXY_HOST} (${PROXY_IP}) : ${PROXY_PORT}"
echo "[proxy-gate] Applying strict iptables Kill Switch (zero direct egress)..."

# Flush and lock down OUTPUT: allow ONLY loopback, established local UI traffic, and host proxy port
iptables -F OUTPUT
iptables -P OUTPUT DROP
iptables -A OUTPUT -o lo -j ACCEPT
iptables -A OUTPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
iptables -A OUTPUT -d "$PROXY_IP" -p tcp --dport "$PROXY_PORT" -j ACCEPT
iptables -A OUTPUT -d "$PROXY_IP" -p udp --dport "$PROXY_PORT" -j ACCEPT

echo "[proxy-gate] Kill Switch ACTIVE. All direct internet & DNS egress is permanently BLOCKED."
echo "[proxy-gate] Forwarding 127.0.0.1:10809 -> ${PROXY_IP}:${PROXY_PORT}..."

exec socat TCP-LISTEN:10809,bind=127.0.0.1,reuseaddr,fork TCP:"${PROXY_IP}:${PROXY_PORT}"
