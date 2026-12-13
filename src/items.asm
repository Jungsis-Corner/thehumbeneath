;=====================================================================
; Items, the party pack, gear and menus (included by hum.asm)
;
; The pack holds PACK_SLOTS kinds of items with a count each. Moss is
; not kept in the pack but in the cats' own moss (see STORY.md). Each
; cat can wear one piece of gear.
;=====================================================================

; item_rec: d0 = item -> a0 = its itemtab entry
item_rec:
        move.l  d0,-(sp)
        lea     itemtab-i_size(pc),a0
        mulu    #i_size,d0
        add.w   d0,a0
        move.l  (sp)+,d0
        rts

; found_msg: d0 = item, d1 = count: "Found: <item> x<n>." and, for an
;            item whose use is not plain, a line on what it does
found_msg:
        movem.l d0-d3/a0-a2,-(sp)
        move.w  d0,d3
        lea     v_args(a5),a2
        ext.l   d1
        move.l  d1,4(a2)
        bsr     item_rec
        move.w  i_name(a0),d0
        bsr     text_get
        move.l  a1,(a2)
        move.w  #T_FOUND,d0
        bsr     msg_print
        add.w   d3,d3
        lea     fxtab-2(pc),a0
        move.w  0(a0,d3.w),d0
        beq.s   .e
        bsr     msg_print
.e      movem.l (sp)+,d0-d3/a0-a2
        rts
fxtab:                          ; per item (order of items.txt), 0 = none
        dc.w    0,0,0,T_FX_HERB,T_FX_MARIGOLD,T_FX_COBWEB,T_FX_POPPY
        dc.w    T_FX_FRESH,T_FX_STALE,T_FX_COLLAR,T_FX_THISTLE
        dc.w    T_FX_FEATHER,T_FX_LANTERN,T_FX_PEBBLE,0,0,0,T_FX_TOTEM,0,0

; pack_add: d0 = item, d1 = count -> d1 = count taken, NE = nothing taken
pack_add:
        movem.l d0/d2-d4/a0-a2,-(sp)
        bsr.s   item_rec
        cmp.w   #IK_MOSS,i_kind(a0) ; moss goes to the cats, not the pack
        bne.s   .pack
        move.w  i_value(a0),d2  ; (i_value = moss kind)
        bsr     moss_add
        bra     .e
.pack   lea     v_pack(a5),a1   ; the same kind already in the pack?
        moveq   #PACK_SLOTS-1,d2
.same   cmp.b   (a1),d0
        beq.s   .add
        addq.l  #2,a1
        dbra    d2,.same
        lea     v_pack(a5),a1   ; else an empty slot
        moveq   #PACK_SLOTS-1,d2
.free   tst.b   (a1)
        beq.s   .new
        addq.l  #2,a1
        dbra    d2,.free
        cmp.w   #IK_KEY,i_kind(a0) ; pack full - but a key item always gets
        bne.s   .nokey          ; room (the story may not stop at a full
        lea     v_pack(a5),a1   ; pack): the kind with the fewest pieces goes
        sub.l   a2,a2
        moveq   #PACK_SLOTS-1,d2
        move.w  #$ff,d4
.vl     cmp.b   #IT_CELLAR_KEY,(a1) ; (the key items are the last ones)
        bhs.s   .vn
        moveq   #0,d3
        move.b  1(a1),d3
        cmp.w   d4,d3
        bhs.s   .vn
        move.w  d3,d4
        move.l  a1,a2
.vn     addq.l  #2,a1
        dbra    d2,.vl
        move.l  a2,d3
        beq.s   .nokey
        move.l  a2,a1
        movem.l d0-d1,-(sp)     ; say what is thrown away
        moveq   #0,d0
        move.b  (a1),d0
        bsr     item_rec
        move.w  i_name(a0),d1
        move.w  #T_PACK_DROPPED,d0
        bsr     name_msg
        movem.l (sp)+,d0-d1
        bra.s   .new
