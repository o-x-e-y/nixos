''
  (defsrc
    esc
    grv       1    2    3    4    5    6    7    8    9    0    -    =    bspc
    tab       q    w    e    r    t    y    u    i    o    p    [    ]    ret
    caps      a    s    d    f    g    h    j    k    l    ;    '    \
    lsft 102d z    x    c    v    b    n    m    ,    .    /    rsft
    lctl lmet lalt           spc                 ralt rmet rctl
    left right f23
  )

  ;; The Copilot key sends Meta+Shift+F23 in one go.
  (defchordsv2
    (lmet lsft f23) rctl 30 all-released ()
  )

  (defalias
    b   (fork S-/ 1 (lsft rsft))
    :;  (fork S-; (unmod ;) (lsft rsft))
    qu  (multi q u)
    ;; (multi S-q u) drops the q while shift is held.
    Qu  (macro S-q (unmod u))
    quk (tap-dance 150 (
      (fork (
        fork
          @qu
          @Qu (lsft rsft))
        q (lctl rctl))
      q))
    osl (one-shot 500 lsft)
    osr (one-shot 500 rsft)
    ocl (one-shot 500 lctl)
    ocr (one-shot 500 rctl)
    hom (fork left (unmod (lalt) lctl home) (lalt))
    end (fork right (unmod (lalt) lctl end) (lalt))
  )
''
