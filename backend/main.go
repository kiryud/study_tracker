// study_tracker 서버: 계정(가입·로그인)과 동기화(DB 통째로 올리기·내려받기)만 맡는다.
//
// 서버 규모상 역할이 거의 없어서, 의존성 주입 같은 복잡한 프레임워크 없이
// Go 표준 라이브러리만으로 만든다(2026-12-14 결정).
//
// 앱과의 약속은 frontend/study_tracker/lib/feature/remote/service/auth_api_service.dart 를 따른다.
//
//	POST /api/v1/auth/signup   {id, nick, pw}                      → 201 {uuid, nick, token} | 409
//	POST /api/v1/auth/login    {id, pw}                            → 200 {uuid, nick, token} | 401
//	POST /api/v1/sync/upload   {uuid, baseRevision, force, snapshot} → 200 {revision} | 409
//	GET  /api/v1/sync/download?uuid=                               → 200 {revision, snapshot} | 404
package main

import (
	"flag"
	"log"
	"net/http"
	"os"
	"time"
)

func main() {
	addr := flag.String("addr", envOr("ADDR", "127.0.0.1:8080"), "들을 주소")
	dataDir := flag.String("data", envOr("DATA_DIR", "./data"), "계정·스냅샷을 저장할 폴더")
	flag.Parse()

	secret, err := loadOrCreateSecret(*dataDir)
	if err != nil {
		log.Fatalf("토큰 비밀값을 준비하지 못함: %v", err)
	}
	st, err := openStore(*dataDir)
	if err != nil {
		log.Fatalf("저장소를 열지 못함: %v", err)
	}

	srv := &server{store: st, secret: secret}
	httpSrv := &http.Server{
		Addr:              *addr,
		Handler:           logRequests(srv.routes()),
		ReadHeaderTimeout: 10 * time.Second,
		ReadTimeout:       60 * time.Second,
		WriteTimeout:      60 * time.Second,
		IdleTimeout:       120 * time.Second,
	}
	log.Printf("study_tracker 서버: http://%s/api/v1 (데이터: %s)", *addr, *dataDir)
	log.Fatal(httpSrv.ListenAndServe())
}

func envOr(key, def string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return def
}

func logRequests(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		rw := &statusWriter{ResponseWriter: w, status: http.StatusOK}
		start := time.Now()
		next.ServeHTTP(rw, r)
		log.Printf("%s %s → %d (%s)", r.Method, r.URL.Path, rw.status, time.Since(start).Round(time.Millisecond))
	})
}

type statusWriter struct {
	http.ResponseWriter
	status int
}

func (s *statusWriter) WriteHeader(code int) {
	s.status = code
	s.ResponseWriter.WriteHeader(code)
}
