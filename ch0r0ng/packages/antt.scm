(define-module (ch0r0ng packages antt)
  #:use-module (ch0r0ng packages rattle common)
  #:use-module (ch0r0ng packages rattle crates)
  #:use-module (guix build-system gnu)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages))

(define-public antt
  (package
    (name "antt")
    (version %rattle-version)
    (source %rattle-source)
    (build-system gnu-build-system)
    (supported-systems '("x86_64-linux"))
    (native-inputs
     (cons (list "rust-toolchain" (rattle-rust-toolchain))
           (crate-inputs %rattle-crates)))
    (arguments
     (list
      #:phases
      #~(modify-phases %standard-phases
          (delete 'bootstrap)
          (replace 'configure #$%configure-offline-cargo)
          (replace 'build
            (lambda _
              (format #t "按 AnTT 工作区的发布配置编译命令行、语言服务器和复核工具~%")
              (with-directory-excursion "antt"
                (invoke "cargo" "build" "--frozen" "--release"
                        "-p" "antt" "-p" "antt-core"))))
          (replace 'check
            (lambda* (#:key tests? #:allow-other-keys)
              (when tests?
                (format #t "运行上游 AnTT 语言服务器测试~%")
                (with-directory-excursion "antt"
                  (invoke "cargo" "test" "--frozen" "-p" "antt-lsp" "--lib")))))
          (replace 'install
            (lambda* (#:key inputs #:allow-other-keys)
              (define data (string-append #$output "/share/antt"))
              (define doc (string-append #$output "/share/doc/antt"))
              (define (install-notices from to)
                (with-directory-excursion from
                  (for-each
                   (lambda (file)
                     (install-file file (string-append to "/" (dirname file))))
                   (find-files "." "^((UN)?LICEN[CS]E|NOTICE|COPYRIGHT|COPYING)"))))
              (format #t "安装 AnTT、标准库、编辑器语法和文档~%")
              (with-directory-excursion "antt"
                (for-each
                 (lambda (program)
                   (install-file (string-append "target/release/" program)
                                 (string-append #$output "/bin")))
                 '("antt" "antt-core"))
                (for-each
                 (lambda (dir)
                   (copy-recursively
                    dir (string-append data "/" dir)
                    #:follow-symlinks? #t
                    #:select? (lambda (file stat)
                                (not (member (basename file)
                                             '("regen.sh" ".gitignore"))))))
                 '("lib" "port" "editors"))
                (copy-recursively "docs" (string-append doc "/docs"))
                (for-each (lambda (file) (install-file file doc))
                          '("README.md" "NOTICE.md" "LICENSE"))
                (install-notices "third_party" (string-append doc "/third_party")))
              (format #t "收集 Rust 标准库及 Cargo 依赖的许可文件~%")
              (let ((rust (search-input-directory inputs "/share/doc/rust")))
                (install-file (string-append rust "/COPYRIGHT-library.html") doc)
                (copy-recursively (string-append rust "/licenses")
                                  (string-append doc "/licenses")))
              (for-each
               (lambda (crate)
                 (install-notices (string-append "vendor/" (caddr crate))
                                  (string-append doc "/crates/" (car crate)
                                                 "-" (cadr crate))))
               '#$%rattle-crates)))
          (add-after 'install 'check-installed-tools
            (lambda* (#:key tests? #:allow-other-keys)
              (when tests?
                (format #t "检查已安装的标准库，并用 antt-core 复核自然数加法交换律~%")
                (setenv "ANTT_CACHE_DIR" (string-append (getcwd) "/check-cache"))
                (invoke (string-append #$output "/bin/antt") "check"
                        (string-append #$output "/share/antt/lib"))
                (invoke (string-append #$output "/bin/antt-core")
                        "--show" "std.Nat.add_comm" (getenv "ANTT_CACHE_DIR"))))))))
    (home-page "https://github.com/anthropics/rattle/tree/main/antt")
    (synopsis "Proof assistant for Cartesian cubical type theory")
    (description
     "AnTT is a proof assistant with a dependently typed language and a
parallel checker.  This package provides the @command{antt} command with its
language server, the @command{antt-core} proof checker, the standard library
and editor grammars.")
    (license license:asl2.0)))
