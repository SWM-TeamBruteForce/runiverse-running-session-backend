# CLAUDE.md

Runiverse 러닝 세션 서버 — 방이 확정된 뒤의 러닝(WebSocket · 위치 · 끝내기 · 기록)을 맡는다. 매칭 · 결과 조회는 메인 서버([runiverse-backend](https://github.com/SWM-TeamBruteForce/runiverse-backend))다.

## 빌드 및 테스트

```bash
./gradlew test                                  # 전체 테스트
./gradlew test --tests '*GoldenTrackEquivalenceTest'   # 단일 클래스
./gradlew bootRun                               # 앱 실행 (포트 8090, 컨텍스트 경로 /api/v1)
```

- 로컬 실행은 `.env`에 `LOG_DIR` · `APP_TIME_ZONE` · `JWT_ACCESS_SECRET`(메인과 같은 값) · `DATABASE_URL` · `DATABASE_USERNAME` · `DATABASE_PASSWORD` · `JPA_DDL` · `SQL_INIT_MODE`(로컬은 `always`) · `REDIS_HOST` · `REDIS_PORT` · `REDIS_PASSWORD` · `S3_REGION` · `S3_USER_ASSET_BUCKET` · `S3_GPS_TRACK_BUCKET` · `KAFKA_ENV` · `KAFKA_CONSUMER_ENABLED`가 필요하다. 러닝 DB · 세션 Redis · Kafka는 메인 저장소의 `e2e_test/compose.yml`로 띄운다.
- 메인과 이어지는 E2E는 메인 저장소 `e2e_test/`에 있다 — 이 저장소의 `main` 이미지(GHCR `running-session-service:latest`)를 받아 돌린다.

## 규칙

메인 저장소의 문서를 그대로 따른다 — 베끼지 않는다.

- 레이어 · 구현 스타일 `docs/architecture.md` / 코드 · 커밋 `docs/code-convention.md` · `docs/git-convention.md` / 로그 · 지표 `docs/logging-convention.md` · `docs/metrics-convention.md`
- 설계와 결정 `docs/msa/running-session-service/` · `docs/msa/decisions.md`, Kafka 계약 `docs/api-spec.md` 14장, 러닝 DB `docs/erd.md` 7장

## 주의사항

- `contracts/`는 메인 저장소와 같은 복사본이다 — 한쪽을 고치면 다른 쪽도 같은 내용으로 고친다. `contracts/golden-tracks/`의 기대값은 이 저장소가 `GOLDEN_UPDATE=true ./gradlew test --tests '*GoldenTrackEquivalenceTest' --rerun`으로 만든다(옛 엔진을 지운 뒤, D-140) — 계산을 일부러 바꿀 때만 쓰고, 만든 값은 메인 복사본에도 넣는다.
- `application/running/common/`의 끝내기 계산 클래스는 메인의 옛 엔진과 같은 코드다. 옛 엔진을 지우기 전까지 고치면 메인도 고친다.
- 메인 DB의 테이블을 읽지 않는다. 서비스 사이는 Kafka로만 주고받는다.
- 다중 인스턴스 전제다 — 인스턴스 메모리나 세션 Redis 상태를 바꾸면 메인 저장소에서 `E2E_MULTI_INSTANCE=true` E2E를 돌린다.
- 엔티티를 바꾸면 `infra/db/running-db-schema.sql`도 고치고, 운영 러닝 DB에는 배포 전에 손으로 적용한다(운영은 `JPA_DDL=validate`).
- `.env` 등 시크릿 파일은 커밋하지 않고, 키 값은 출력 시 마스킹한다.
