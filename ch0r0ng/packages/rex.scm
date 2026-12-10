(define-module (ch0r0ng packages rex)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bootstrap)
  #:use-module (gnu packages elf)
  #:use-module (gnu packages linux)
  #:use-module (guix build-system copy)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (guix utils)
  #:use-module (ice-9 match)
  #:use-module ((nonguix licenses) #:prefix license:))

(define (rex-deb version arch hash)
  (origin
    (method url-fetch)
    (uri (string-append "https://pkgs.superlogical.com/rex/apt/pool/main/r/rex/"
                        "rex_" version "_" arch ".deb"))
    (sha256 (base32 hash))))

(define-public superlogical-rex
  (package
    (name "superlogical-rex")
    (version "1.0.1")
    (source
     (let-system (system target)
       (match (if target (gnu-triplet->nix-system target) system)
         ("x86_64-linux"
          (rex-deb version "amd64"
                   "041ql43yxqcb72k16yvidfg3xbb2k494nqmrlnd8zb5s2qydsjqq"))
         ("aarch64-linux"
          (rex-deb version "arm64"
                   "02i8dzldkqmnhk35s0zv0vb8jxsdgdcn21mbjv3cls4mmcs73qhp")))))
    (build-system copy-build-system)
    (arguments
     (list
      #:substitutable? #f
      #:strip-binaries? #f
      #:install-plan
      #~'(("usr/bin" "bin")
          ("usr/share/terminfo" "share/terminfo")
          ("etc/ssh/ssh_config.d/50-rex.conf" "share/rex/ssh_config.d/"))
      #:phases
      #~(modify-phases %standard-phases
          (replace 'unpack
            (lambda* (#:key source #:allow-other-keys)
              (format #t "正在解包 Rex 官方发行包 ~a~%" source)
              (invoke "ar" "x" source "data.tar.xz")
              (invoke "tar" "xf" "data.tar.xz" "./usr/bin" "./usr/share/terminfo"
                      "./etc/ssh/ssh_config.d/50-rex.conf")))
          (add-after 'install 'patch-rex
            (lambda* (#:key inputs #:allow-other-keys)
              (let ((rex (string-append #$output "/bin/rex"))
                    (loader (search-input-file inputs #$(glibc-dynamic-linker)))
                    (pam (search-input-file inputs "/lib/libpam.so.0")))
                (format #t "配置 Rex 动态加载器 ~a 和 PAM 库 ~a~%" loader pam)
                (invoke "patchelf" "--set-rpath"
                        (string-append (dirname loader) ":" (dirname pam)) rex)
                (invoke "patchelf" "--set-interpreter" loader rex))))
          (add-after 'patch-rex 'check
            (lambda* (#:key tests? #:allow-other-keys)
              (when tests?
                (format #t "验证 Rex 命令能否启动~%")
                (invoke (string-append #$output "/bin/rex") "version")))))))
    (native-inputs (list patchelf))
    (inputs (list glibc linux-pam))
    (supported-systems '("x86_64-linux" "aarch64-linux"))
    (home-page "https://www.superlogical.com/rex")
    (synopsis "Terminal multiplexer server and command-line tools")
    (description
     "Rex runs persistent terminal sessions that can be accessed locally or
remotely.  This package provides Superlogical's prebuilt Linux server, the
@command{rex} and @command{rex-open} commands, and the xterm-rex terminfo entry.")
    (license (license:nonfree "https://www.superlogical.com/rex"))))
