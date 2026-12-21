(define-module (ch0r0ng packages rattle crates)
  #:use-module (guix base16)
  #:use-module (guix build-system cargo)
  #:use-module (guix download)
  #:use-module (guix packages)
  #:export (crate-input %rattle-crates %rust-library-crates))

(define (crate-input name version checksum)
  (list (string-append "crate-" checksum)
        (origin
          (method url-fetch)
          (uri (crate-uri name version))
          (file-name (string-append (crate-name->package-name name)
                                    "-" version ".tar.gz"))
          (sha256 (base16-string->bytevector checksum)))))

(define %rattle-crates
  '(("autocfg" "1.5.0"
     "c08606f8c3cbf4ce6ec8e28fb0014a2c086708fe954eaa885384a6165172e7e8")
    ("cc" "1.4.3"
     "509591b7bcd67f4ef775afad7662703b4935daaa6ec0e5605cfb1090b32a2b6d")
    ("find-msvc-tools" "0.1.11"
     "d45db016d36b838f563236e9193d0ee6ce38f3f68b6c94e914b4929c96bbb890")
    ("itoa" "1.0.18"
     "8f42a60cbdf9a97f5d2305f08a87dc4e09308d1276d28c869c684d7777685682")
    ("libc" "0.2.189"
     "3eaf3ede3fee6db1a4c2ee091bf8a8b4dccdc6d17f656fb07896ee72867612f2")
    ("libmimalloc-sys" "0.1.49"
     "6a45a52f43e1c16f667ccfe4dd8c85b7f7c204fd5e3bf46c5b0db9a5c3c0b8e9")
    ("memchr" "2.8.3"
     "cf8baf1c55e62ffcace7a9f06f4bd9cd3f0c4beb022d3b367256b91b87513d98")
    ("mimalloc" "0.1.52"
     "2d4139bb28d14ad1facf21d5eb8825051b326e172d216b39f6d31df53cc97862")
    ("num-bigint" "0.4.6"
     "a5e44f723f1133c9deac646763579fdb3ac745e418f2a7af9cd0c431da1f20b9")
    ("num-integer" "0.1.47"
     "7ce2d95d4b3734dc35aa2f45e1aa22cd416814592a4f9d9205e11affd5b8e10b")
    ("num-traits" "0.2.19"
     "071dfc062690e90b734c0b2273ce72ad0ffa95f0c74596bc250dcfd960262841")
    ("proc-macro2" "1.0.107"
     "985e7ec9bb745e6ce6535b544d84d6cd6f7ad8bd711c398938ae983b91a766d9")
    ("quote" "1.0.47"
     "1fbf4db142a473a8d80c26bbf18454ed458bf8d26c8219c331daecfdbd079001")
    ("serde" "1.0.229"
     "4148590afebada386688f18773da617792bf2ef03ffc1e4cbd2b1d45b023e0ba")
    ("serde_core" "1.0.229"
     "67dca2c9c51e58a4791a4b1ed58308b39c64224d349a935ab5039aa360942a48")
    ("serde_derive" "1.0.229"
     "e7a5d71263a5a7d47b41f6b3f06ba276f10cc18b0931f1799f710578e2309348")
    ("serde_json" "1.0.151"
     "c841b55ecdae098c80dcae9cf767f6f8a0c2cdb3416bbef72181df4d0fe73f14")
    ("shlex" "2.0.1"
     "f8fadd59c855ef2080decdef8ff161eb6661b86933c9d82e5ba29dc602a55aba")
    ("syn" "3.0.3"
     "53e9bae58849f64dfa4f5d5ae372c8341f7305f82a3868709269343628b659a3")
    ("unicode-ident" "1.0.24"
     "e6e4313cd5fcd3dad5cafa179702e2b244f760991f45397d14d4ebf38247da75")
    ("zmij" "1.0.23"
     "29666d0abbfad1e3dc4dcf6144730dd3a3ab225bbbdac83319345b1b44ccfc1b")))

(define %rust-library-crates
  '(("addr2line" "0.27.1"
     "e567177890eb1617b1f774005b66b26b2377afd138a2ca37aae7d8f0c81429d4")
    ("adler2" "2.0.1"
     "320119579fcad9c21884f5c4861d16174d0e06250625266f50fe6898340abefa")
    ("cfg-if" "1.0.4"
     "9330f8b2ff13f34540b44e946ef35111825727b38d33286ef986142615121801")
    ("compiler_builtins" "0.1.160"
     "6376049cfa92c0aa8b9ac95fae22184b981c658208d4ed8a1dc553cd83612895")
    ("gimli" "0.34.0"
     "1033caf0b349c518623b5396bfb2cf0bddf44f0306d543a250e5743297aafd10")
    ("hashbrown" "0.17.1"
     "ed5909b6e89a2db4456e54cd5f673791d7eca6732202bbf2a9cc504fe2f9b84a")
    ("miniz_oxide" "0.9.1"
     "b63fbc4a50860e98e7b2aa7804ded1db5cbc3aff9193adaff57a6931bf7c4b4c")
    ("object" "0.39.1"
     "2e5a6c098c7a3b6547378093f5cc30bc54fd361ce711e05293a5cc589562739b")
    ("rustc-demangle" "0.1.28"
     "b74b56ffa8bb2830709a538c2cbcae9aa062db0d2a42563bfb09bdaae44020eb")))
