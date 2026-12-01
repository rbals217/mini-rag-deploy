#!/bin/sh
# certbot 갱신 직후에 실행 (성공·실패와 관계없이 항상)
# 설치: sudo cp server/letsencrypt-hooks/post/start-frontend.sh /etc/letsencrypt/renewal-hooks/post/
DEPLOY_DIR=/home/ubuntu/mini-rag-deploy
cd "$DEPLOY_DIR" || exit 1
docker compose start frontend
rm -f "$DEPLOY_DIR/.deploy-paused"
