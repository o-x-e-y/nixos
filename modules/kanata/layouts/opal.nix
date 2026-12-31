# Opal by Zak (https://layouts.zakventer.com/opal/). The magic rules and
# adaptive swaps are from Zide's config:
# https://github.com/Zakkkk/layouts/blob/main/opal/opal_classic.kbd
{
  layer = ''
    esc
    `    1    2    3    4    5         6    7    8    9    0    [    ]    \
    tab  b    @f-l @mgc p    w         '    .    @u-n @o-e y    /    =    ret
    bspc @n-u s    t    d    g         k    r    @e-o a    i    @:;  -
    @osl XX   @quk v    c    m    x    @l-f h    @,-u z    j    @osr
    @ocl lmet lalt                spc            @nxt rmet @ocr
    @hom @end f23
  '';

  config = ''
    ;; Opal's adaptive swaps: x-y types x, or y right after the key in its rule.
    ;; " is shift and ' to kanata, so f-l and l-f skip the swap when shift came
    ;; right before '.
    (defalias
      f-l (switch ((and (key-history ' 1) (not (or (key-history lsft 2) (key-history rsft 2))))) l break () f break)
      l-f (switch ((and (key-history ' 1) (not (or (key-history lsft 2) (key-history rsft 2))))) f break () l break)
      ;; No swap after the qu key (on z), so qu is always followed by the plain e or o.
      e-o (switch ((and (key-history u 1) (not (input-history real z 2)))) o break () e break)
      o-e (switch ((and (key-history u 1) (not (input-history real z 2)))) e break () o break)
      ,-u (switch ((key-history y 1)) u break () , break)
      n-u (switch ((key-history j 1)) u break () n break)
      u-n (switch
        ((key-history j 1)) n break
        ((key-history y 1)) , break
        () u break)
      mgc (switch
        ((key-history r 1)) l break
        ((key-history y 1)) e break
        ((key-history u 1)) ' break
        ((key-history i 1)) k break
        ((key-history a 1)) y break
        ((key-history k 1)) e break
        ((key-history h 1)) r break
        ((key-history j 1)) o break
        ((key-history ' 1)) r break
        () rpt break)
    )
  '';
}
