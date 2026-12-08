import 'dart:io';

/// VM 테스트: 프로젝트 폴더의 시드 파일을 읽는다.
String readSeedFile(String path) => File(path).readAsStringSync();