.nokey  moveq   #0,d1           ; nothing taken
        bra     .e
.new    move.b  d0,(a1)         ; a slot is 2 bytes: item, count
        clr.b   1(a1)
.add    moveq   #0,d3           ; count up, at most PACK_MAX: d1 = what
        move.b  1(a1),d3        ; fitted, the rest stays where it was
        add.w   d1,d3
        cmp.w   #PACK_MAX,d3
        bls.s   .ok
        sub.w   #PACK_MAX,d3    ; the excess
        sub.w   d3,d1
        moveq   #PACK_MAX,d3
.ok     move.b  d3,1(a1)
.e      movem.l (sp)+,d0/d2-d4/a0-a2
        tst.w   d1
        rts

; moss_add: d2 = moss kind (1 fen, 2 dry, 3 glowcap), d1 = count
;           -> d1 = count taken; each piece goes to the cat with most room
moss_add:
        movem.l d0/d2-d6/a0-a1,-(sp)
        move.w  d1,d6           ; still to place
        moveq   #0,d1           ; placed
        subq.w  #1,d2
        add.w   d2,d2           ; offset from p_fen
.piece  tst.w   d6
        beq.s   .e
        sub.l   a1,a1           ; cat with the most room
        moveq   #0,d5
        lea     v_party(a5),a0
        moveq   #NPARTY-1,d4
.cat    move.w  p_mosscap(a0),d3 ; room = capacity - all its moss
        sub.w   p_fen(a0),d3
        sub.w   p_dry(a0),d3
        sub.w   p_glow(a0),d3
        cmp.w   d5,d3
        ble.s   .nx
        move.w  d3,d5
        move.l  a0,a1
.nx     lea     p_size(a0),a0
        dbra    d4,.cat
        move.l  a1,d0
        beq.s   .e              ; nobody has room
        lea     p_fen(a1),a1    ; p_fen, p_dry, p_glow follow each other
        addq.w  #1,0(a1,d2.w)
        addq.w  #1,d1
        subq.w  #1,d6
        bra.s   .piece
.e      movem.l (sp)+,d0/d2-d6/a0-a1
        rts

; pack_count: d0 = item -> d1 = how many are in the pack (EQ = none)
pack_count:
        move.l  a1,-(sp)
        moveq   #0,d1
        bsr.s   pack_slot
        cmpa.w  #0,a1
        beq.s   .e
        move.b  1(a1),d1
.e      move.l  (sp)+,a1
        tst.w   d1
        rts

; pack_slot: d0 = item -> a1 = its slot (0 if not in the pack)
pack_slot:
        move.l  d1,-(sp)
        lea     v_pack(a5),a1
        moveq   #PACK_SLOTS-1,d1
.l      cmp.b   (a1),d0
        beq.s   .e
        addq.l  #2,a1
        dbra    d1,.l
        sub.l   a1,a1
.e      move.l  (sp)+,d1
        rts

; pack_take: d0 = item; one less in the pack
pack_take:
        move.l  a1,-(sp)
        bsr.s   pack_slot
        cmpa.w  #0,a1
        beq.s   .e
        subq.b  #1,1(a1)
        bne.s   .e
        clr.b   (a1)            ; slot empty
.e      move.l  (sp)+,a1
        rts

; gear_kind: a3 = cat -> d0 = kind of the gear it wears (-1 = none)
gear_kind:
        move.l  a0,-(sp)
        moveq   #-1,d0
        move.w  p_gear(a3),d0
        beq.s   .none
        bsr     item_rec
        move.w  i_kind(a0),d0
        bra.s   .e
.none   moveq   #-1,d0
.e      move.l  (sp)+,a0
        rts

; cat_def: a3 = cat -> d0 = defence with gear
cat_def:
        movem.l d1/a0,-(sp)
        move.w  p_def(a3),d1
        bsr.s   gear_kind
        cmp.w   #IK_GEAR_DEF,d0
        bne.s   .e
        move.w  p_gear(a3),d0
        bsr     item_rec
        add.w   i_value(a0),d1
