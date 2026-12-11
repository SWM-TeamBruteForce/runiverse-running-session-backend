# runiverse-running-session-backend

Runiverse의 러닝 세션 서버다. 방이 확정된 뒤의 대기 · 달리기 · 끝내기를 맡고, 결과를 Kafka로 [메인 서버](https://github.com/SWM-TeamBruteForce/runiverse-backend)에 보낸다.

> 지금 운영의 러닝은 메인 서버가 처리한다(엔진 스위치 `LEGACY`). 이 서버는 EKS에 떠 있지만 사용자 요청과 Kafka 메시지를 받지 않는다.

- **구성** — Java 21 · Spring Boot 4, 러닝 DB(PostgreSQL), 세션 Redis, Kafka, S3
- **실행 · 테스트 · 규칙** — [CLAUDE.md](CLAUDE.md)
- **설계** — 메인 저장소 [docs/msa/running-session-service](https://github.com/SWM-TeamBruteForce/runiverse-backend/tree/main/docs/msa/running-session-service)

## 배포

`main`에 머지하면 [cd-prod.yml](.github/workflows/cd-prod.yml)이 테스트 → 이미지 올리기 → EKS `running-session` 배포를 한다. 새 파드가 준비되지 못하면 직전 버전으로 되돌린다.

- **이미지만 바꾼다.** 설정을 바꾼 때는 손으로 한다.

```bash
export SESSION_IMAGE=$(kubectl -n runiverse get deploy running-session -o jsonpath='{.spec.template.spec.containers[0].image}')
envsubst '$SESSION_IMAGE' < infra/eks/session.yaml | kubectl apply -f -      # 매니페스트
infra/eks/secrets.sh && kubectl -n runiverse rollout restart deploy/running-session   # Parameter Store 값
```

- **되돌리기** — `kubectl -n runiverse rollout undo deploy/running-session`
- 엔진 스위치를 `SESSION`으로 켠 뒤에는 러닝 시간(18–22시)에 머지하지 않는다 — 파드가 바뀔 때 러닝 WebSocket이 끊긴다.

## 러닝 DB 처음 만들기

`infra/db/running-db-schema.sql` → `src/main/resources/db/running-db-extra.sql` → `infra/db/running-db-accounts.sql` 순서로 돌린다.
