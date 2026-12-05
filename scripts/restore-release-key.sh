#!/usr/bin/env bash
set -euo pipefail
umask 077

# CI 专用：从 ANDROID_KEYSTORE_BASE64 Secret 还原发布私钥，不覆盖已有文件。
: "${ANDROID_KEYSTORE_BASE64:?请配置 ANDROID_KEYSTORE_BASE64}"
keystore=.signing/release.p12
if [[ -e "$keystore" ]]; then
  echo "$keystore 已存在，拒绝覆盖。" >&2
  exit 1
fi

mkdir -p .signing
chmod 700 .signing
# 先写临时文件，解码失败时不留下残缺的证书。
partial="$(mktemp .signing/release.p12.XXXXXX)"
trap 'rm -f "$partial"' EXIT
printf '%s' "$ANDROID_KEYSTORE_BASE64" | base64 -d > "$partial"
if [[ ! -s "$partial" ]]; then
  echo 'ANDROID_KEYSTORE_BASE64 解码结果为空。' >&2
  exit 1
fi
mv "$partial" "$keystore"
