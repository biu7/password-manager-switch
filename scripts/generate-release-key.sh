#!/usr/bin/env bash
set -euo pipefail
umask 077

# 私钥和密码只保存在本地 .signing/（不入库）与 GitHub Secret；仓库只保留公开证书指纹。
keystore=.signing/release.p12
password_file=.signing/release-password
if [[ -e "$keystore" || -e "$password_file" ]]; then
  echo '发布证书或密码已存在，拒绝覆盖。' >&2
  exit 1
fi

mkdir -p signing .signing
chmod 700 .signing
od -An -N48 -tx1 /dev/urandom | tr -d ' \n' > "$password_file"

keytool -genkeypair \
  -J-Dkeystore.pkcs12.keyProtectionAlgorithm=PBEWithHmacSHA256AndAES_256 \
  -J-Dkeystore.pkcs12.certProtectionAlgorithm=PBEWithHmacSHA256AndAES_256 \
  -J-Dkeystore.pkcs12.keyPbeIterationCount=600000 \
  -J-Dkeystore.pkcs12.certPbeIterationCount=600000 \
  -J-Dkeystore.pkcs12.macIterationCount=600000 \
  -storetype PKCS12 -keystore "$keystore" \
  -storepass:file "$password_file" -keypass:file "$password_file" \
  -alias release -keyalg RSA -keysize 4096 -sigalg SHA256withRSA \
  -validity 10000 -dname 'CN=Password Manager Switch'

keytool -exportcert -keystore "$keystore" \
  -storepass:file "$password_file" -alias release \
  | shasum -a 256 | awk '{print $1}' > signing/certificate-sha256.txt
chmod 644 signing/certificate-sha256.txt
echo '已生成 .signing/release.p12 与 .signing/release-password（均不入库），请离线备份两者；'
echo '已更新公开指纹 signing/certificate-sha256.txt，请提交该文件。'
