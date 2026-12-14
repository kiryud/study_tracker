package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"sync"
)

// 계정은 data/users.json 하나에, 스냅샷은 사용자마다 data/snapshots/<uuid>.json 에 둔다.
// 사용자 한 명이 쓰는 서버라 DB 서버 없이 파일로 충분하다. 쓰기는 임시 파일에 쓴 뒤 이름을 바꿔
// 중간에 꺼져도 반쯤 쓴 파일이 남지 않게 한다.

type user struct {
	UUID   string `json:"uuid"`
	Nick   string `json:"nick"`
	PwHash string `json:"pwHash"`
}

type snapshotFile struct {
	Revision int             `json:"revision"`
	Snapshot json.RawMessage `json:"snapshot"`
}

type store struct {
	dir   string
	mu    sync.Mutex
	users map[string]user // 키: 아이디
}

var errExists = errors.New("이미 있는 아이디")

var uuidPattern = regexp.MustCompile(`^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$`)

func openStore(dir string) (*store, error) {
	if err := os.MkdirAll(filepath.Join(dir, "snapshots"), 0o700); err != nil {
		return nil, err
	}
	s := &store{dir: dir, users: map[string]user{}}
	b, err := os.ReadFile(s.usersPath())
	if errors.Is(err, os.ErrNotExist) {
		return s, nil
	}
	if err != nil {
		return nil, err
	}
	if err := json.Unmarshal(b, &s.users); err != nil {
		return nil, fmt.Errorf("users.json을 읽지 못함: %w", err)
	}
	return s, nil
}

func (s *store) usersPath() string { return filepath.Join(s.dir, "users.json") }

func (s *store) snapshotPath(uuid string) string {
	return filepath.Join(s.dir, "snapshots", uuid+".json")
}

func (s *store) addUser(id string, u user) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	if _, ok := s.users[id]; ok {
		return errExists
	}
	s.users[id] = u
	if err := s.saveUsersLocked(); err != nil {
		delete(s.users, id)
		return err
	}
	return nil
}

func (s *store) getUser(id string) (user, bool) {
	s.mu.Lock()
	defer s.mu.Unlock()
	u, ok := s.users[id]
	return u, ok
}

func (s *store) hasUUID(uuid string) bool {
	s.mu.Lock()
	defer s.mu.Unlock()
	for _, u := range s.users {
		if u.UUID == uuid {
			return true
		}
	}
	return false
}

func (s *store) saveUsersLocked() error {
	b, err := json.MarshalIndent(s.users, "", "  ")
	if err != nil {
		return err
	}
	return writeAtomic(s.usersPath(), b)
}

// readSnapshot: 없으면 (nil, nil)
func (s *store) readSnapshot(uuid string) (*snapshotFile, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	return s.readSnapshotLocked(uuid)
}

func (s *store) readSnapshotLocked(uuid string) (*snapshotFile, error) {
	b, err := os.ReadFile(s.snapshotPath(uuid))
	if errors.Is(err, os.ErrNotExist) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	var f snapshotFile
	if err := json.Unmarshal(b, &f); err != nil {
		return nil, err
	}
	return &f, nil
}

// putSnapshot: 서버 판이 baseRevision과 같을 때(또는 force)만 저장하고 새 판 번호를 돌려준다.
// 서버 판이 앞서 있으면 conflict=true.
// baseRevision이 nil이면 "서버에 아직 아무것도 없다고 알고 있다"는 뜻으로, 서버 판 0과 같다고 본다.
func (s *store) putSnapshot(uuid string, baseRevision *int, force bool, snap json.RawMessage) (rev int, conflict bool, err error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	cur, err := s.readSnapshotLocked(uuid)
	if err != nil {
		return 0, false, err
	}
	current := 0
	if cur != nil {
		current = cur.Revision
	}
	base := 0
	if baseRevision != nil {
		base = *baseRevision
	}
	if !force && base != current {
		return 0, true, nil
	}
	next := snapshotFile{Revision: current + 1, Snapshot: snap}
	b, err := json.Marshal(next)
	if err != nil {
		return 0, false, err
	}
	if err := writeAtomic(s.snapshotPath(uuid), b); err != nil {
		return 0, false, err
	}
	return next.Revision, false, nil
}

func writeAtomic(path string, b []byte) error {
	tmp, err := os.CreateTemp(filepath.Dir(path), ".tmp-*")
	if err != nil {
		return err
	}
	name := tmp.Name()
	if _, err := tmp.Write(b); err != nil {
		tmp.Close()
		os.Remove(name)
		return err
	}
	if err := tmp.Sync(); err != nil {
		tmp.Close()
		os.Remove(name)
		return err
	}
	if err := tmp.Close(); err != nil {
		os.Remove(name)
		return err
	}
	if err := os.Chmod(name, 0o600); err != nil {
		os.Remove(name)
		return err
	}
	return os.Rename(name, path)
}