.e      move.w  d1,d0
        movem.l (sp)+,d1/a0
        rts

; poison_cat: a3 = cat; poisoned unless it wears a Thistle Charm
;             -> NE = newly poisoned
poison_cat:
        movem.l d0-d1,-(sp)
        bsr.s   gear_kind
        cmp.w   #IK_GEAR_POISON,d0
        beq.s   .no
        bset    #PF_POISON,p_flags+1(a3)
        bne.s   .no
        move.w  #T_POISONED,d0
        move.w  p_name(a3),d1
        bsr     name_msg
        moveq   #1,d0           ; NE (movem below keeps the flags)
        movem.l (sp)+,d0-d1
        rts
.no     moveq   #0,d0           ; EQ
        movem.l (sp)+,d0-d1
        rts

; use_item: d0 = item, a3 = cat it is used on -> NE = used up
use_item:
        movem.l d0-d3/a0-a2,-(sp)
        move.w  d0,d3
        bsr     item_rec
        move.w  i_kind(a0),d1
        cmp.w   #IK_GEAR_DEF,d1 ; gear: wear it
        blo.s   .nogear
        cmp.w   #IK_GEAR_LIGHT,d1
        bhi.s   .nogear
        move.w  d3,d0
        bsr     equip           ; (takes it out of the pack itself)
        movem.l (sp)+,d0-d3/a0-a2 ; (keeps the flags: EQ = not worn)
        rts
.nogear cmp.w   #IK_HEAL,d1
        beq.s   .heal
        cmp.w   #IK_STALE,d1
        beq.s   .heal
        cmp.w   #IK_WRAP,d1
        beq     .wrap
        cmp.w   #IK_CALM,d1
        beq     .calm
        cmp.w   #IK_LURE,d1
        beq     .lure
        move.w  #T_NOT_NOW,d0   ; herb, key: not here
        bsr     msg_print
        bra     .kept
.heal   tst.w   p_hp(a3)
        bgt.s   .h1
        move.w  #T_CANNOT_HELP,d0
        move.w  p_name(a3),d1
        bsr     name_msg
        bra     .kept
.h1     move.w  p_hp(a3),d2     ; full already: not used up
        cmp.w   p_hpmax(a3),d2
        blt.s   .h1b
        bra     .noneed
.h1b    move.w  i_value(a0),d2  ; + i_value hit points, at most p_hpmax
        add.w   d2,p_hp(a3)
        move.w  p_hpmax(a3),d2
        cmp.w   p_hp(a3),d2
        bge.s   .h2
        move.w  d2,p_hp(a3)
.h2     move.w  d1,d2
        move.w  #T_HEALED,d0
        move.w  p_name(a3),d1
        bsr     name_msg
        cmp.w   #IK_STALE,d2    ; stale prey may make sick
        bne.s   .used
        bsr     rand100         ; 1 in 4
        cmp.w   #25,d0
        bhs.s   .used
        move.w  #T_STALE_SICK,d0
        bsr     msg_print
        bsr     poison_cat
        bra.s   .used
.wrap   tst.w   p_hp(a3)       ; (BAL-36: not on a fallen cat, not on one that
        bgt.s   .w1             ; does not bleed: nothing is used up)
        move.w  #T_CANNOT_HELP,d0
        move.w  p_name(a3),d1
        bsr     name_msg
        bra     .kept
.w1     tst.w   p_bleed(a3)
        bne.s   .w2
        move.w  #T_NO_BLEED,d0
        move.w  p_name(a3),d1
        bsr     name_msg
        bra     .kept
.w2     move.w  i_value(a0),p_wrap(a3) ; bleeding held for i_value steps
        move.w  #T_WRAPPED,d0
        bsr     msg_print
        bra.s   .used
