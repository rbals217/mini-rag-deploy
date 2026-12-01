#!/bin/sh
# (운영 확장 — webroot 방식 전용) 새 인증서를 받았을 때만 실행, 서비스 중지 없이 반영
# 설치: sudo cp server/letsencrypt-hooks/deploy/reload-nginx.sh /etc/letsencrypt/renewal-hooks/deploy/
# standalone(기본) 방식과 함께 쓰지 마세요: 그때는 pre/post 훅을 지우고 이 훅만 둡니다
DEPLOY_DIR=/home/ubuntu/mini-rag-deploy
cd "$DEPLOY_DIR" || exit 1
docker compose exec -T frontend nginx -s reload
