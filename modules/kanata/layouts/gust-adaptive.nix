{
  layer = ''
    esc
    `    1    2    3    4    5         6    7    8    9    0    [    ]    bspc
    tab  @a-: u    @a-o @a-f @a-j      @quk k    @a-l @a-r v    /    =    ret
    bspc @a-e i    a    c    y         d    @a-h @a-t @a-n @a-s -    \
    @osl .    ,    .    p    @a-g '    @a-b m    w    x    z    @osr
    @ocl lmet lalt                spc            @nxt rmet @ocr
    @hom @end f23
  '';

  config = ''
    ;; The adaptive swaps of gust-adaptive: a-x is the key that types x without one.
    ;; Shortcuts don't count, otherwise typing t after Ctrl+T would give b.
    (deftemplate after (key)
      (and
        (key-history $key 1)
        (not (or
          lctl rctl lalt lmet rmet
          (key-history lctl 2) (key-history rctl 2) (key-history lalt 2)
          (key-history lmet 2) (key-history rmet 2))))
    )

    ;; Double letters use two keys. When those overlap the letter is still held, so
    ;; without releasing it first the second one would be lost.
    (deftemplate again (key)
      (multi (release-key $key) (macro $key))
    )

    (defalias
      a-e (switch ((t! after e)) j break () e break)
      a-j (switch ((t! after e)) (t! again e) break () j break)
      a-f (switch ((t! after f)) h break () f break)
      a-l (switch ((t! after l)) h break () l break)
      a-o (switch ((t! after o)) @:; break () o break)
      a-: (switch ((t! after o)) (t! again o) break () @:; break)
      a-n (switch ((t! after r)) h break () n break)
      a-r (switch ((t! after s)) (t! again s) break () r break)
      a-s (switch ((t! after s)) r break () s break)
      a-b (switch ((t! after t)) (t! again t) break () b break)
      a-t (switch ((t! after t)) b break () t break)
      a-g (switch
        ((t! after a)) h break
        ((t! after n)) h break
        () g break)
      a-h (switch
        ((t! after a)) g break
        ((t! after n)) g break
        ((t! after f)) (t! again f) break
        ((t! after l)) (t! again l) break
        ((t! after r)) n break
        () h break)
    )
  '';
}