.lure   tst.w   v_fight(a5)     ; the Echo Pebble: thrown far away
        beq.s   .throw
        move.w  #T_NOT_NOW,d0
        bsr     msg_print
        bra.s   .kept
.throw  bsr     pebble
        beq.s   .kept           ; (nobody was hunting near: not used up)
        bra.s   .used
.calm   btst    #PF_FEAR,p_flags+1(a3) ; not afraid: not used up
        beq     .noneed
        bclr    #PF_FEAR,p_flags+1(a3)
        move.w  #T_CALM,d0
        move.w  p_name(a3),d1
        bsr     name_msg
.used   move.w  d3,d0
        bsr     pack_take
        movem.l (sp)+,d0-d3/a0-a2
        moveq   #1,d0           ; NE
        rts
.noneed move.w  #T_NO_NEED,d0
        move.w  p_name(a3),d1
        bsr     name_msg
.kept   movem.l (sp)+,d0-d3/a0-a2
        cmp.w   d0,d0           ; EQ
        rts

; pebble: the echo draws the enemies within 6 cells away: hunters stop
;         hunting (they guard where they are), awake Pale Ones listen again
pebble:
        movem.l d0-d5/a0-a1,-(sp)
        moveq   #0,d5           ; groups it calmed
        move.w  v_pos(a5),d3
        moveq   #31,d2
        and.w   d3,d2           ; party x
        lsr.w   #5,d3           ; party y
        move.w  v_map+LV_GROUPS(a5),d0
        lea     v_map(a5),a0
        add.w   d0,a0
        lea     enemytab(pc),a1
.g      cmp.b   #G_END,G_X(a0)  ; every hunting group within 6 cells
        beq.s   .e              ; (in x and in y)
        cmp.b   #GM_HUNT,G_MODE(a0)
        bne.s   .n
        moveq   #0,d0
        move.b  G_X(a0),d0
        sub.w   d2,d0
        bpl.s   .x
        neg.w   d0
.x      cmp.w   #6,d0
        bhi.s   .n
        moveq   #0,d0
        move.b  G_Y(a0),d0
        sub.w   d3,d0
        bpl.s   .y
        neg.w   d0
.y      cmp.w   #6,d0
        bhi.s   .n
        moveq   #0,d0           ; Pale Ones listen, all others guard
        move.b  G_TYPE(a0),d0
        mulu    #e_size,d0
        moveq   #GM_GUARD,d4
        cmp.w   #TR_PALE,e_trait(a1,d0.w)
        bne.s   .set
        moveq   #GM_LISTEN,d4
.set    move.b  d4,G_MODE(a0)
        bclr    #GF_SEEN,G_FLAGS(a0) ; they lose track of the party
        addq.w  #1,d5
.n      addq.l  #G_SIZE,a0
        bra.s   .g
.e      move.w  #T_PEBBLE,d0    ; BAL-25: nobody hunting near: the pebble stays
        tst.w   d5              ; in the pack (EQ), no turn is used
        bne.s   .say
        move.w  #T_PEBBLE_NONE,d0
.say    bsr     msg_print
        tst.w   d5
        movem.l (sp)+,d0-d5/a0-a1
        rts

; equip: a3 = cat, d0 = gear item from the pack (0 = take off)
;        -> NE = done, EQ = not (the pack had no room for what it wore)
equip:
        movem.l d0-d2/a0-a2,-(sp)
        move.w  d0,d2
        beq.s   .off
        bsr     pack_take       ; the new piece out first: its slot may be
.off    move.w  p_gear(a3),d0   ; the room for the old one, which goes back
        beq.s   .wear
        moveq   #1,d1
        bsr     pack_add
        bne.s   .back
        tst.w   d2              ; no room: the new piece back, nothing changes
        beq.s   .nofit
        move.w  d2,d0
        moveq   #1,d1
        bsr     pack_add
