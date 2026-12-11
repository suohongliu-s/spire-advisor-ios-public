package main

import (
	"context"
	"crypto/sha256"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"testing"
)

func TestChecksum(t *testing.T) {
	data := []byte("release")
	bad := false
	s := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if bad {
			w.Write([]byte("damaged"))
		} else {
			w.Write(data)
		}
	}))
	defer s.Close()
	item := asset{"verified.zip", s.URL, fmt.Sprintf("%x", sha256.Sum256(data)), int64(len(data))}
	dir := t.TempDir()
	path, err := fetch(context.Background(), dir, item, func(int64) {})
	if err != nil || !valid(path, item) {
		t.Fatal(err)
	}
	os.Remove(path)
	bad = true
	if _, err = fetch(context.Background(), dir, item, func(int64) {}); err == nil {
		t.Fatal("accepted incorrect hash")
	}
	if _, err = os.Stat(path); !os.IsNotExist(err) {
		t.Fatal("invalid file saved")
	}
}
func TestReleaseAssembly(t *testing.T) {
	if os.Getenv("SPIREADVISOR_TEST_DOWNLOAD") != "1" {
		t.Skip("requires the upstream release downloads")
	}
	dir := t.TempDir()
	output, err := assemble(filepath.Join(dir, "cache"), filepath.Join(dir, "result"), func(stage int, s string) { t.Log(stage, s) })
	if err != nil {
		logs, _ := filepath.Glob(filepath.Join(dir, "cache", "install-*.log"))
		for _, p := range logs {
			b, _ := os.ReadFile(p)
			if len(b) > 3500 {
				b = b[len(b)-3500:]
			}
			t.Log(string(b))
		}
		t.Fatal(err)
	}
	if !valid(filepath.Join(output, mod.Name), mod) {
		t.Fatal("wrong mod")
	}
}
