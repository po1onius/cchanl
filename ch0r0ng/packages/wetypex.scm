(define-module (ch0r0ng packages wetypex)
  #:use-module (guix build-system qt)
  #:use-module (guix gexp)
  #:use-module (guix git-download)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:use-module (guix profiles)
  #:use-module (guix utils)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages boost)
  #:use-module (gnu packages curl)
  #:use-module (gnu packages fcitx5)
  #:use-module (gnu packages fontutils)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages kde-frameworks)
  #:use-module (gnu packages kde-plasma)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages llvm)
  #:use-module (gnu packages nss)
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages pulseaudio)
  #:use-module (gnu packages python)
  #:use-module (gnu packages python-xyz)
  #:use-module (gnu packages qt)
  #:use-module (gnu packages rust)
  #:use-module (gnu packages textutils)
  #:use-module (gnu packages tls)
  #:use-module (gnu packages video)
  #:use-module (gnu packages virtualization)
  #:use-module (gnu packages web)
  #:use-module (gnu packages xdisorg))

(define libkqueue-source
  (origin
    (method git-fetch)
    (uri (git-reference
          (url "https://github.com/mheily/libkqueue")
          (commit "46a3e130f88b0b0742575dcb01d77e336538024b")))
    (file-name "libkqueue-46a3e13-checkout")
    (sha256
     (base32 "1ng7acvk2jzlf7jplc0y897j37n47j85wr9cylfrj72hdk666jvd"))))

(define wetypex-runtime
  (profile
    (content (packages->manifest
              (list coreutils util-linux bubblewrap fontconfig wl-clipboard
                    pipewire pulseaudio opencc ffmpeg python python-fonttools
                    python-pillow nss-certs)))
    (hooks (list ca-certificate-bundle))))

