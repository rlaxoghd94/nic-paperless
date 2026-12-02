# nic-paperless

paperless-ngx를 Docker Compose로 운영하기 위한 구성 저장소입니다.

## 시작

1. [README.md](README.md)에서 현재 상태와 구성을 확인합니다.
2. README에 적힌 구성과 다르게 진행해야 하면 사용자에게 먼저 확인합니다.

## 데이터 보호

- 문서 원본은 되살릴 수 없습니다. `/srv/paperless/media`, `/srv/paperless/pgdata`를 지우거나 덮어쓰는 명령, `docker compose down -v`, `docker volume prune`, `docker system prune --volumes`는 사용자 승인 없이 실행하지 않습니다.
- 이미지 업그레이드·DB 이전 전에는 서버(VM) 백업이 최신인지 확인합니다. 확인할 수 없으면 사용자에게 먼저 백업을 요청합니다.
- 이미지는 `latest`가 아니라 확인한 버전 태그로 고정합니다. 버전을 올릴 때는 공식 릴리스 노트의 호환성 변경을 확인합니다.

## 비밀 자료

- 실제 `.env`, 비밀 키, DB 비밀번호, 계정 비밀번호는 서버에만 둡니다. 저장소·문서·로그에는 `****`로 마스킹한 예시만 씁니다.
- 업로드된 문서와 export 파일은 개인정보입니다. 내용을 출력하거나 외부 서비스로 보내지 않습니다.

## 검증과 보고

상태를 보고할 때 항목마다 근거를 **계획 / 사용자 보고 / 출력 확인 / 미확인** 중 하나로 붙입니다. 구성이 바뀌면 [README.md](README.md)를 함께 고칩니다.
