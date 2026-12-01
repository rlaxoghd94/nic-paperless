# nic-paperless

[paperless-ngx](https://docs.paperless-ngx.com/) 문서 보관 서버의 구성 저장소입니다. Docker Compose 파일, 환경 변수 예시, 운영 스크립트를 둡니다.

> 상태: **배포 전**. 2026-12-01 로컬 Docker Desktop에서 임시 경로로 5개 서비스 기동, healthcheck, 네트워크 격리, 관리자 생성, export를 확인했습니다. Ubuntu 서버 배포, 디렉터리 권한(Linux), 한국어 OCR 품질, 복원은 미확인입니다.

## 구성

| 항목 | 값 |
| --- | --- |
| OS | Ubuntu Server 24.04 LTS |
| 자원 | vCPU 2–4, RAM 4 GB, OS 디스크 32 GB + 데이터 디스크 100 GB |
| 포트 | 컨테이너 `8000` → 호스트 `80` (`PAPERLESS_HTTP_PORT`) |
| 컨테이너 | paperless-ngx `3.5.1`, PostgreSQL `18`, Valkey `9-alpine`(Redis 호환 broker), Tika `3.3.1.0`, Gotenberg `8.38` |
| OCR | `kor+eng` |
| 문서 입수 | 웹 업로드 |

이미지 구성은 공식 템플릿 `docker/compose/docker-compose.postgres-tika.yml`(2026-12-01 main 브랜치)을 따릅니다. 공식 템플릿의 broker는 Redis 대신 Valkey입니다.

## 디렉터리

```
deploy/
├─ docker-compose.yml      # 5개 서비스, 네트워크 분리, healthcheck
├─ .env.example            # 필요한 키 전체, 값은 *** → .env로 복사해 채움 (.env는 Git 제외)
├─ paperless/
│  └─ paperless.env        # 비밀이 아닌 앱 설정 (시간대, OCR, 파일명 규칙, 작업자 수)
└─ scripts/
   ├─ lib.sh               # .env를 실행하지 않고 값만 읽는 공용 함수, 필수 키 검사
   ├─ init-dirs.sh         # .env 검사 + 데이터 디렉터리 생성·소유권·권한 (root)
   └─ export.sh            # document_exporter zip 생성, 최근 7개 보관 (cron)
```

- 설정은 두 곳에 나눕니다. 서버마다 다르거나 비밀인 값은 `deploy/.env`, 모든 서버에 같은 앱 설정은 `deploy/paperless/paperless.env`입니다.
- `.env`에는 `KEY=value` 줄만 씁니다. 스크립트는 이 파일을 셸로 실행하지 않고 값만 읽습니다.
- Gotenberg·Tika·PostgreSQL·Valkey는 별도 설정 파일이 필요 없습니다.

## 네트워크

| 네트워크 | 서비스 | 외부 접근 |
| --- | --- | --- |
| `default` | webserver | 웹 포트 공개, 인터넷 나감 가능 |
| `backend` (`internal: true`) | webserver, db, broker, tika, gotenberg | 바깥으로 나가는 경로 없음 |

- Gotenberg는 Chromium(`.eml` 변환)에 JavaScript 차단과 로컬 임시 파일만 허용 옵션을 줍니다. Office 문서를 변환하는 LibreOffice에는 그런 옵션이 없어서, 문서 안의 외부·내부 주소 요청은 `backend` 네트워크 격리로 막습니다.
- 모든 서비스에 healthcheck가 있고, webserver는 나머지 넷이 `healthy`가 된 뒤 시작합니다.

## 데이터

모든 영속 데이터는 `PAPERLESS_DATA_ROOT`(예: `/srv/paperless`) 아래 bind mount로 둡니다. 컨테이너를 지우거나 이미지를 바꿔도 남으며, **이 저장소에 넣지 않습니다**.

| 경로 | 서비스 | 내용 | 권한 |
| --- | --- | --- | --- |
| (루트) | — | — | `root:USERMAP_GID 0750` |
| `media/` | webserver | 원본·보관본 문서, 썸네일 (필수 백업) | `USERMAP 0700` |
| `export/` | webserver | `document_exporter` 결과 | `USERMAP 0700` |
| `data/` | webserver | 검색 인덱스, 분류 모델, 로그 | `USERMAP 0700` |
| `consume/` | webserver | 입수 폴더 | `USERMAP 0700` |
| `pgdata/` | db | PostgreSQL 데이터 (필수 백업) | 컨테이너가 설정 |
| `redisdata/` | broker | 작업 큐 | 컨테이너가 설정 |

문서 파일 자체는 `0644`로 저장되므로, 디렉터리 권한으로 서버의 다른 로컬 계정이 읽지 못하게 막습니다.

## 배포

서버의 `/srv/paperless/compose/`에 이 저장소를 두고 `deploy/`에서 실행합니다. 운영 사용자는 `USERMAP_UID`의 계정이며 `docker` 그룹에 속해야 합니다.

```bash
cd /srv/paperless/compose/deploy
[ -e .env ] || cp .env.example .env    # 기존 .env는 덮어쓰지 않음
chmod 600 .env                          # 값 9개를 모두 채우고 PAPERLESS_HTTP_BIND=127.0.0.1로 시작
sudo ./scripts/init-dirs.sh             # *** 이 남아 있으면 여기서 멈춤
docker compose pull
docker compose up -d
docker compose ps                       # webserver가 healthy가 될 때까지 기다림
docker compose exec webserver createsuperuser
```

관리자를 만든 뒤 `.env`의 `PAPERLESS_HTTP_BIND`를 `0.0.0.0`으로 바꾸고 `docker compose up -d`를 다시 실행합니다.

- **관리자 생성 순서:** 첫 기동 때 webserver가 DB를 초기화합니다. `docker compose run`으로 두 번째 웹 컨테이너를 띄우면 초기화가 겹쳐 `duplicate key` 오류로 실패합니다. 반드시 `healthy` 확인 후 `exec`를 씁니다.
- **첫 관리자 전에는 루프백만:** 빈 DB에서는 웹에 처음 접속한 사람이 관리자를 만들 수 있습니다. 그래서 관리자가 생길 때까지 `127.0.0.1`에만 엽니다.
- `PAPERLESS_URL`은 브라우저에 입력하는 주소와 정확히 같아야 합니다. 다르면 로그인 시 CSRF 오류가 납니다.
- 버전을 올릴 때는 먼저 `./scripts/export.sh`를 실행하고, 릴리스 노트를 확인한 뒤 `.env`의 `PAPERLESS_VERSION`을 바꿉니다.

## 한국어 OCR

`kor+eng` 언어팩은 설치되지만, 리뷰 시험에서 한·영 혼합 이미지 두 장 모두 한글이 인식되지 않았습니다. 그중 한 장은 Tesseract 페이지 분할 모드 6에서 한글이 나왔습니다. 운영 전에 실제로 쓸 문서 양식으로 업로드 → 한글 검색까지 확인하고, 필요하면 `paperless.env`의 `PAPERLESS_OCR_USER_ARGS` 주석을 풀어 비교합니다.

## 백업

1. 매일 `scripts/export.sh` → `export/paperless-export-<날짜>.zip` (`KEEP` 기본 7, 최소 1). 운영 사용자의 crontab에 등록하고 로그는 그 사용자가 쓸 수 있는 곳(예: `$HOME/paperless-export.log`)에 남깁니다. 예시는 스크립트 머리말에 있습니다.
2. 서버(VM) 단위 백업은 별도로 합니다.

복원 시험을 마치기 전에는 백업이 갖춰진 것으로 보지 않습니다.
