(define-module (ch0r0ng packages flclash)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages bootstrap)
  #:use-module (gnu packages compression)
  #:use-module (gnu packages elf)
  #:use-module (gnu packages fontutils)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages gcc)
  #:use-module (gnu packages gl)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages gnome)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages kde-frameworks)
  #:use-module (gnu packages xorg)
  #:use-module (guix build-system copy)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages))

(define %flclash-libraries
  (list at-spi2-core cairo fontconfig gdk-pixbuf glib glibc gtk+ harfbuzz
        libepoxy libsecret libx11 pango wayland zlib))

(define-public flclash-bin
  (package
    (name "flclash-bin")
    (version "0.9.5")
    (source
     (let-system system
       (define (deb arch hash)
         (origin
           (method url-fetch)
           (uri (string-append
                 "https://github.com/concord-net/FlClash/releases/download/v"
                 version "/FlClash-" version "-linux-" arch ".deb"))
           (sha256 (base32 hash))))
       (cond
        ((string=? system "x86_64-linux")
         (deb "amd64" "1n7z4drh20y5pq83svxnnsxraih69m4s6gvpkqclshyk2a7fw3rn"))
        ((string=? system "aarch64-linux")
         (deb "arm64" "03xkqdnn8qgyshxaskmqs2sxqx4rdsafpqccxpxl838mbpc87pfv"))
        (else (error "FlClash 不支持此系统" system)))))
    (build-system copy-build-system)
    (arguments
     (list
      #:strip-binaries? #f
      #:install-plan
      #~'(("opt/FlClash" "libexec/flclash" #:exclude ("lib/libdartjni.so"))
          ("usr/share/icons" "share/icons")
          ("usr/share/applications/FlClash.desktop"
           "share/applications/com.follow.clash.desktop"))
      #:phases
      #~(modify-phases %standard-phases
          (replace 'unpack
            (lambda* (#:key source #:allow-other-keys)
              (format #t "正在解包 FlClash 发行文件 ~a~%" source)
              (invoke "ar" "x" source "data.tar.xz")
              (invoke "tar" "xf" "data.tar.xz")))
          (add-after 'install 'patch-elf
            (lambda _
              (let* ((app (string-append #$output "/libexec/flclash"))
                     (lib (string-append app "/lib"))
                     (loader #$(file-append glibc (glibc-dynamic-linker)))
                     (runpath
                      (string-join
                       (cons lib
                             (map (lambda (input) (string-append input "/lib"))
                                  (list #$gcc:lib #$@%flclash-libraries)))
                       ":")))
                (format #t "设置 FlClash 动态加载器 ~a~%" loader)
                (invoke "patchelf" "--set-interpreter" loader
                        "--set-rpath" runpath (string-append app "/FlClash"))
                (invoke "patchelf" "--set-interpreter" loader
                        "--set-rpath" (string-append #$glibc "/lib:" #$gcc:lib "/lib")
                        (string-append app "/FlClashHelperService"))
                (for-each
                 (lambda (file)
                   (unless (string=? (basename file) "libapp.so")
                     (format #t "修正共享库搜索路径 ~a~%" file)
                     (invoke "patchelf" "--set-rpath" runpath file)))
                 (find-files lib "\\.so$")))))
          (add-after 'patch-elf 'detect-shepherd-helper
            (lambda _
              (let ((snapshot (string-append #$output "/libexec/flclash/lib/libapp.so"))
                    (original "/run/systemd/system")
                    (directory "/run/flclash/client"))
                (format #t "将 FlClash 的助手检测目录改为 ~a~%" directory)
                (unless (= (string-length original) (string-length directory))
                  (error "助手检测路径长度不一致"))
                (invoke "grep" "-aFq" original snapshot)
                (invoke "sed" "-i" (string-append "s|" original "|" directory "|g")
                        snapshot)
                (invoke "grep" "-aFq" directory snapshot))))
          (add-after 'detect-shepherd-helper 'install-launcher
            (lambda _
              (let* ((bin (string-append #$output "/bin"))
                     (command (string-append bin "/flclash"))
                     (tools (string-append #$output "/libexec/flclash/bin"))
                     (mime (string-append tools "/xdg-mime"))
                     (bash #$(file-append bash-minimal "/bin/bash"))
                     (desktop
                      (string-append #$output
                                     "/share/applications/com.follow.clash.desktop")))
                (format #t "安装支持 Shepherd 权限助手的启动器 ~a~%" command)
                (mkdir-p bin)
                (mkdir-p tools)
                (call-with-output-file mime
                  (lambda (port)
                    (format port "#!~a
if [[ $1 == default && $2 == flclash-url-handler.desktop ]]; then
  echo 'FlClash 通过 Guix 桌面入口注册协议链接' >&2
  shift 2
  set -- default com.follow.clash.desktop \"$@\"
fi
exec ~a/bin/xdg-mime \"$@\"
"                           bash #$xdg-utils)))
                (chmod mime #o755)
                (call-with-output-file command
                  (lambda (port)
                    (format port "#!~a
owner=/run/flclash/client/owner
if [[ -S /run/flclash/helper.sock && -r $owner && $(<\"$owner\") == \"$UID:~a\" ]]; then
  unset APPIMAGE
  export PATH=~a:$PATH
  echo 'FlClash 正在使用系统权限助手' >&2
else
  export APPIMAGE=~a
  echo 'FlClash 使用普通用户模式，未检测到与当前用户和版本匹配的权限助手' >&2
fi
exec ~a/libexec/flclash/FlClash \"$@\"
"                           bash #$output tools command #$output)))
                (chmod command #o755)
                (wrap-program command
                  #:sh bash
                  `("PATH" suffix
                    (,#$(file-append coreutils-minimal "/bin")
                     ,(string-append #$glib:bin "/bin")
                     ,#$(file-append kconfig "/bin")
                     ,#$(file-append dbus "/bin")
                     ,#$(file-append xdg-utils "/bin")))
                  `("XDG_DATA_DIRS" prefix
                    (,(string-append #$output "/share")
                     ,#$(file-append gtk+ "/share")
                     ,#$(file-append gsettings-desktop-schemas "/share"))))
                (symlink "flclash" (string-append bin "/FlClash"))
                (substitute* desktop
                  (("^Exec=.*") (string-append "Exec=" command " %U\n"))))))
          (add-after 'patch-dot-desktop-files 'check
            (lambda* (#:key tests? #:allow-other-keys)
              (when tests?
                (format #t "检查桌面入口、动态加载器和内核文件~%")
                (let ((core (canonicalize-path "opt/FlClash/FlClashCore")))
                  (with-directory-excursion #$output
                    (invoke "desktop-file-validate"
                            "share/applications/com.follow.clash.desktop")
                    (invoke "test" "-x" "bin/flclash")
                    (invoke "test" "-x" "libexec/flclash/FlClashCore")
                    (invoke "test" "-x" "libexec/flclash/FlClashHelperService")
                    (invoke "cmp" core "libexec/flclash/FlClashCore")
                    (invoke #$(file-append glibc (glibc-dynamic-linker))
                            "--list" "libexec/flclash/FlClashHelperService")
                    (invoke #$(file-append glibc (glibc-dynamic-linker))
                            "--list" "libexec/flclash/FlClash")))))))))
    (native-inputs (list desktop-file-utils patchelf))
    (inputs
     (cons `("gcc:lib" ,gcc "lib")
           (map (lambda (pkg) (list (package-name pkg) pkg))
                (append (list bash-minimal coreutils-minimal dbus
                              gsettings-desktop-schemas kconfig xdg-utils)
                        %flclash-libraries))))
    (supported-systems '("x86_64-linux" "aarch64-linux"))
    (home-page "https://github.com/concord-net/FlClash")
    (synopsis "Flutter desktop client for Clash Meta (prebuilt binary)")
    (description
     "FlClash manages proxy profiles, proxy groups and routing rules through
a Flutter desktop interface.  This package includes the upstream Linux client
and its bundled Clash Meta core.")
    (license license:gpl3)))
