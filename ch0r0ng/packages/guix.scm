(define-module (ch0r0ng packages guix)
  #:use-module ((ch0r0ng packages rattle) #:select (rattle-bin))
  #:use-module ((gnu packages backup) #:select (disarchive))
  #:use-module ((gnu packages bdw-gc) #:select (libgc))
  #:use-module (gnu packages compression)
  #:use-module (gnu packages containers)
  #:use-module ((gnu packages curl) #:select (curl))
  #:use-module (gnu packages gnupg)
  #:use-module ((gnu packages guile) #:select (guile-3.0-latest))
  #:use-module ((gnu packages linux) #:select (nftables))
  #:use-module ((gnu packages nss) #:select (nss-certs))
  #:use-module (gnu packages package-management)
  #:use-module (gnu packages python)
  #:use-module (gnu packages sqlite)
  #:use-module ((gnu packages version-control) #:select (libgit2))
  #:use-module (guix build-system gnu)
  #:use-module (guix build-system trivial)
  #:use-module (guix gexp)
  #:use-module (guix git-download)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages))

(define-public guix-daemon-rattle
  (let ((commit "b617d112b3782f3cd685a877150d531f41f7e864"))
    (package
      (name "guix-daemon-rattle")
      (version (git-version "1.5.0" "2" commit))
      (home-page "https://github.com/po1onius/guix-daemon-rt")
      (source
       (origin
         (method git-fetch)
         (uri (git-reference (url home-page) (commit commit)))
         (file-name (git-file-name name version))
         (sha256
          (base32 "1y0kxwglg7cmwnibs1h2g3fcpg6qmkaffrrxh5mw9asmnjpdgcnn"))))
      (build-system gnu-build-system)
      (supported-systems '("x86_64-linux"))
      (native-inputs (list rattle-bin python lzip zstd))
      (inputs
       (modify-inputs `(("zstd:lib" ,zstd "lib"))
         (prepend guix libgcrypt libgpg-error sqlite zlib bzip2 slirp4netns
                  nftables curl xz libgit2 guile-3.0-latest libgc disarchive)))
      (arguments
       (list
        #:strip-binaries? #f
        #:phases
        #~(modify-phases %standard-phases
            (delete 'bootstrap)
            (replace 'configure
              (lambda* (#:key inputs #:allow-other-keys)
                (setenv "RATTLE_BUILD" (string-append (getcwd) "/build"))
                (setenv "RATTLE_SOURCE" #$(package-source rattle-bin))
                (setenv "RATTLE_THREADS"
                        (number->string (min 10 (parallel-job-count))))
                (setenv "CC" "gcc")
                (let ((headers (search-input-directory inputs
                                                       "/include/guile/3.0"))
                      (certs #$(file-append nss-certs "/etc/ssl/certs")))
                  (format #t "内置下载使用 Guile 头文件目录 ~a 和 CA 证书目录 ~a~%"
                          headers certs)
                  (setenv "CPPFLAGS"
                          (string-append "-I" headers
                                         " -DHAVE_BZLIB_H -DHAVE_LIBNFTABLES"
                                         " -DGUIX_CA_DIRECTORY=\"" certs "\"")))
                (setenv "LIBS"
                        (string-append "-lsqlite3 -lgcrypt -lz -lbz2 -lnftables"
                                       " -lcurl -llzma -lzstd -lgit2 -lguile-3.0"))
                (setenv "GUIX_VERSION" #$(string-append version "-rattle"))
                (setenv "GUIX_BIN"
                        (dirname (search-input-file inputs "/bin/guix")))
                (setenv "SLIRP4NETNS"
                        (search-input-file inputs "/bin/slirp4netns"))))
            (replace 'build
              (lambda _
                (format #t "使用 ~a 和 ~a 个线程验证标准库和 Guix 守护进程~%"
                        (which "rattle") (getenv "RATTLE_THREADS"))
                (invoke "bash" "verify.sh" "library")
                (invoke "bash" "verify.sh" "release")))
            (replace 'install
              (lambda _
                (install-file "build/guix-daemon" (string-append #$output "/bin"))
                (install-file "build/guix-daemon.axioms"
                              (string-append #$output "/share/guix"))))
            (delete 'check)
            (add-after 'install 'check
              (lambda* (#:key tests? #:allow-other-keys)
                (when tests?
                  (format #t "使用独立的临时存储测试已安装的守护进程~%")
                  (invoke "python3" "tests.py"
                          (string-append #$output "/bin/guix-daemon") "-v")))))))
      (synopsis "Experimental Guix build daemon written in Rattle")
      (description
       "This implementation of the Guix store protocol for x86-64-v3 Linux
handles fixed-output downloads, substitutes, archive signatures and garbage
collection internally.  It uses the Guix client for build offloading and
local network discovery.  The package includes the list of foreign assumptions
checked during the build.")
      (license license:gpl3+))))

(define %rattle-daemon-files
  (file-union
   "guix-rattle-files"
   `(("bin/guix-daemon" ,(file-append guix-daemon-rattle "/bin/guix-daemon"))
     ("share/guix/guix-daemon.axioms"
      ,(file-append guix-daemon-rattle "/share/guix/guix-daemon.axioms")))))

(define-public guix-with-rattle
  (package
    (inherit guix)
    (name "guix-with-rattle")
    (source #f)
    (replacement #f)
    (supported-systems (package-supported-systems guix-daemon-rattle))
    (outputs '("out"))
    (build-system trivial-build-system)
    (native-inputs '())
    (inputs (list guix guix-daemon-rattle))
    (arguments
     (list
      #:modules '((guix build union))
      #:builder
      #~(begin
          (use-modules (guix build union))
          (define (check-link directory path)
            (unless (string=? (canonicalize-path (string-append #$output path))
                              (canonicalize-path (string-append directory path)))
              (error "组合包文件来源错误" path directory)))
          (format #t "组合标准 Guix 客户端与 Rattle 守护进程~%")
          (union-build #$output (list #$%rattle-daemon-files #$guix)
                       #:resolve-collision car)
          (check-link #$guix "/bin/guix")
          (check-link #$guix-daemon-rattle "/bin/guix-daemon")
          (check-link #$guix-daemon-rattle "/share/guix/guix-daemon.axioms"))))
    (synopsis "Guix client with the experimental Rattle build daemon")
    (description
     "This package combines the standard Guix client and its support files
with the Rattle implementation of guix-daemon for x86-64-v3 Linux.  It can
be selected in the Guix System service configuration.")))
