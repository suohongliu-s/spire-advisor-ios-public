package main

import (
	"archive/zip"
	"bufio"
	"context"
	"crypto/sha256"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"sync"
	"time"
)

const release = "https://github.com/suohongliu-s/spire-advisor-ios-public/releases/download/v0.4.0-beta.2/"
const weightsName = "STS2-v0.114.0-A10-six-roles-1207ctrl-20261203.zip"

type asset struct {
	Name, URL, SHA string
	Size           int64
}

var weights = asset{weightsName, "https://github.com/YuuLuo/spirenet/releases/download/v2.2/" + weightsName, "a5f36ab0b73f6b02a9754b745e9c8d50197354b63fb6204ec21d03bf01446158", 520072036}
var kit = asset{"SpireAdvisor-iOS-Installer.zip", release + "SpireAdvisor-iOS-Installer.zip", "cf0bd40ba6a541080a04c2b510718d8945590b88ac383842ba9570d3b2489408", 8236778}
var mod = asset{"SpireAdvisor-Mod.zip", release + "SpireAdvisor-Mod.zip", "f15b355c34b7361d5b295e6ac7fb6cf9dd2aa2bc00302ad8b907eb417eb35978", 316984}

// Companion inputs pinned by the v0.4.0-beta.2 kit. Use the raw commit URL for
// localization so public installs do not consume the GitHub REST API quota.
var kitInputs = []asset{
	{"fair-localization-eng.json", "https://raw.githubusercontent.com/YuuLuo/spire-advisor/e4e55d5c72b6e3ef425ffd2249d6d971ad799e6a/vocab/fair-localization-eng.json", "06200e3a94994feae0fcf635876dd9eefe3e27168b183b176626769147d685a8", 651550},
	{"SpireAdvisor-encoder.zip", "https://codeload.github.com/YuuLuo/spire-advisor/zip/e4e55d5c72b6e3ef425ffd2249d6d971ad799e6a", "d2959538343288acac13c45e8a57f52afcf076bacfa041786ae47a7ed397a43f", 3645014},
	{"STS2Mobile-1.6.0.ipa", "https://github.com/MikeMikerson/sts2-ios-launcher-public/releases/download/v1.6.0/STS2Mobile-1.6.0.ipa", "a6c4f093e88d38f170f6f4849e534812f3545dda3efafac1d659e99534dd6ad8", 130717452},
	{"Python-3.13-iOS-support.b18.tar.gz", "https://github.com/beeware/Python-Apple-support/releases/download/3.13-b18/Python-3.13-iOS-support.b18.tar.gz", "d06acf2a9c7964a8689566353a0e707402eff822037de5e29ba0e16040f7047d", 34524958},
	{"numpy-2.5.2.post1-cp313-cp313-ios_17_0_arm64_iphoneos.whl", "https://api.anaconda.org/download/beeware/numpy/2.5.2.post1/numpy-2.5.2.post1-cp313-cp313-ios_17_0_arm64_iphoneos.whl", "9fd06cac5ce4ba16decd52c189b5046cb727a36a9a1e50dbd3cc38c512cac1a3", 5560871},
}

func pythonAsset() asset {
	platform, hash, size := "aarch64-apple-darwin", "52721745b0fa3196e4d0381fa5c06dda1d54343b90d49d90c3bba52d1171bd98", int64(16456948)
	if runtime.GOOS == "windows" {
		platform, hash, size = "x86_64-pc-windows-msvc", "76e0a9749c4deeb975a4b6b36d54be4e43f0c2a4c654bedab5d2e4d62dbc3006", 21299543
	}
	name := "cpython-3.13.9+20251014-" + platform + "-install_only_stripped.tar.gz"
	return asset{name, "https://github.com/astral-sh/python-build-standalone/releases/download/20251014/" + name, hash, size}
}
func valid(path string, a asset) bool {
	f, e := os.Open(path)
	if e != nil {
		return false
	}
	defer f.Close()
	info, e := f.Stat()
	if e != nil || info.Size() != a.Size {
		return false
	}
	h := sha256.New()
	_, e = io.Copy(h, f)
	return e == nil && fmt.Sprintf("%x", h.Sum(nil)) == a.SHA
}

var client = &http.Client{Timeout: 4 * time.Minute}

