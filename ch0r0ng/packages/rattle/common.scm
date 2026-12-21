(define-module (ch0r0ng packages rattle common)
  #:use-module (ch0r0ng packages rattle crates)
  #:use-module (ch0r0ng rustup)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix git-download)
  #:use-module (guix packages)
  #:export (%rattle-version %rattle-source rattle-rust-toolchain
            crate-inputs %configure-offline-cargo))

(define %commit "3237c1496bb7566637d2bacf51c67d8c984d4e56")

(define (crate-inputs crates)
  (map (lambda (crate) (apply crate-input crate)) crates))

(define %rattle-version (git-version "0.0" "0" %commit))

(define %rattle-source
  (origin
    (method url-fetch)
    (uri (string-append "https://codeload.github.com/anthropics/rattle/tar.gz/"
                        %commit))
    (file-name (string-append "rattle-" (string-take %commit 7) ".tar.gz"))
    (sha256
     (base32 "1w264isqnv36k38mhlp984lwn21yjacpinb5my8c42nsqc5l6paf"))))

(define* (rattle-rust-toolchain #:key (targets '()))
  (rustup-from-manifest
   (search-path %load-path "ch0r0ng/packages/rattle/nightly.toml")
   #:system "x86_64-linux"
   #:profile 'minimal
   #:targets targets))

(define %configure-offline-cargo
  #~(lambda* (#:key inputs #:allow-other-keys)
      (setenv "HOME" (getcwd))
      (setenv "CARGO_HOME" (string-append (getcwd) "/.cargo"))
      (mkdir ".cargo")
      (mkdir "vendor")
      (format #t "按 AnTT 锁文件准备离线 Cargo 依赖~%")
      (for-each
       (lambda (input)
         (when (string-prefix? "crate-" (car input))
           (let* ((hash (substring (car input) 6))
                  (dir (string-append "vendor/" hash)))
             (mkdir dir)
             (invoke "tar" "xf" (cdr input) "--strip-components=1"
                     "-C" dir)
             (call-with-output-file (string-append dir "/.cargo-checksum.json")
               (lambda (port)
                 (format port "{\"files\":{},\"package\":\"~a\"}" hash))))))
       inputs)
      (call-with-output-file ".cargo/config.toml"
        (lambda (port)
          (format port "[net]
offline = true
[build]
jobs = ~a
[source.crates-io]
replace-with = 'vendor'
[source.vendor]
directory = '~a/vendor'
" (parallel-job-count) (getcwd))))))
