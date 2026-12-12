(define-module (ch0r0ng services flclash)
  #:use-module (ch0r0ng packages flclash)
  #:use-module (gnu services)
  #:use-module (gnu services configuration)
  #:use-module (gnu services linux)
  #:use-module (gnu services shepherd)
  #:use-module (guix gexp)
  #:export (flclash-configuration
            flclash-configuration?
            flclash-service-type))

(define-configuration/no-serialization flclash-configuration
  (user
   string
   "Desktop account allowed to start the privileged FlClash core.")
  (package
   (file-like flclash-bin)
   "FlClash package used by both the helper and the desktop client.")
  (auto-start?
   (boolean #t)
   "Whether to start the helper at boot."))

(define (flclash-shepherd-services config)
  (let ((user (flclash-configuration-user config))
        (package (flclash-configuration-package config)))
    (list
     (shepherd-service
      (provision '(flclash-helper))
      (requirement '(user-processes))
      (documentation "Run the FlClash TUN helper for one desktop account.")
      (auto-start? (flclash-configuration-auto-start? config))
      (respawn? #t)
      (start
       #~(lambda _
           (let* ((account (getpwnam #$user))
                  (uid (passwd:uid account))
                  (gid (passwd:gid account)))
             (when (or (zero? uid) (zero? gid))
               (error "FlClash 需要 UID 和主组 GID 均非零的桌面用户" #$user))
             (for-each
              (lambda (directory)
                (mkdir-p directory)
                (let ((st (lstat directory)))
                  (unless (and (eq? 'directory (stat:type st))
                               (zero? (stat:uid st))
                               (zero? (logand #o022 (stat:mode st))))
                    (error "FlClash 运行目录的所有者或权限不安全" directory)))
                (chown directory 0 gid)
                (chmod directory #o750))
              '("/run/flclash" "/run/flclash/client"))
             (call-with-output-file "/run/flclash/client/owner"
               (lambda (port)
                 (format port "~a:~a~%" uid #$package)))
             (chown "/run/flclash/client/owner" 0 gid)
             (chmod "/run/flclash/client/owner" #o640)
             (format #t "启动 FlClash 权限助手，用户 ~a，UID ~a，GID ~a~%"
                     #$user uid gid)
             ((make-forkexec-constructor
               (list #$(file-append package
                                    "/libexec/flclash/FlClashHelperService"))
               #:user "root"
               #:group gid
               #:directory "/run/flclash"
               #:log-file "/var/log/flclash-helper.log"
               #:environment-variables
               (list (format #f "FLCLASH_HELPER_OWNER_UID=~a" uid)
                     (format #f "FLCLASH_HELPER_OWNER_GID=~a" gid)
                     "PATH=/run/current-system/profile/sbin:/run/current-system/profile/bin"))))))
      (stop
       #~(lambda (process)
           (format #t "停止 FlClash 权限助手和受管内核~%")
           ((make-kill-destructor) process)
           (for-each (lambda (file)
                       (when (file-exists? file)
                         (delete-file file)))
                     '("/run/flclash/helper.sock" "/run/flclash/client/owner"))
           (rmdir "/run/flclash/client")
           #f))))))

(define flclash-service-type
  (service-type
   (name 'flclash)
   (extensions
    (list (service-extension shepherd-root-service-type
                             flclash-shepherd-services)
          (service-extension kernel-module-loader-service-type
                             (const '("tun")))
          (service-extension profile-service-type
                             (compose list flclash-configuration-package))))
   (description
    "Install FlClash and run its privileged helper for one trusted user.
The client controls the core and TUN mode through a local socket.")))
