#!/usr/bin/env bash
# 서버 pull 방식 자동 배포 — cron이 1분마다 실행 (= 확인 주기)
# 위치: 저장소의 server/scripts/deploy.sh  → cron 에 절대 경로로 등록
#
# 하는 일
#   1. 세 저장소가 같은 서버를 쓰므로 flock 으로 한 번에 하나만 실행
#   2. 서비스별 이미지를 pull → 실행 중인 이미지와 다르면 교체 대상
#   3. up -d --wait (healthcheck 통과까지 대기) → backend가 바뀌면 Nginx 재시작
#   4. 공개 URL로 화면·API 응답 확인
#   5. 모두 통과해야 releases.log 에 "어떤 이미지(digest·커밋)가 실행 중인지" 기록
#   중간에 하나라도 실패하면 즉시 중단하고 deploy.log 에 실패를 남김 (자동 롤백은 하지 않음)

set -Eeuo pipefail

DEPLOY_DIR=/home/ubuntu/mini-rag-deploy
SERVICES=(rag backend frontend)          # 확인 순서
RELEASE_LOG="$DEPLOY_DIR/releases.log"
LOCK_FILE="$DEPLOY_DIR/.deploy.lock"
PAUSE_FILE="$DEPLOY_DIR/.deploy-paused"  # 인증서 갱신 중·수동 작업 중에는 이 파일로 일시 정지

ts() { date '+%F %T'; }
log() { echo "$(ts) $*"; }
trap 'log "배포 실패 (줄 $LINENO): $BASH_COMMAND"' ERR

# cron에서도 항상 같은 Compose 파일과 .env를 읽도록 절대 경로로 고정
dc() {
  docker compose --project-directory "$DEPLOY_DIR" \
    -f "$DEPLOY_DIR/docker-compose.deploy.yml" --env-file "$DEPLOY_DIR/.env" "$@"
}

# 1) 중복 실행 방지 — 다른 배포가 진행 중이면 이번 회차는 건너뜀
exec 9>"$LOCK_FILE"
flock -n 9 || exit 0
if [ -e "$PAUSE_FILE" ]; then exit 0; fi

PUBLIC_URL=$(grep -E '^PUBLIC_URL=' "$DEPLOY_DIR/.env" | cut -d= -f2- || true)
PUBLIC_URL=${PUBLIC_URL:-http://localhost}

image_of() {   # 서비스가 쓰도록 설정된 이미지 이름 (.env 의 *_IMAGE 반영)
  dc config --format json | python3 -c 'import json,sys; print(json.load(sys.stdin)["services"][sys.argv[1]]["image"])' "$1"
}
running_id() { # 지금 실행 중인 컨테이너의 이미지 ID (없으면 none)
  local cid; cid=$(dc ps -q "$1" 2>/dev/null || true)
  if [ -n "$cid" ]; then docker inspect -f '{{.Image}}' "$cid"; else echo none; fi
}

# 2) pull 후 바뀐 서비스 찾기 — pull 이 실패하면 set -e 로 즉시 중단
changed=()
for s in "${SERVICES[@]}"; do
  dc pull -q "$s"
  want=$(docker image inspect -f '{{.Id}}' "$(image_of "$s")")
  if [ "$(running_id "$s")" != "$want" ]; then changed+=("$s"); fi
done
if [ ${#changed[@]} -eq 0 ]; then exit 0; fi   # 바뀐 것이 없으면 조용히 종료

log "배포 시작: ${changed[*]}"

# 3) 교체 + healthcheck 통과까지 대기 (실패하면 0이 아닌 값 → 중단)
dc up -d --wait --wait-timeout 300 "${changed[@]}"

# backend가 새로 만들어졌으면 Nginx가 새 IP를 다시 찾도록 재시작
if [[ " ${changed[*]} " == *" backend "* && " ${changed[*]} " != *" frontend "* ]]; then
  dc restart frontend
  dc up -d --wait --wait-timeout 60 frontend
fi

# 4) 외부 요청 확인 — 화면, API(Nginx → Spring), RAG 경유 확인은 수업 범위 밖
curl -fsS --max-time 10 -o /dev/null "$PUBLIC_URL/"
curl -fsS --max-time 10 -o /dev/null "$PUBLIC_URL/api/auth/exists/deploy-check@example.com"

# 5) 성공 기록 — 서비스별 실행 이미지의 digest 와 커밋(revision 라벨)
for s in "${changed[@]}"; do
  ref=$(image_of "$s")
  digest=$(docker image inspect -f '{{join .RepoDigests ","}}' "$ref")
  rev=$(docker image inspect -f '{{index .Config.Labels "org.opencontainers.image.revision"}}' "$ref" 2>/dev/null || true)
  echo "$(ts) OK service=$s image=$ref digest=$digest revision=${rev:-unknown}" >> "$RELEASE_LOG"
done
log "배포 성공: ${changed[*]}"

# 이전 이미지는 서버에서 정리(디스크 보호). 되돌릴 때는 GHCR의 SHA 태그로 다시 받음 (8-8)
docker image prune -f > /dev/null
