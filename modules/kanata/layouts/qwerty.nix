{
  layer = ''
    esc
    grv       1    2    3    4    5    6    7    8    9    0    -    =    bspc
    tab       q    w    e    r    t    y    u    i    o    p    [    ]    ret
    caps      a    s    d    f    g    h    j    k    l    ;    '    @gmd
    lsft \    z    x    c    v    b    n    m    ,    .    /    rsft
    lctl lmet lalt           spc                 @nxt rmet rctl
    left right f23
  '';

  config = ''
    ;; A temporary gust for typing while on qwerty: \ enters it, and enter, esc or
    ;; right alt goes back.
    (deflayer gustmode
      @qwe
      `    1    2    3    4    5         6    7    8    9    0    [    ]    bspc
      tab  @:;  u    o    f    j         @quk k    l    r    v    /    =    @qwr
      bspc e    i    a    c    y         d    h    t    n    s    -    \
      @osl .    ,    .    p    g    '    b    m    w    x    z    @osr
      @ocl lmet lalt                spc            @qwt rmet @ocr
      @hom @end f23
    )

    (defalias
      gmd (multi f13 (layer-switch gustmode))
      qwt (layer-switch qwerty)
      qwr (multi ret (layer-switch qwerty))
      qwe (multi esc (layer-switch qwerty))
    )
  '';
}
