package main

import (
	"bytes"
	"encoding/json"
	"errors"
	"log"
	"net/http"
	"strings"
	"time"
)

const maxSnapshotBytes = 64 << 20 // 앱 상태 JSON 하나. 넉넉하게 64MB

type server struct {
	store  *store
	secret []byte
}

func (s *server) routes() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("POST /api/v1/auth/signup", s.signup)
	mux.HandleFunc("POST /api/v1/auth/login", s.login)
	mux.HandleFunc("POST /api/v1/sync/upload", s.upload)
	mux.HandleFunc("GET /api/v1/sync/download", s.download)
	mux.HandleFunc("GET /api/v1/health", func(w http.ResponseWriter, _ *http.Request) {
		writeJSON(w, http.StatusOK, map[string]string{"status": "ok"})
	})
	return mux
}

// ── 계정 ────────────────────────────────────────────────────

func (s *server) signup(w http.ResponseWriter, r *http.Request) {
	var req struct {
		ID   string `json:"id"`
		Nick string `json:"nick"`
		Pw   string `json:"pw"`
	}
	if !readJSON(w, r, 1<<16, &req) {
		return
	}
	id := strings.TrimSpace(req.ID)
	if id == "" || req.Pw == "" {
		writeError(w, http.StatusBadRequest, "아이디와 비밀번호가 필요합니다")
		return
	}
	nick := strings.TrimSpace(req.Nick)
	if nick == "" {
		nick = id
	}
	hash, err := hashPassword(req.Pw)
	if err != nil {
		internalError(w, err)
		return
	}
	u := user{UUID: userUUID(id), Nick: nick, PwHash: hash}
	if err := s.store.addUser(id, u); errors.Is(err, errExists) {
		writeError(w, http.StatusConflict, "이미 가입된 아이디입니다")
		return
	} else if err != nil {
		internalError(w, err)
		return
	}
	writeJSON(w, http.StatusCreated, map[string]string{
		"uuid": u.UUID, "nick": u.Nick, "token": issueToken(s.secret, u.UUID, time.Now()),
	})
}

func (s *server) login(w http.ResponseWriter, r *http.Request) {
	var req struct {
		ID string `json:"id"`
		Pw string `json:"pw"`
	}
	if !readJSON(w, r, 1<<16, &req) {
		return
	}
	id := strings.TrimSpace(req.ID)
	u, ok := s.store.getUser(id)
	if !ok || !checkPassword(u.PwHash, req.Pw) {
		writeError(w, http.StatusUnauthorized, "아이디 또는 비밀번호가 일치하지 않습니다")
		return
	}
	writeJSON(w, http.StatusOK, map[string]string{
		"uuid": u.UUID, "nick": u.Nick, "token": issueToken(s.secret, u.UUID, time.Now()),
	})
}

// ── 동기화 ──────────────────────────────────────────────────

func (s *server) upload(w http.ResponseWriter, r *http.Request) {
	var req struct {
		UUID         string          `json:"uuid"` // 없어도 된다. 있으면 토큰 주인과 같아야 한다
		BaseRevision *int            `json:"baseRevision"`
		Force        bool            `json:"force"`
		Snapshot     json.RawMessage `json:"snapshot"`
	}
	if !readJSON(w, r, maxSnapshotBytes, &req) {
		return
	}
	uuid, ok := s.syncUser(w, r, req.UUID)
	if !ok {
		return
	}
	snap := bytes.TrimSpace(req.Snapshot)
	if len(snap) == 0 || snap[0] != '{' {
		writeError(w, http.StatusBadRequest, "snapshot은 JSON 객체여야 합니다")
		return
	}
	rev, conflict, err := s.store.putSnapshot(uuid, req.BaseRevision, req.Force, snap)
	if err != nil {
		internalError(w, err)
		return
	}
	if conflict {
		writeError(w, http.StatusConflict, "서버에 더 새 판이 있습니다")
		return
	}
	writeJSON(w, http.StatusOK, map[string]int{"revision": rev})
}

func (s *server) download(w http.ResponseWriter, r *http.Request) {
	uuid, ok := s.syncUser(w, r, r.URL.Query().Get("uuid"))
	if !ok {
		return
	}
	f, err := s.store.readSnapshot(uuid)
	if err != nil {
		internalError(w, err)
		return
	}
	if f == nil {
		writeError(w, http.StatusNotFound, "서버에 저장본이 없습니다")
		return
	}
	writeJSON(w, http.StatusOK, f)
}

// syncUser: 동기화 요청의 주인을 로그인 토큰(Authorization: Bearer)으로 정한다.
// 요청에 uuid가 따로 오면(옛 앱) 토큰 주인과 같아야 한다.
func (s *server) syncUser(w http.ResponseWriter, r *http.Request, claimed string) (string, bool) {
	tok, ok := strings.CutPrefix(r.Header.Get("Authorization"), "Bearer ")
	uuid, valid := verifyToken(s.secret, strings.TrimSpace(tok), time.Now())
	if !ok || !valid {
		writeError(w, http.StatusUnauthorized, "로그인 토큰이 없거나 맞지 않습니다")
		return "", false
	}
	if claimed != "" && claimed != uuid {
		writeError(w, http.StatusForbidden, "토큰 주인과 다른 계정입니다")
		return "", false
	}
	if !uuidPattern.MatchString(uuid) || !s.store.hasUUID(uuid) {
		writeError(w, http.StatusUnauthorized, "서버에 가입한 계정이 아닙니다")
		return "", false
	}
	return uuid, true
}

// ── JSON 도우미 ─────────────────────────────────────────────

func readJSON(w http.ResponseWriter, r *http.Request, limit int64, v any) bool {
	r.Body = http.MaxBytesReader(w, r.Body, limit)
	if err := json.NewDecoder(r.Body).Decode(v); err != nil {
		var tooBig *http.MaxBytesError
		if errors.As(err, &tooBig) {
			writeError(w, http.StatusRequestEntityTooLarge, "요청이 너무 큽니다")
		} else {
			writeError(w, http.StatusBadRequest, "JSON을 읽지 못했습니다")
		}
		return false
	}
	return true
}

func writeJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	if err := json.NewEncoder(w).Encode(v); err != nil {
		log.Printf("응답 쓰기 실패: %v", err)
	}
}

func writeError(w http.ResponseWriter, status int, msg string) {
	writeJSON(w, status, map[string]string{"error": msg})
}

func internalError(w http.ResponseWriter, err error) {
	log.Printf("내부 오류: %v", err)
	writeError(w, http.StatusInternalServerError, "서버 내부 오류")
}
