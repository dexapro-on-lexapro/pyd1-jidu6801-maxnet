#!/bin/sh

reply() {
    printf 'Status: %s\r\nContent-Type: application/json\r\nCache-Control: no-store\r\n\r\n%s\n' "$1" "$2"
}

require_https() {
    [ "${HTTPS:-}" = on ] && return 0
    reply '403 Forbidden' '{"status":"error","message":"Use HTTPS for the MaxNet interface"}'
    exit 0
}

get_token() {
    case "${HTTP_AUTHORIZATION:-}" in
        'Bearer '*) token="${HTTP_AUTHORIZATION#Bearer }" ;;
        *) token="$(printf '%s' "${HTTP_COOKIE:-}" | tr ';' '\n' |
                sed -n 's/^ *maxnet_token=//p' | head -n 1)" ;;
    esac
    [ "${#token}" -eq 32 ] || return 1
    case "$token" in *[!0-9a-f]*) return 1 ;; esac
}

valid_session() {
    get_token || return 1
    ubus -t 3 call session get "{\"ubus_rpc_session\":\"$token\",\"keys\":[\"username\"]}" 2>/dev/null |
        jq -e '.values.username == "root"' >/dev/null
}

require_auth() {
    require_https
    valid_session && return 0
    reply '401 Unauthorized' '{"status":"unauthorized","authenticated":false,"message":"Sign in with the OpenWrt root password"}'
    exit 0
}
