#!/bin/bash
set -eu

emit_list() {
  local hashes="$1" name="$2"
  printf '(define %s\n  (map (lambda (entry) (apply crate-input entry))\n' "$name"
  printf "       '(\n"
  awk 'NF == 3 {printf "         (\"%s\" \"%s\" \"%s\")\n", $1, $2, $3}' "$hashes"
  printf '         )))\n'
}

cat <<'SCM'
(define-module (ch0r0ng packages niri-git-crates)
  #:use-module (guix base32)
  #:use-module (guix build-system cargo)
  #:use-module (guix download)
  #:use-module (guix packages)
  #:export (%niri-git-crate-inputs
            %smithay-git-crate-inputs))

(define %guix-crates (resolve-module '(gnu packages rust-crates)))

(define (crate-input name version checksum)
  (let* ((label (string-append (crate-name->package-name name) "-" version))
         (file-name (string-append label ".tar.gz"))
         (official (module-ref %guix-crates (string->symbol label) #f))
         (hash (nix-base32-string->bytevector checksum)))
    (list file-name
          (if (and (origin? official)
                   (equal? (origin-uri official) (crate-uri name version))
                   (equal? (content-hash-value (origin-hash official)) hash))
              official
              (origin
                (method url-fetch)
                (uri (crate-uri name version))
                (file-name file-name)
                (sha256 hash))))))

SCM
emit_list "$1" "%niri-git-crate-inputs"
printf '\n'
emit_list "$2" "%smithay-git-crate-inputs"