(define-public fcitx5-wetypex
  (package
    (name "fcitx5-wetypex")
    (version "3.0.2.689-1")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/panxuc/fcitx5-wetypex")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "0xl8ggpw15jn5mznh0qk58bn6qa1hkwl79d82im2gx4afz54zrcs"))))
    (build-system qt-build-system)
    (supported-systems '("x86_64-linux"))
    (arguments
     (list
      #:qtbase qtbase
      #:configure-flags
      #~(list "-DWETYPE_QT_VERSION=6" "-DWETYPE_LAYER_SHELL=ON"
              "-DCMAKE_DISABLE_FIND_PACKAGE_Fcitx5Qt5WidgetsAddons=ON"
              "-DFCITX_INSTALL_USE_FCITX_SYS_PATHS=OFF"
              "-DCMAKE_INSTALL_LIBDIR=lib" "-DWETYPE_BUNDLED_CURL=OFF"
              "-DFETCHCONTENT_FULLY_DISCONNECTED=ON"
              (string-append "-DFETCHCONTENT_SOURCE_DIR_KQUEUE=" #$libkqueue-source))
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'unpack 'configure-runtime
            (lambda _
              (format #t "正在配置 Guix 运行时和沙箱路径~%")
              (substitute* "nix/runtime.patch"
                (("@NIX_RUNTIME_PATH@") (string-append #$wetypex-runtime "/bin"))
                (("@NIX_PYTHON@") (string-append #$python "/bin/python3"))
                (("@NIX_BASH@") (string-append #$bash-minimal "/bin/bash"))
                (("@NIX_CA_BUNDLE@")
                 (string-append #$wetypex-runtime "/etc/ssl/certs/ca-certificates.crt"))
                (("@NIX_NSSWITCH@")
                 #$(plain-file "wetypex-nsswitch.conf" "hosts: files dns\n"))
                (("@NIX_TZDIR@") (string-append #$tzdata "/share/zoneinfo"))
                (("@NIX_LIBCXX@") (string-append #$libcxx "/lib/libc++.so.1"))
                (("@NIX_LIBCXXABI@") (string-append #$libcxx "/lib/libc++abi.so.1"))
                (("@NIX_OUT@") #$output)
                (("/nix/store") (%store-directory))
                (("通过 Nix 配置更新") "通过 Guix 更新"))
              (invoke "patch" "--no-backup-if-mismatch" "-p1" "-i" "nix/runtime.patch")
              (substitute* "scripts/voice_stream.py"
                (("^ +'--ro-bind', '/usr',.*") "")
                (("^ +'--ro-bind-try', '/lib64',.*") "")
                (("'--ro-bind-try', '/nix/store', '/nix/store'")
                 (format #f "'--ro-bind', '~a', '~a'"
                         (%store-directory) (%store-directory))))
              (substitute* "scripts/fcitx5-wetypex-update.sh.in"
                (("PACKAGE_UPDATES = True") "PACKAGE_UPDATES = False"))
              (substitute* "scripts/fcitx5-wetypex-syncd.sh.in"
                (("ctypes.util.find_library\\(\"crypto\"\\)")
                 (format #f "~s" (string-append #$openssl "/lib/libcrypto.so"))))
              (substitute* "scripts/wechat_emoticons.py"
                (("^vendor = " line)
                 (string-append "sys.path.insert(0, '" #$wetypex-runtime
                                "/lib/python"
                                #$(version-major+minor (package-version python))
                                "/site-packages')\n" line)))
              (substitute* "CMakeLists.txt"
                (("COMMAND \\$\\{WETYPE_CLANGXX\\}")
                 (string-append "COMMAND ${CMAKE_COMMAND} -E env "
                                "CPLUS_INCLUDE_PATH=$ENV{C_INCLUDE_PATH} "
                                "${WETYPE_CLANGXX}"))
                (("-stdlib=libc\\+\\+")
                 (string-append "-stdlib=libc++ -nostdinc++ -I" #$libcxx
                                "/include/c++/v1"
                                " -Wl,-rpath," #$curl "/lib -L" #$libcxx
                                "/lib -Wl,-rpath," #$libcxx "/lib")))))
          (replace 'check
            (lambda* (#:key tests? #:allow-other-keys)
              (when tests?
                (format #t "正在检查辅助脚本语法~%")
                (for-each (lambda (tool)
                            (invoke "bash" "-n" (string-append "fcitx5-wetypex-" tool)))
                          '("account" "ai" "backend" "setup" "voice"))
                (setenv "PYTHONPYCACHEPREFIX" (string-append (getcwd) "/pycache"))
                (apply invoke "python3" "-m" "py_compile"
                       (append (find-files "../source/scripts" "\\.py$")
                               (find-files "../source/tools" "\\.py$")
                               '("fcitx5-wetypex-sync" "fcitx5-wetypex-syncd"
                                 "fcitx5-wetypex-update"))))))
          (add-after 'qt-wrap 'check-installation
            (lambda* (#:key tests? #:allow-other-keys)
              (when tests?
                (format #t "正在检查输入法插件和 WebSocket 传输组件~%")
                (for-each (lambda (path)
                            (unless (file-exists? (string-append #$output path))
                              (error "缺少输入法组件" path)))
                          '("/lib/fcitx5/wetypex.so" "/lib/fcitx5/qt6/libwetypexconfig.so"
                            "/share/fcitx5/addon/wetypex.conf"
                            "/share/fcitx5/inputmethod/wetypex.conf"))
                (invoke "desktop-file-validate"
                        (string-append #$output
                                       "/share/applications/"
                                       "fcitx5-wetypex-settings.desktop"))
                (invoke (string-append #$output "/bin/fcitx5-wetypex-setup") "--help")
                (invoke "python3" "-c"
                        (string-append
                         "import json, subprocess, sys\n"
                         "raw = subprocess.check_output([sys.argv[1], 'network-info'])\n"
                         "d = json.loads(raw)\n"
                         "assert all(d[k] for k in ('utf8_json', 'ws', 'wss')), d")
                        (string-append #$output "/bin/fcitx5-wetypex-account"))))))))
    (native-inputs
     (list clang desktop-file-utils extra-cmake-modules pkg-config python rust))
    (inputs
     (list bash-minimal boost curl fcitx5 fcitx5-qt fontconfig json-c
           layer-shell-qt libcxx libime libxkbcommon qtdeclarative qtsvg
           qtwayland qtwebchannel qtwebengine wayland))
    (home-page "https://github.com/panxuc/fcitx5-wetypex")
    (synopsis "Fcitx 5 integration for the WeType input method")
    (description
     "WeTypeX provides an Fcitx 5 input method, a settings application and
a compatibility host for the macOS WeType engine.  The setup tool imports
the separately licensed engine and dictionaries into the user's data directory.")
    (license (list license:expat license:isc license:bsd-2 license:asl2.0))))
