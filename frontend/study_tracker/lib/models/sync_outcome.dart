/// 서버 동기화(올리기·내려받기)의 결과
sealed class SyncOutcome {
  const SyncOutcome();
}

/// 끝남. [message]는 사용자에게 보일 한 줄
final class SyncDone extends SyncOutcome {
  const SyncDone(this.message);
  final String message;
}

/// 마지막 동기화 뒤에 이 기기와 서버가 둘 다 바뀜: 어느 쪽을 쓸지 사용자가 고른다
final class SyncConflict extends SyncOutcome {
  const SyncConflict();
}

/// 하지 못함(연결 실패·서버 오류·서버에 저장본 없음 등). 아무것도 바꾸지 않았다
final class SyncFailed extends SyncOutcome {
  const SyncFailed(this.message);
  final String message;
}

/// 서버에 있는 저장본
typedef ServerSnapshot = ({int revision, Map<String, dynamic> snapshot});

/// 서버의 올리기 응답
sealed class UploadReply {
  const UploadReply();
}

/// 올림. 서버의 새 판 번호
final class Uploaded extends UploadReply {
  const Uploaded(this.revision);
  final int revision;
}

/// 서버 판이 [UploadReply]를 보낼 때의 기준 판보다 새로움(다른 기기가 올림)
final class ServerAhead extends UploadReply {
  const ServerAhead();
}
