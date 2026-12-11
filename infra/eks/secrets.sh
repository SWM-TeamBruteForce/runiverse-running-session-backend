#!/usr/bin/env bash
# Parameter Store 값을 쿠버네티스 Secret running-session으로 넣는다 — 값은 화면에 찍지 않는다. 값을 바꾸면 다시 돌리고 파드를 재시작한다.
# 메인과 같은 값 일부(/runiverse/deploy) + 세션 것(/runiverse/deploy-session). Kafka CA(Secret kafka-ca)는 메인 저장소의 secrets.sh가 넣는다
set -Eeuo pipefail
export AWS_REGION="${AWS_REGION:-ap-northeast-2}" AWS_PAGER=""

# 경로 아래 값을 {이름: 값} JSON으로. 둘째 인자부터는 남길 이름
params() {
  local path="$1"
  shift
  aws ssm get-parameters-by-path --path "$path" --with-decryption --output json | python3 -c '
import json, sys
keep = set(sys.argv[1:])
values = {p["Name"].rsplit("/", 1)[1]: p["Value"] for p in json.load(sys.stdin)["Parameters"]}
missing = keep - values.keys()
if missing:
    sys.exit("Parameter Store에 값이 없습니다: " + ", ".join(sorted(missing)))
print(json.dumps({k: values[k] for k in keep}))' "$@"
}

shared="$(params /runiverse/deploy APP_TIME_ZONE JWT_ACCESS_SECRET LOG_DIR S3_REGION S3_USER_ASSET_BUCKET S3_GPS_TRACK_BUCKET \
  KAFKA_ENV KAFKA_BOOTSTRAP_SERVERS KAFKA_SSL_CA_LOCATION)"
own="$(params /runiverse/deploy-session DATABASE_URL DATABASE_USERNAME DATABASE_PASSWORD JPA_DDL SQL_INIT_MODE \
  REDIS_PASSWORD KAFKA_SASL_USERNAME KAFKA_SASL_PASSWORD)"
printf '%s\n%s\n' "$shared" "$own" | python3 -c '
import json, sys
merged = {}
for line in sys.stdin:
    merged.update(json.loads(line))
print(json.dumps({"apiVersion": "v1", "kind": "Secret", "metadata": {"name": "running-session", "namespace": "runiverse"},
                  "stringData": merged}))' | kubectl apply --server-side --force-conflicts -f -
