/// 웹(Chrome) 테스트: 프로젝트 파일을 읽을 수 없다. 시드를 쓰는 테스트는
/// `skip: needsSeedFile`로 웹에서 건너뛴다.
String readSeedFile(String path) =>
    throw UnsupportedError('웹 테스트에서는 시드 파일($path)을 읽을 수 없다');