.nofit  move.w  #T_PACK_FULL,d0
        bsr     msg_print
        cmp.w   d0,d0           ; EQ
        bra.s   .e
.back   lea     v_args(a5),a2   ; "Removed: <item>."
        move.w  p_gear(a3),d0
        bsr     item_rec
        move.w  i_name(a0),d0
        bsr     text_get
        move.l  a1,(a2)
        move.w  #T_TAKES_OFF,d0
        bsr     msg_print
        clr.w   p_gear(a3)
.wear   tst.w   d2
        beq.s   .ok
        move.w  d2,p_gear(a3)
        lea     v_args(a5),a2   ; "<cat> wears the <item>."
        move.w  p_name(a3),d0
        bsr     text_get
        move.l  a1,(a2)
        move.w  d2,d0
        bsr     item_rec
        move.w  i_name(a0),d0
        bsr     text_get
        move.l  a1,4(a2)
        move.w  #T_WEARS,d0
        bsr     msg_print
.ok     moveq   #1,d1           ; NE
.e      movem.l (sp)+,d0-d2/a0-a2
        rts

;---------------------------------------------------------------------
; Menus: a box at the bottom left of the viewport. Fill it with
; menu_clear and menu_add / menu_addf, then menu_run.
;---------------------------------------------------------------------
menu_clear:
        clr.w   v_mcount(a5)
        rts

; menu_add: a1 = zero-terminated string (cut to MENU_LEN-1 characters)
menu_add:
        movem.l d0/a0-a1,-(sp)
        move.w  v_mcount(a5),d0
        cmp.w   #MENU_MAX,d0
        bhs.s   .e
        addq.w  #1,v_mcount(a5)
        mulu    #MENU_LEN,d0    ; line d0 of v_mtxt (MENU_LEN bytes each)
        lea     v_mtxt(a5),a0
        add.w   d0,a0
        moveq   #MENU_LEN-2,d0
.c      move.b  (a1)+,(a0)+
        dbeq    d0,.c
        clr.b   (a0)
.e      movem.l (sp)+,d0/a0-a1
        rts

; menu_addt: d0 = text id (no placeholders)
menu_addt:
        move.l  a1,-(sp)
        bsr     text_get
        bsr.s   menu_add
        move.l  (sp)+,a1
        rts

; menu_width: a3 = title -> v_mw = box width in words: MENU_W, or wider
;             for the longest line (marker and margins: 3 more)
menu_width:
        movem.l d0-d2/a0,-(sp)
        moveq   #MENU_W,d2
        move.l  a3,a0
        moveq   #2,d0           ; (the title has no marker)
        bsr.s   .len
        lea     v_mtxt(a5),a0
        moveq   #0,d1
.ln     cmp.w   v_mcount(a5),d1
        bhs.s   .e
        moveq   #3,d0
        move.l  a0,-(sp)
        bsr.s   .len
        move.l  (sp)+,a0
        lea     MENU_LEN(a0),a0
        addq.w  #1,d1
        bra.s   .ln
.e      move.w  d2,v_mw(a5)
        movem.l (sp)+,d0-d2/a0
        rts
.len    tst.b   (a0)+           ; d2 = max(d2, d0 + length)
        beq.s   .l1
        addq.w  #1,d0
        bra.s   .len
.l1     cmp.w   d0,d2
        bhs.s   .l2
        move.w  d0,d2
.l2     rts

