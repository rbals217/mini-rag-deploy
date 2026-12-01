# mini-rag-deploy

「도커로 시작하는 AWS 풀스택 배포」 실습 저장소입니다.
게시판 AI 도우미(Spring Boot + React + FastAPI RAG + MySQL)를 Docker Compose로 묶어 내 PC와 AWS EC2에 배포합니다.

```
mini-rag-deploy/
├── backend/                     Spring Boot 4 · Java 21   (원본: jks2024/mini-prj)
├── frontend/                    React 19 · CRA → Nginx    (원본: jks2024/hp-router-ex)
├── rag-ai/                      FastAPI RAG               (원본: jks2024/rag-ai-service)
├── docker-compose.yml           3·5장 — 소스에서 빌드해 실행
├── docker-compose.https.yml     6장 — 서버에서 HTTPS(443·인증서) 추가
├── docker-compose.deploy.yml    8장 — 빌드 없이 GHCR 이미지로 실행
├── .env.example                 비밀값 틀 → 복사해서 .env
├── nginx/default.conf           HTTP 설정 (/api → backend, /ws → backend)
├── server/                      서버(EC2) 전용: HTTPS 템플릿, 인증서 갱신 훅, 자동 배포 스크립트
└── .github/workflows/           8장 — 폴더별 CI/CD (backend · rag · frontend)
```

## 1. 내 PC에서 실행 (3장)

준비: Docker Desktop 실행 중 (Windows는 WSL 2 설치 후 Docker Desktop).

```bash
# Windows는 clone 전에 한 번 (리눅스 스크립트 줄바꿈 보호)
git config --global core.autocrlf input

git clone https://github.com/jks2024/mini-rag-deploy.git
cd mini-rag-deploy
cp .env.example .env            # 값 채우기 (JWT_SECRET 은 openssl rand -base64 32)
docker compose up -d --build    # 처음엔 몇 분 걸림
docker compose ps               # mysql·rag·backend (healthy), frontend Up
```

브라우저에서 `http://localhost` (WEB_PORT를 바꿨다면 `http://localhost:포트`).

- 80번 포트를 다른 프로그램이 쓰면 `.env`의 `WEB_PORT=8081`처럼 바꿉니다.
- 끄기: `docker compose down` (DB 데이터는 볼륨에 남음) / 초기화: `docker compose down -v` (데이터 삭제)

## 2. 서버(EC2)에서 실행 (5장)

```bash
cd ~
git clone https://github.com/jks2024/mini-rag-deploy.git
cd mini-rag-deploy
cp .env.example .env && chmod 600 .env    # 서버용 새 비밀값으로
docker compose up -d --build --wait
```

## 3. HTTPS (6장) · 자동 배포 (8장)

교재 6장·8장을 따라 `.env` 아래쪽 "서버에서만 추가하는 줄"을 채웁니다.

| 단계 | .env 에 추가 | 사용하는 파일 |
| --- | --- | --- |
| 6장 HTTPS | `NGINX_SITE=site.conf`, `COMPOSE_FILE=docker-compose.yml:docker-compose.https.yml` | `server/nginx/https.conf` → `nginx/site.conf`, `server/letsencrypt-hooks/` |
| 8장 자동 배포 | `COMPOSE_FILE=docker-compose.deploy.yml`, `PUBLIC_URL`, `*_IMAGE` | `docker-compose.deploy.yml`, `server/scripts/deploy.sh` |

`nginx/site.conf`, `.env`, 배포 기록 파일은 서버에서만 만들고 Git에는 올리지 않습니다(`.gitignore`).

## 주의

- `.env`는 절대 커밋하지 않습니다. 새 비밀값은 `.env.example`에 **이름만** 추가합니다.
- 이 저장소는 배포 수업용 복사본입니다. 원본 세 저장소와 자동으로 동기화되지 않습니다.
