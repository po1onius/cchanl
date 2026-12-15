;;; Shepherd integration for Clash Verge Rev's privileged IPC service.
(define-module (ch0r0ng services clash-verge)
  #:use-module (guix gexp)
  #:use-module (gnu packages base)
  #:use-module (gnu packages linux)
  #:use-module (gnu services)
  #:use-module (gnu services base)
  #:use-module (gnu services configuration)
  #:use-module (gnu services linux)
  #:use-module (gnu services shepherd)
  #:use-module (gnu services sysctl)
  #:use-module (gnu system accounts)
  #:use-module (gnu system shadow)
  #:use-module (ch0r0ng packages clash-verge)
  #:export (clash-verge-configuration
            clash-verge-configuration?
            clash-verge-service-type))

(define-configuration/no-serialization clash-verge-configuration
  (package
   (file-like clash-verge-rev-bin)
   "Clash Verge Rev package to run.")
  (group
   (string "clash-verge")
   "System group allowed to access the Clash Verge service socket.")
  (install-gui?
   (boolean #t)
   "Whether to install the GUI package in the system profile.")
  (auto-start?
   (boolean #t)
   "Whether Shepherd starts the service automatically.")
  (tun-mode?
   (boolean #f)
   "Whether to load the tun module and configure reverse path filtering."))

(define (clash-verge-accounts config)
  (list (user-group
         (name (clash-verge-configuration-group config))
         (system? #t))))

(define (clash-verge-shepherd config)
  (let ((package (clash-verge-configuration-package config))
        (group (clash-verge-configuration-group config)))
    (list
     (shepherd-service
      (documentation "Run the Clash Verge IPC service and its approved Mihomo cores.")
      (provision '(clash-verge))
      (requirement '(user-processes networking root-file-system))
      (auto-start? (clash-verge-configuration-auto-start? config))
      (respawn? #t)
      (start
       #~(lambda _
           (define (prepare-directory path gid mode)
             (unless (file-exists? path)
               (mkdir path #o700))
             (let ((st (lstat path)))
               (unless (and (eq? 'directory (stat:type st))
                            (zero? (stat:uid st))
                            (zero? (logand #o022 (stat:mode st))))
                 (error "Clash Verge 目录类型、所有者或权限不安全" path)))
             (chown path 0 gid)
             (chmod path mode))
           (define state "/var/lib/clash-verge-service")
           (define cores (string-append state "/cores"))
           (define runtime "/run/clash-verge")
           (define service-dir (string-append runtime "/service"))
           (define users-dir (string-append service-dir "/users"))
           (define (prepare-owner-directory name)
             (let ((account (false-if-exception (getpwnam name))))
               (if account
                   (let ((path (string-append users-dir "/"
                                              (number->string (passwd:uid account)))))
                     (unless (file-exists? path)
                       (mkdir path #o700)
                       (format #t "已为 ~a 创建 Clash Verge 内核通信目录 ~a~%" name path)))
                   (format (current-error-port)
                           "未找到 Clash Verge 组成员 ~a 的账户，跳过目录准备~%" name))))
           (define (install-core name)
             (let* ((source (string-append #$package "/bin/" name))
                    (target (string-append cores "/" name))
                    (staged (string-append target ".next"))
                    (cmp #$(file-append diffutils "/bin/cmp")))
               (if (and (file-exists? target)
                        (eq? 'regular (stat:type (lstat target)))
                        (zero? (system* cmp "-s" source target)))
                   (format #t "已核对 Clash Verge 内核 ~a~%" name)
                   (begin
                     (format #t "从 ~a 部署受管内核 ~a~%" source target)
                     (when (file-exists? staged)
                       (delete-file staged))
                     (copy-file source staged)
                     (chown staged 0 0)
                     (chmod staged #o550)
                     (invoke cmp source staged)
                     (rename-file staged target)))
               (chown target 0 0)
               (chmod target #o550)
               (let ((mtime (stat:mtime (stat source))))
                 (utime target mtime mtime))))
           (let ((group (getgrnam #$group)))
             (prepare-directory runtime (group:gid group) #o750)
             (prepare-directory service-dir 0 #o755)
             (prepare-directory users-dir 0 #o755)
             (for-each prepare-owner-directory (group:mem group)))
           (prepare-directory state 0 #o700)
           (prepare-directory cores 0 #o700)
           (prepare-directory "/var/log/clash-verge-service" 0 #o700)
           (for-each install-core '("verge-mihomo" "verge-mihomo-alpha"))
           (format #t "启动 Clash Verge 权限服务，允许访问的用户组为 ~a~%" #$group)
           ((make-forkexec-constructor
             (list #$(file-append package "/bin/clash-verge-service"))
             #:user "root"
             #:group "root"
             #:directory state
             #:log-file "/var/log/clash-verge-service/daemon.log"
             #:environment-variables
             (list (string-append "PATH=" #$procps "/bin:"
                                  "/run/current-system/profile/sbin:"
                                  "/run/current-system/profile/bin")
                   "RUST_LOG=info")))))
      (stop #~(make-kill-destructor))))))

(define (clash-verge-sysctl-settings config)
  (if (clash-verge-configuration-tun-mode? config)
      ;; Match NixOS's loose reverse path filtering for policy-routed TUN
      ;; traffic.  Set both existing and newly-created interfaces.
      '(("net.ipv4.conf.all.rp_filter" . "2")
        ("net.ipv4.conf.default.rp_filter" . "2"))
      '()))

(define clash-verge-service-type
  (service-type
   (name 'clash-verge)
   (extensions
    (list
     (service-extension account-service-type clash-verge-accounts)
     (service-extension shepherd-root-service-type clash-verge-shepherd)
     (service-extension sysctl-service-type clash-verge-sysctl-settings)
     ;; Clash Verge's TUN mode needs this module.  Only load it when the
     ;; corresponding service option is enabled.
     (service-extension kernel-module-loader-service-type
                        (lambda (config)
                          (if (clash-verge-configuration-tun-mode? config)
                              '("tun")
                              '())))
     (service-extension profile-service-type
                        (lambda (config)
                          (if (clash-verge-configuration-install-gui? config)
                              (list (clash-verge-configuration-package config))
                              '())))))
   (default-value (clash-verge-configuration))
   (description
    "Run Clash Verge Rev's bundled IPC service under Shepherd.  The service
socket is restricted to the configured group; add desktop users that need GUI
control to that group.  The upstream systemd installer is not used.")))
