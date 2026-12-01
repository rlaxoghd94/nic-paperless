# nic-paperless

[paperless-ngx](https://docs.paperless-ngx.com/) 문서 보관 서버의 구성 저장소입니다. Docker Compose 파일, 환경 변수 예시, 운영 스크립트를 둡니다.

> 상태: **계획**. 아직 compose 파일이 없습니다.

## 구성

| 항목 | 값 |
| --- | --- |
| OS | Ubuntu Server 24.04 LTS |
| 자원 | vCPU 2–4, RAM 4 GB, OS 디스크 32 GB + 데이터 디스크 100 GB |
| 포트 | 컨테이너 `8000` → 호스트 `80` |
| 컨테이너 | paperless-ngx, PostgreSQL, Redis, Tika, Gotenberg |
| OCR | `kor+eng` |
| 문서 입수 | 웹 업로드 |

## 배포 위치

- 이 저장소의 내용은 서버의 `/srv/paperless/compose/`에 배포합니다.
- 문서·DB 등 데이터는 데이터 디스크의 `/srv/paperless/{data,media,pgdata,consume,export}`에 있으며 **이 저장소에 넣지 않습니다**.
- 실제 `.env`는 서버에만 두고, 저장소에는 마스킹한 `.env.example`만 둡니다.

## 백업

1. 매일 `document_exporter` → `/srv/paperless/export/` (7개 보관)
2. 서버(VM) 단위 백업은 별도로 합니다.

복원 시험을 마치기 전에는 백업이 갖춰진 것으로 보지 않습니다.
