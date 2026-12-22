package main

import (
	"crypto/rand"
	_ "embed"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"net"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"sync"
	"time"
)

//go:embed index.html
var page []byte

type view struct {
	Mode    string
	Stage   int
	Message string
	Opened  bool
}
type app struct {
	sync.Mutex
	state               view
	dest, cache, output string
	last                time.Time
}

func browser(url string) error {
	if runtime.GOOS == "darwin" {
		return exec.Command("/usr/bin/open", url).Run()
	}
	return command(filepath.Join(os.Getenv("SystemRoot"), "System32", "rundll32.exe"), "url.dll,FileProtocolHandler", url).Run()
}
func sideload(dest string) bool {
	ipa := filepath.Join(dest, "SpireAdvisor-iOS-unsigned.ipa")
	if runtime.GOOS == "darwin" {
		return exec.Command("/usr/bin/open", "-a", "Sideloadly", ipa).Run() == nil
	}
	for _, base := range []string{os.Getenv("ProgramFiles"), os.Getenv("ProgramFiles(x86)"), os.Getenv("LOCALAPPDATA")} {
		if base == "" {
			continue
		}
		for _, dir := range []string{"Sideloadly", filepath.Join("Programs", "Sideloadly")} {
			name := filepath.Join(base, dir, "Sideloadly.exe")
			if _, e := os.Stat(name); e == nil {
				c := exec.Command(name, ipa)
				if c.Start() == nil {
					go c.Wait()
					return true
				}
			}
		}
	}
	return false
}
func (a *app) run() {
	dir, err := assemble(a.cache, a.output, func(n int, msg string) { a.Lock(); a.state.Stage = n; a.state.Message = msg; a.Unlock() })
	opened := false
	if err == nil {
		opened = sideload(dir)
	}
	a.Lock()
	defer a.Unlock()
	a.last = time.Now()
	if err != nil {
		a.state.Mode = "error"
		a.state.Message = err.Error()
		return
	}
	a.dest = dir
	a.state = view{Mode: "ready", Stage: 5, Opened: opened}
}
func (a *app) handle(w http.ResponseWriter, r *http.Request) {
	a.Lock()
	defer a.Unlock()
	a.last = time.Now()
	w.Header().Set("Content-Type", "application/json")
	switch r.URL.Path {
	case "status":
		if r.Method != "GET" {
			http.Error(w, "Method", 405)
			return
		}
	case "start", "sideload", "folder", "logs":
		if r.Method != "POST" || r.Header.Get("Origin") != "http://"+r.Host {
			http.Error(w, "Origin", 403)
			return
		}
		switch r.URL.Path {
		case "start":
			if a.state.Mode == "idle" || a.state.Mode == "error" {
				a.state = view{Mode: "working", Stage: 1}
				go a.run()
			}
		case "sideload":
			if a.dest != "" {
				a.state.Opened = sideload(a.dest)
			}
		case "folder", "logs":
			dir := a.dest
			if r.URL.Path == "logs" {
				dir = a.cache
			}
			if dir != "" {
				if runtime.GOOS == "darwin" {
					exec.Command("/usr/bin/open", dir).Run()
				} else {
					c := exec.Command(filepath.Join(os.Getenv("SystemRoot"), "explorer.exe"), dir)
					if c.Start() == nil {
						go c.Wait()
					}
				}
			}
		}
	default:
		http.NotFound(w, r)
		return
	}
	json.NewEncoder(w).Encode(a.state)
}
func main() {
	cache, e := os.UserCacheDir()
	if e != nil {
		return
	}
	home, e := os.UserHomeDir()
	if e != nil {
		return
	}
	a := &app{state: view{Mode: "idle"}, cache: filepath.Join(cache, "SpireAdvisorInstaller", "v0.4.0-beta.1"), output: filepath.Join(home, "Downloads"), last: time.Now()}
	l, e := net.Listen("tcp4", "127.0.0.1:0")
	if e != nil {
		return
	}
	defer l.Close()
	var secret [24]byte
	if _, e = rand.Read(secret[:]); e != nil {
		return
	}
	prefix := "/" + hex.EncodeToString(secret[:]) + "/"
	host := l.Addr().String()
	mux := http.NewServeMux()
	mux.Handle(prefix, http.StripPrefix(prefix, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Host != host {
			http.Error(w, "Host", 403)
			return
		}
		w.Header().Set("Cache-Control", "no-store")
		w.Header().Set("Referrer-Policy", "no-referrer")
		w.Header().Set("X-Content-Type-Options", "nosniff")
		w.Header().Set("Content-Security-Policy", "default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; connect-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'")
		if r.URL.Path == "" && r.Method == "GET" {
			w.Header().Set("Content-Type", "text/html; charset=utf-8")
			w.Write(page)
			return
		}
		a.handle(w, r)
	})))
	server := &http.Server{Handler: mux, ReadHeaderTimeout: 5 * time.Second}
	go func() {
		for range time.Tick(30 * time.Second) {
			a.Lock()
			expired := a.state.Mode != "working" && time.Since(a.last) > 3*time.Minute
			a.Unlock()
			if expired {
				server.Close()
				return
			}
		}
	}()
	go func() {
		if e := browser("http://" + host + prefix); e != nil {
			fmt.Fprintln(os.Stderr, "Open the system default browser:", e)
			server.Close()
		}
	}()
	server.Serve(l)
}
