#!/bin/zsh
# 처음 쓰는 사람의 길 따라가기(spec/walk_1214.md) 스크린샷 찍기.
# - backend/bin 서버를 127.0.0.1:${WALK_PORT:-8080}에 임시 데이터 폴더로 띄운다(backend/data는 쓰지 않음).
#   8080을 다른 프로그램이 쓰고 있으면 WALK_PORT=18080 zsh run.sh 처럼 포트를 바꾼다.
# - walk_1214.dart를 앱의 test/ 아래에 잠깐 복사해 돌리고 끝나면 지운다(테스트로 남기지 않음).
# 결과: 이 폴더의 W*_NN_<크기>.png, notes_<크기>.jsonl
set -u
HERE=${0:A:h}
ROOT=${HERE:h:h:h}
APP=$ROOT/frontend/study_tracker
ARCH=$(uname -m); [[ $ARCH == arm64 ]] || ARCH=amd64
DATA=$(mktemp -d)
TMP_TEST=$APP/test/_walk_1214_tmp_test.dart
PORT=${WALK_PORT:-8080}

$ROOT/backend/bin/study-tracker-server-darwin-$ARCH -addr 127.0.0.1:$PORT -data $DATA &
SERVER=$!
cleanup() { kill $SERVER 2>/dev/null; rm -f $TMP_TEST; rm -rf $DATA; }
trap cleanup EXIT

for i in {1..20}; do curl -sf http://127.0.0.1:$PORT/api/v1/health >/dev/null && break; sleep 0.3; done
curl -sf http://127.0.0.1:$PORT/api/v1/health || { echo "서버가 뜨지 않음"; exit 1; }
echo

rm -f $HERE/W*_*.png(N)
cp $HERE/walk_1214.dart $TMP_TEST
cd $APP
flutter test $TMP_TEST \
  --dart-define=API_HOST=http://127.0.0.1:$PORT \
  --dart-define=WALK_SERVER=1 "$@"