; menu_run: a1 = title -> d0 = chosen line, -1 = cancelled
;           up/down choose; space, enter or right confirm; left or ESC
;           cancel (all of it works with the joystick)
menu_run:
        movem.l d1-d7/a0-a3,-(sp)
        lea     -MTITLE_LEN(sp),sp ; (BUG-06: a copy of the title: the title is
        move.l  sp,a3           ; often in v_buf, and a view refresh below
        moveq   #MTITLE_LEN-2,d0 ; formats the panel texts into the same buffer)
.tc     move.b  (a1)+,(a3)+
        dbeq    d0,.tc
        clr.b   (a3)
        move.l  sp,a3
        bsr     wait_free       ; a key still held is not a choice
        clr.w   v_msel(a5)
        bsr     menu_width
        moveq   #0,d4           ; d4 = column of the box
        tst.w   v_intitle(a5)
        beq.s   .draw
        moveq   #TITLE_MX,d0    ; title: under the picture; the whole
        move.w  #TITLE_TOP,d1   ; menu area first
        moveq   #TITLE_W,d2
        move.w  #256-TITLE_TOP,d3
        moveq   #C_BLACK,d4
        bsr     fill_rect
        moveq   #TITLE_MX,d4
        ; draw the box (again after every key): d4 = column, d6 = top,
        ; d7 = height
.draw   move.w  v_mcount(a5),d7 ; box height: title + lines
        addq.w  #1,d7
        mulu    #LINE_H,d7
        addq.w  #3,d7
        move.w  d4,d0
        move.w  #VIEW_H,d1
        tst.w   v_intitle(a5)
        beq.s   .bot
        move.w  #TITLE_MY,d1
.bot    sub.w   d7,d1
        move.w  d1,d6           ; top of the box
        tst.w   v_intitle(a5)
        bne.s   .box
        cmp.w   v_mtop(a5),d1   ; a larger box was here: view first
        bhi.s   .ref
        move.w  v_mwold(a5),d2  ; (d0 = column of the box)
        cmp.w   v_mw(a5),d2
        bls.s   .box
.ref    bsr     view_refresh
.box    move.w  d6,v_mtop(a5)
        move.w  v_mw(a5),v_mwold(a5)
        move.w  d4,-(sp)
        move.w  d6,d1
        move.w  v_mw(a5),d2
        move.w  d7,d3
        moveq   #C_BLACK,d4
        bsr     fill_rect
        move.w  (sp)+,d4
        move.l  a3,a1           ; title
        move.w  d4,d0
        addq.w  #1,d0
        move.w  d6,d1
        addq.w  #2,d1
        moveq   #C_YEL,d2
        moveq   #C_BLACK,d3
        bsr     pdraw
        moveq   #0,d5           ; the lines
        lea     v_mtxt(a5),a2
.line   cmp.w   v_mcount(a5),d5
        bhs.s   .key
        move.w  d5,d1           ; y = top + 2 + (line + 1) * LINE_H
        addq.w  #1,d1
        mulu    #LINE_H,d1
        add.w   d6,d1
        addq.w  #2,d1
        moveq   #C_CYAN,d2
        cmp.w   v_msel(a5),d5
        bne.s   .l1
        moveq   #C_WHITE,d2     ; the chosen one: white with a marker
        move.w  d1,-(sp)
        move.w  #T_CMB_MARK,d0
        bsr     text_get
        move.w  (sp)+,d1
        move.w  d4,d0
        addq.w  #1,d0
        bsr     pdraw
.l1     move.l  a2,a1
        move.w  d4,d0
        addq.w  #2,d0
        bsr     pdraw
        lea     MENU_LEN(a2),a2
        addq.w  #1,d5
        bra.s   .line
.key    bsr     frame           ; wait for a newly pressed key
        bsr     readkeys
        move.w  v_pkeys(a5),d1
        not.w   d1
        and.w   d0,d1
        beq.s   .key
        btst    #K_UP,d1        ; up/down: wrap around at the ends
        beq.s   .k1
        subq.w  #1,v_msel(a5)
        bpl     .draw
        move.w  v_mcount(a5),d0
        subq.w  #1,d0
        move.w  d0,v_msel(a5)
        bra     .draw
.k1     btst    #K_DOWN,d1
        beq.s   .k2
        addq.w  #1,v_msel(a5)
        move.w  v_mcount(a5),d0
        cmp.w   v_msel(a5),d0
        bhi     .draw
        clr.w   v_msel(a5)
        bra     .draw
.k2     move.w  d1,d0
        and.w   #(1<<K_LEFT)|(1<<K_ESC),d0
        beq.s   .k3
        bsr     wait_free       ; (ESC must not reach the main loop)
        moveq   #-1,d0
        bra.s   .e
.k3     and.w   #(1<<K_SPACE)|(1<<K_ENTER)|(1<<K_RIGHT),d1 ; confirm
        beq.s   .key
        bsr     wait_free
        move.w  v_msel(a5),d0
.e      lea     MTITLE_LEN(sp),sp
        movem.l (sp)+,d1-d7/a0-a3
        rts

view_refresh:                   ; the view again (and the enemies in a fight)
        movem.l d0-d7/a0-a4,-(sp)       ; (keeps all registers)
        bsr     redraw
        tst.w   v_fight(a5)
        beq.s   .e
        bsr     foes_draw
.e      movem.l (sp)+,d0-d7/a0-a4
        rts

wait_free:                      ; wait until no key is held
        move.l  d0,-(sp)
.w      bsr     frame
        bsr     readkeys
        tst.w   d0
        bne.s   .w
        move.l  (sp)+,d0
        rts

; menu_cats: d0 = title text id -> d0 = cat 0-3, -1 = cancelled; a3 = cat
menu_cats:
        movem.l d1/a1,-(sp)
        move.w  d0,d1
        bsr     menu_clear
        lea     v_party(a5),a3
        moveq   #NPARTY-1,d0
.c      move.l  d0,-(sp)
        move.w  p_name(a3),d0
        bsr     menu_addt
        move.l  (sp)+,d0
        lea     p_size(a3),a3
        dbra    d0,.c
        move.w  d1,d0
        bsr     text_get
        bsr     menu_run
        tst.w   d0
        bmi.s   .e
        move.w  d0,d1           ; a3 = the chosen cat
        mulu    #p_size,d1
        lea     v_party(a5),a3
        add.w   d1,a3
.e      movem.l (sp)+,d1/a1
        rts

; menu_pack: a1 = title, d1 = 0 all items, 1 gear only (with "take off"
;            first) -> d0 = item (0 = take off), -1 = cancelled or empty
menu_pack:
        movem.l d1-d4/a0-a3,-(sp)
        move.l  a1,a3
        bsr     menu_clear
        lea     v_mitem(a5),a2  ; item of every menu line
        tst.w   d1
        beq.s   .list
        move.w  d0,-(sp)
        move.w  #T_MENU_REMOVE,d0
        bsr     menu_addt
        move.w  (sp)+,d0
        clr.b   (a2)+
.list   lea     v_pack(a5),a1
        moveq   #PACK_SLOTS-1,d4
.slot   moveq   #0,d0
        move.b  (a1),d0
        beq.s   .nx
        bsr     item_rec
        tst.w   d1              ; gear only?
        beq.s   .add
        cmp.w   #IK_GEAR_DEF,i_kind(a0)
        blo.s   .nx
        cmp.w   #IK_GEAR_LIGHT,i_kind(a0)
        bhi.s   .nx
.add    move.b  d0,(a2)+        ; remember the item of this line
        move.l  a1,-(sp)        ; "<item> x<n>"
        move.w  d1,-(sp)
        move.w  i_name(a0),d0
        bsr     text_get
        lea     v_args(a5),a0
        move.l  a1,(a0)
        move.l  2(sp),a1
        moveq   #0,d0
        move.b  1(a1),d0
        move.l  d0,4(a0)
        move.l  a2,-(sp)
        lea     v_args(a5),a2
        move.w  #T_MENU_COUNT,d0
        bsr     text_fmt
        move.l  (sp)+,a2
        bsr     menu_add
        move.w  (sp)+,d1
        move.l  (sp)+,a1
.nx     addq.l  #2,a1
        dbra    d4,.slot
        moveq   #-1,d0          ; no lines: -1 without a menu
        tst.w   v_mcount(a5)
        beq.s   .e
        move.l  a3,a1
        bsr     menu_run
        tst.w   d0
        bmi.s   .e
        lea     v_mitem(a5),a0  ; line -> item
        moveq   #0,d1
        move.b  0(a0,d0.w),d1
        move.w  d1,d0
.e      movem.l (sp)+,d1-d4/a0-a3
        rts

; party_menu: (space) Pack, a cat and then Item, Equip or Skill, or Game
;             -> NE = something was done
party_menu:
        movem.l d1-d2/a1-a3,-(sp)
.who    bsr     menu_clear      ; Pack, the four cats
        move.w  #T_MENU_PACK,d0
        bsr     menu_addt
        lea     v_party(a5),a3
        moveq   #NPARTY-1,d1
.c      move.w  p_name(a3),d0
        bsr     menu_addt
        lea     p_size(a3),a3
        dbra    d1,.c
        move.w  #T_MENU_GAME,d0 ; and the game menu (save, load, quit)
        bsr     menu_addt
        move.w  #T_MENU_PARTY,d0
        bsr     text_get
        bsr     menu_run
        tst.w   d0              ; line 0 Pack, 1-4 the cats, 5 Game
        bmi     .none
        cmp.w   #NPARTY+1,d0
        bne.s   .nogame
        bsr     view_refresh
        bsr     game_menu
        bra     .none
.nogame tst.w   d0
        bne.s   .cat
        move.w  #PG_PACK,v_page(a5) ; Pack: the pack page (I closes it)
        bra     .none
.cat    subq.w  #1,d0           ; a3 = the cat; its menu: Item, Equip,
        mulu    #p_size,d0      ; Skill
        lea     v_party(a5),a3
        add.w   d0,a3
        bsr     redraw
        bsr     menu_clear
        move.w  #T_MENU_ITEM,d0
        bsr     menu_addt
        move.w  #T_MENU_EQUIP,d0
        bsr     menu_addt
        move.w  #T_MENU_SKILL,d0
        bsr     menu_addt
        move.w  p_name(a3),d0
        bsr     text_get
        bsr     menu_run
        tst.w   d0
        bmi     .back
        cmp.w   #2,d0
        beq.s   .skill
        tst.w   d0
        bne.s   .equip
        move.w  p_name(a3),d0   ; Item: used on this cat
        bsr     text_get
        moveq   #0,d1
        bsr     menu_pack
        tst.w   d0
        bgt.s   .use
        bsr.s   .empty
        bra.s   .back
.use    bsr     use_item        ; not used: no time passes
        bne.s   .done
        bra.s   .back
.equip  move.w  p_name(a3),d0
        bsr     text_get
        moveq   #1,d1
        bsr     menu_pack
        tst.w   d0
        bmi.s   .back
        bsr     equip
        bne.s   .done           ; (not worn: no time passes)
        bra.s   .back
.done   movem.l (sp)+,d1-d2/a1-a3
        moveq   #1,d0           ; NE
        rts
.skill  move.l  a3,a2           ; Skill: this cat uses it
        tst.w   p_hp(a2)
        bgt.s   .sk1
        move.w  #T_NOT_ABLE,d0
        move.w  p_name(a2),d1
        bsr     name_msg
        bra     .back
.sk1    bsr     redraw
        bsr     skill_menu
        tst.w   d0
        bmi     .back
        bsr     use_skill
        bne.s   .done
        bra     .back
.back   bsr     redraw
        bra     .who
.none   bsr     redraw
        movem.l (sp)+,d1-d2/a1-a3
        moveq   #0,d0           ; EQ
        rts
.empty  tst.w   v_mcount(a5)    ; nothing to choose: say so
        bne.s   .e1
        move.w  #T_NOTHING,d0
        bsr     msg_print
.e1     rts
