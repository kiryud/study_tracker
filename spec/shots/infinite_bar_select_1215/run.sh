#!/bin/zsh
# ∞ 보기 막대 선택 확인: check_1215.dart를 앱 test/ 아래에 잠깐 복사해 돌리고 지운다.
# 결과: 이 폴더의 NN_*_<크기>.png, notes_<크기>.jsonl
HERE=${0:A:h}
APP=$HERE/../../../frontend/study_tracker
TMP_TEST=$APP/test/_bar_select_1215_tmp_test.dart
cleanup() { rm -f $TMP_TEST; }
trap cleanup EXIT
rm -f $HERE/*.png(N)
cp $HERE/check_1215.dart $TMP_TEST
cd $APP && flutter test $TMP_TEST
