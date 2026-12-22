(define-module (ch0r0ng packages rattle)
  #:use-module (ch0r0ng packages rattle crates)
  #:use-module (ch0r0ng packages rattle common)
  #:use-module (guix base16)
  #:use-module (guix build-system copy)
  #:use-module (guix build-system gnu)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:use-module (guix utils))

(define %rattle-rust
  (let ((rust (rattle-rust-toolchain #:targets '("x86_64-unknown-linux-musl"))))
    (package
      (inherit rust)
      (name "rattle-rust-static-musl")
      (arguments
       (substitute-keyword-arguments (package-arguments rust)
         ((#:phases phases)
          #~(modify-phases #$phases
              (add-after 'install 'keep-static-musl
                (lambda _
                  (let ((dir (string-append #$output
                              "/lib/rustlib/x86_64-unknown-linux-musl/lib")))
                    (unless (pair? (find-files dir "^libstd-.*[.]rlib$"))
                      (error "缺少 musl 静态标准库"))
                    (format #t "为 Rattle 自举仅保留 musl 静态标准库~%")
                    (for-each delete-file (find-files dir "^libstd-.*[.]so$"))))))))))))

(define %rattle-compiler
  (package
    (name "rattle-compiler")
    (version %rattle-version)
    (source %rattle-source)
    (build-system gnu-build-system)
    (supported-systems '("x86_64-linux"))
    (native-inputs
     (cons (list "rust" %rattle-rust) (crate-inputs %rattle-crates)))
    (arguments
     (list
      #:strip-binaries? #f
      #:phases
      #~(modify-phases %standard-phases
          (delete 'bootstrap)
          (replace 'configure #$%configure-offline-cargo)
          (replace 'build
            (lambda _
              (invoke "rustc" "--version")
              (invoke "cargo" "--version")
              (setenv "OMP_THREAD_LIMIT" (number->string (parallel-job-count)))
              (format #t "从 AnTT 开始自举，最后逐字节比对第 4 和第 5 阶段~%")
              (invoke "bash" "rattle/bootstrap.sh")))
          (replace 'check
            (lambda* (#:key tests? #:allow-other-keys)
              (when tests?
                (invoke "cmp" "rattle/build/rattle" "rattle/build/stage5/rattle"))))
          (replace 'install
            (lambda _
              (install-file "rattle/build/rattle" (string-append #$output "/bin")))))))
    (home-page "https://github.com/anthropics/rattle")
    (synopsis "Self-hosted Rattle compiler bootstrapped from AnTT")
    (description
     "Rattle is a dependently typed systems programming language.  This build
bootstraps its compiler from the AnTT proof assistant and compares two
successive optimized builds.")
    (license license:asl2.0)))

(define %rattle-notices
  (package
    (inherit %rattle-compiler)
    (name "rattle-notices")
    (native-inputs
     (append (package-native-inputs %rattle-compiler)
             (crate-inputs %rust-library-crates)))
    (arguments
     (substitute-keyword-arguments (package-arguments %rattle-compiler)
       ((#:phases phases)
        #~(modify-phases #$phases
            (replace 'build
              (lambda _
                (format #t "从离线依赖和工具链收集静态链接组件的许可~%")
                (for-each
                 (lambda (crate)
                   (apply (lambda (name version hash)
                            (rename-file (string-append "vendor/" hash)
                                         (string-append "vendor/" name "-" version)))
                          crate))
                 '#$(append %rattle-crates %rust-library-crates))
                (substitute* "rattle/bootstrap/notices.sh"
                  (("^copy .*COPYRIGHT-library.html .*" line)
                   (string-append "mkdir -p \"$work/notices/toolchain/licenses\"\n"
                                  line))
                  (("^  manifest=.*cargo metadata.*")
                   "  manifest=$rattle/../vendor/$1-$2/Cargo.toml\n")
                  (("^    grep -o .*Cargo.toml.*") ""))
                (invoke "bash" "rattle/bootstrap/notices.sh")))
            (replace 'check
              (lambda _
                (invoke "test" "-s" "rattle/build/notices/README.md")))
            (replace 'install
              (lambda _
                (copy-recursively "rattle/build/notices"
                                  (string-append #$output "/share/doc/rattle/notices"))))))))
    (synopsis "License notices for Rattle and its statically linked dependencies")))

(define-public rattle
  (package
    (inherit %rattle-compiler)
    (name "rattle")
    (native-inputs (list %rattle-compiler %rattle-notices))
    (arguments
     (list
      #:strip-binaries? #f
      #:phases
      #~(modify-phases %standard-phases
          (delete 'bootstrap)
          (delete 'configure)
          (replace 'unpack
            (lambda* (#:key source #:allow-other-keys)
              (if (file-is-directory? source)
                  ((assoc-ref %standard-phases 'unpack) #:source source)
                  (begin
                    (format #t "提取标准库、构建脚本、文档、示例和许可~%")
                    (invoke "tar" "xf" source "--strip-components=1"
                            "--wildcards" "--no-wildcards-match-slash"
                            "*/LICENSE" "*/NOTICE" "*/rattle/library"
                            "*/rattle/bootstrap/steps.sh" "*/rattle/bazel/rust.bzl"
                            "*/rattle/docs" "*/rattle/tests/first_programs/bank")))))
          (replace 'build
            (lambda _
              (with-directory-excursion "rattle"
                (invoke "bash" #$(local-file "rattle/library.sh")
                        (string-append #$output "/lib/rattle")
                        (number->string (min 8 (parallel-job-count)))))))
          (delete 'check)
          (replace 'install
            (lambda* (#:key inputs #:allow-other-keys)
              (let ((doc (string-append #$output "/share/doc/rattle")))
                (format #t "安装 Rattle 编译器、文档、示例和许可~%")
                (install-file (search-input-file inputs "/bin/rattle")
                              (string-append #$output "/bin"))
                (copy-recursively "rattle/docs" doc)
                (copy-recursively "rattle/tests/first_programs/bank"
                                  (string-append doc "/bank"))
                (copy-recursively (search-input-directory inputs
                                                          "/share/doc/rattle/notices")
                                  (string-append doc "/notices"))
                (install-file "NOTICE" doc))))
          (add-after 'install 'check
            (lambda* (#:key tests? #:allow-other-keys)
              (when tests?
                (mkdir "check")
                (with-directory-excursion "check"
                  (invoke "bash" #$(local-file "rattle/check.sh")
                          #$output (number->string (min 8 (parallel-job-count)))))))))))
    (synopsis "Rattle systems programming language and standard library")
    (description
     "Rattle is a Rust-like language with dependent types and contracts written
in the AnTT proof assistant.  This research preview includes the self-hosted
compiler and the standard library for unproved builds on x86-64 Linux with
AVX2.  It is intended for experimentation with trusted code.")))

(define %rattle-compiler-bin
  (package
    (name "rattle-compiler-bin")
    (version "2026.12.22")
    (source
     (origin
       (method url-fetch)
       (uri (string-append "https://github.com/po1onius/rattle-release/"
                           "releases/download/v" version "/rattle-linux-x86-64-v3"))
       (file-name (string-append name "-" version "-x86-64-v3"))
       (sha256
        (base16-string->bytevector
         "d1f3a4fe775e090cf5aea9930d5a35e694679372661772f3e90e0321d9f6937f"))))
    (build-system copy-build-system)
    (supported-systems '("x86_64-linux"))
    (native-inputs
     (list
      (list "notices"
            (origin
              (method url-fetch)
              (uri (string-append "https://codeload.github.com/po1onius/"
                                  "rattle-release/tar.gz/refs/tags/v" version))
              (file-name (string-append "rattle-release-" version ".tar.gz"))
              (sha256
               (base32 "01pi9kdlw29icacd59n81r6prqh9drf6i7yh3mxbn0xcvnxrz983"))))))
    (arguments
     (list
      #:strip-binaries? #f
      #:install-plan #~'(("rattle" "bin/")
                         ("notices" "share/doc/rattle/notices"))
      #:phases
      #~(modify-phases %standard-phases
          (replace 'unpack
            (lambda* (#:key source inputs #:allow-other-keys)
              (format #t "准备预编译的 Rattle 和同版本的许可声明~%")
              (invoke "install" "-m755" source "rattle")
              (mkdir "notices")
              (invoke "tar" "xf" (assoc-ref inputs "notices")
                      "--strip-components=1" "-C" "notices"))))))
    (home-page "https://github.com/po1onius/rattle-release")
    (synopsis "Prebuilt Rattle compiler for x86-64-v3 Linux")
    (description
     "This package provides the unofficial Rattle compiler executable and
license notices distributed by po1onius.")
    (license license:asl2.0)))

(define-public rattle-bin
  (package
    (inherit rattle)
    (name "rattle-bin")
    (version (package-version %rattle-compiler-bin))
    (native-inputs (list %rattle-compiler-bin))
    (home-page (package-home-page %rattle-compiler-bin))
    (synopsis "Prebuilt Rattle compiler with a source-built standard library")
    (description
     "This package uses the unofficial compiler from po1onius/rattle-release
to build the Rattle standard library from source for unproved builds.  It
requires an x86-64-v3 processor and is intended for use with trusted code.")))
