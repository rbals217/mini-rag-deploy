#!/bin/sh
# certbot 갱신 직전에 실행 (standalone 방식은 certbot이 80번 포트를 직접 써야 함)
# 설치: sudo cp server/letsencrypt-hooks/pre/stop-frontend.sh /etc/letsencrypt/renewal-hooks/pre/
# 주의: renew --dry-run 때도 실행되므로 테스트 중에도 몇 초간 사이트가 멈춥니다
set -e
DEPLOY_DIR=/home/ubuntu/mini-rag-deploy
touch "$DEPLOY_DIR/.deploy-paused"        # 갱신 중 자동 배포가 frontend를 다시 켜지 않게
cd "$DEPLOY_DIR" || exit 1                 # .env 의 COMPOSE_FILE 설정을 그대로 따름
docker compose stop frontend