// Resolve an upstream release once. All ranges then use the same CDN URL instead
// of asking GitHub for a new redirect for each chunk of the model archive.
func resolveRelease(ctx context.Context, a asset) (string, error) {
	if !strings.HasPrefix(a.URL, "https://github.com/") {
		return a.URL, nil
	}
	endpoint := a.URL
	c := &http.Client{Timeout: 30 * time.Second, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
	req, e := http.NewRequestWithContext(ctx, "GET", endpoint, nil)
	if e != nil {
		return "", e
	}
	req.Header.Set("Accept", "application/octet-stream")
	req.Header.Set("User-Agent", "SpireAdvisor-Installer/1.3")
	r, e := c.Do(req)
	if e != nil {
		return "", e
	}
	defer r.Body.Close()
	if r.StatusCode >= 300 && r.StatusCode < 400 {
		dest, e := r.Location()
		if e != nil || dest.Scheme != "https" {
			return "", fmt.Errorf("invalid HTTPS release redirect")
		}
		return dest.String(), nil
	}
	if r.StatusCode == 200 {
		return a.URL, nil
	}
	return "", fmt.Errorf("%s: HTTP %d", a.Name, r.StatusCode)
}

func fetchPart(ctx context.Context, file *os.File, a asset, start, end int64, partial bool) error {
	ctx, cancel := context.WithCancel(ctx)
	defer cancel()
	const idle = 35 * time.Second
	timer := time.AfterFunc(idle, cancel)
	defer timer.Stop()
	req, e := http.NewRequestWithContext(ctx, "GET", a.URL, nil)
	if e != nil {
		return e
	}
	if partial {
		req.Header.Set("Range", fmt.Sprintf("bytes=%d-%d", start, end))
	}
	req.Header.Set("User-Agent", "SpireAdvisor-Installer/1.3")
	r, e := client.Do(req)
	if e != nil {
		var ue *url.Error
		if errors.As(e, &ue) {
			return ue.Err
		}
		return e
	}
	defer r.Body.Close()
	if partial {
		if r.StatusCode != 206 || r.Header.Get("Content-Range") != fmt.Sprintf("bytes %d-%d/%d", start, end, a.Size) {
			return fmt.Errorf("invalid range response (%d)", r.StatusCode)
		}
	} else if r.StatusCode != 200 {
		return fmt.Errorf("HTTP %d", r.StatusCode)
	}
	dest := io.NewOffsetWriter(file, start)
	remaining := end - start + 1
	buf := make([]byte, 64<<10)
	for remaining > 0 {
		n, err := io.ReadFull(r.Body, buf[:min(int64(len(buf)), remaining)])
		if err != nil {
			return fmt.Errorf("incomplete download: %w", err)
		}
		if _, err = dest.Write(buf[:n]); err != nil {
			return err
		}
		remaining -= int64(n)
		timer.Reset(idle)
	}
	return nil
}
func fetch(ctx context.Context, cache string, a asset, progress func(int64)) (string, error) {
	path := filepath.Join(cache, a.Name)
	if valid(path, a) {
		progress(a.Size)
		return path, nil
	}
	resolved, e := resolveRelease(ctx, a)
	if e != nil {
		return "", e
	}
	a.URL = resolved
	file, e := os.CreateTemp(cache, ".download-")
	if e != nil {
		return "", e
	}
	defer os.Remove(file.Name())
	defer file.Close()
	const chunk = int64(2 << 20)
	for attempt := 0; attempt < 3; attempt++ {
		if e = ctx.Err(); e != nil {
			return "", e
		}
		if e = file.Truncate(0); e != nil {
			return "", e
		}
		if a.Size > 12<<20 && attempt != 1 {
			jobCtx, cancel := context.WithCancel(ctx)
			var wg sync.WaitGroup
			var mu sync.Mutex
			var problem error
			var total int64
			tasks := make(chan int64)
			for i := 0; i < 6; i++ {
				wg.Add(1)
				go func() {
					defer wg.Done()
					for start := range tasks {
						end := min(start+chunk, a.Size) - 1
						var err error
						for retry := 0; retry < 6 && jobCtx.Err() == nil; retry++ {
							err = fetchPart(jobCtx, file, a, start, end, true)
							if err == nil {
								break
							}
						}
						mu.Lock()
						if err != nil {
							if problem == nil {
								problem = err
							}
							cancel()
						} else {
							total += end - start + 1
							progress(total)
						}
						mu.Unlock()
					}
				}()
			}
			for start := int64(0); start < a.Size && jobCtx.Err() == nil; start += chunk {
				tasks <- start
			}
			close(tasks)
			wg.Wait()
			cancel()
			e = problem
		} else {
			e = fetchPart(ctx, file, a, 0, a.Size-1, false)
		}
		if e == nil && valid(file.Name(), a) {
			if e = file.Close(); e != nil {
				return "", e
			}
			if e = os.Rename(file.Name(), path); e != nil && !valid(path, a) {
				return "", e
			}
			progress(a.Size)
			return path, nil
		}
		if e == nil {
			e = fmt.Errorf("SHA-256 mismatch")
		}
	}
	return "", fmt.Errorf("%s: %w", a.Name, e)
}

type report func(stage int, message string)

func assemble(cache, outputRoot string, tell report) (string, error) {
	if e := os.MkdirAll(cache, 0700); e != nil {
		return "", e
	}
	tmp, e := os.MkdirTemp(cache, "work-")
	if e != nil {
		return "", e
	}
	defer os.RemoveAll(tmp)
	files := map[string]string{}
	for _, a := range []asset{kit, mod, weights, pythonAsset()} {
		stage := 1
		if a.Name == weightsName {
			stage = 2
		}
		if a.Name == pythonAsset().Name {
			stage = 3
		}
		tell(stage, a.Name)
		path, err := fetch(context.Background(), cache, a, func(n int64) { tell(stage, fmt.Sprintf("%s · %d%%", a.Name, n*100/a.Size)) })
		if err != nil {
			return "", err
		}
		files[a.Name] = path
	}
	for _, a := range kitInputs {
		tell(3, a.Name)
		if _, err := fetch(context.Background(), cache, a, func(n int64) { tell(3, fmt.Sprintf("%s · %d%%", a.Name, n*100/a.Size)) }); err != nil {
			return "", err
		}
	}
	tell(3, "Python 3.13")
	tar := "/usr/bin/tar"
	py := filepath.Join(tmp, "python", "bin", "python3.13")
	if runtime.GOOS == "windows" {
		tar = filepath.Join(os.Getenv("SystemRoot"), "System32", "tar.exe")
		py = filepath.Join(tmp, "python", "python.exe")
	}
	if e = command(tar, "-xzf", files[pythonAsset().Name], "-C", tmp).Run(); e != nil {
		return "", fmt.Errorf("Python: %w", e)
	}
	if e = os.MkdirAll(outputRoot, 0700); e != nil {
		return "", e
	}
	staging, e := os.MkdirTemp(outputRoot, ".spire-")
	if e != nil {
		return "", e
	}
	defer os.RemoveAll(staging)
	ipa := filepath.Join(staging, "SpireAdvisor-iOS-unsigned.ipa")
	cmd := command(py, "-I", "-u", files[kit.Name], "--inputs", cache, "--weights", files[weightsName], "--output", ipa)
	cmd.Dir = tmp
	cmd.Env = append(os.Environ(), "PYTHONNOUSERSITE=1", "PYTHONUTF8=1", "PIP_DISABLE_PIP_VERSION_CHECK=1", "PIP_NO_INPUT=1")
	log, e := os.CreateTemp(cache, "install-*.log")
	if e != nil {
		return "", e
	}
	defer log.Close()
	if runtime.GOOS == "darwin" {
		// The kit creates a copy-based venv when dependencies are missing.
		// Portable macOS Python resolves libpython relative to its executable,
		// so install the pinned converter in the extracted, disposable prefix.
		tell(3, "PyTorch / ONNX")
		deps := command(py, "-I", "-m", "pip", "install", "--only-binary=:all:", "torch==2.9.1", "numpy==2.3.5", "onnx==1.23.2", "onnxruntime==1.32.0", "zstandard==0.25.0")
		deps.Dir, deps.Env = tmp, cmd.Env
		deps.Stdout, deps.Stderr = log, log
		if e = deps.Run(); e != nil {
			return "", fmt.Errorf("Python dependencies: %s (%w)", filepath.Base(log.Name()), e)
		}
	}
	reader, writer := io.Pipe()
	cmd.Stdout = io.MultiWriter(log, writer)
	cmd.Stderr = cmd.Stdout
	done := make(chan struct{})
	go func() {
		defer close(done)
		s := bufio.NewScanner(reader)
		s.Buffer(make([]byte, 4096), 1024*1024)
		for s.Scan() {
			line := s.Text()
			if strings.HasPrefix(line, "Downloading ") {
				tell(3, strings.TrimPrefix(line, "Downloading "))
			}
			if strings.HasPrefix(line, "Converting and checking ") {
				tell(4, strings.TrimSuffix(strings.TrimPrefix(line, "Converting and checking "), "..."))
			}
		}
		io.Copy(io.Discard, reader)
	}()
	e = cmd.Run()
	writer.Close()
	<-done
	reader.Close()
	if e != nil {
		return "", fmt.Errorf("IPA generation failed. %s (%w)", filepath.Base(log.Name()), e)
	}
	if e = checkIPA(ipa); e != nil {
		return "", e
	}
	data, e := os.ReadFile(files[mod.Name])
	if e != nil {
		return "", e
	}
	if e = os.WriteFile(filepath.Join(staging, mod.Name), data, 0600); e != nil {
		return "", e
	}
	dest := filepath.Join(outputRoot, "SpireAdvisor-v0.4.0-beta.2-"+strings.TrimPrefix(filepath.Base(staging), ".spire-"))
	if e = os.Rename(staging, dest); e != nil {
		return "", e
	}
	log.Close()
	os.Remove(log.Name())
	return dest, nil
}
func checkIPA(file string) error {
	z, e := zip.OpenReader(file)
	if e != nil {
		return e
	}
	defer z.Close()
	required := map[string]bool{"FullGame": false, "Info.plist": false}
	for _, r := range []string{"DEFECT", "FOOL", "IRONCLAD", "NECROBINDER", "REGENT", "SILENT"} {
		required["Advisor/"+r+".onnx"] = false
	}
	for _, f := range z.File {
		if strings.HasPrefix(f.Name, "Payload/FullGame.app/") && f.UncompressedSize64 > 0 {
			delete(required, strings.TrimPrefix(f.Name, "Payload/FullGame.app/"))
		}
	}
	if len(required) > 0 {
		return fmt.Errorf("IPA is incomplete")
	}
	return nil
}
func command(name string, args ...string) *exec.Cmd {
	c := exec.Command(name, args...)
	platformProcess(c)
	return c
}
