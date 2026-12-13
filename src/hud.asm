;=====================================================================
; HUD: party panel and party sheet with the 4 px font (included by hum.asm)
;
; The panel (x 192-255, y 0-127) is drawn straight onto the screen:
; per cat name, role and status, hit points and a bar, then the facing
; at the bottom. In DEBUG builds a line with position and render time
; follows. The party sheet (key C) fills the viewport.
;=====================================================================
    ifnd BAL33                  ; critical hit points (BAL-33), 1 <= 1/4 of the maximum:
BAL33   equ     2               ; 0 none, 1 red ink, 2 white on red, 3 yellow ink
    endc
PNL_COL   equ   PANEL_X+1       ; text column (4 px margin)
PNL_Y0    equ   2               ; first line of the first cat
PNL_CAT   equ   28              ; lines per cat
LINE_H    equ   FONT_ROWS+1     ; text line pitch
BAR_W     equ   14              ; hit point bar: segments of 4 px
BAR_H     equ   3
COMPASS_Y equ   PNL_Y0+NPARTY*PNL_CAT
DEBUG_Y   equ   COMPASS_Y+LINE_H

; panel_show: the whole panel new (after every change of the party)
panel_show:
        movem.l d0-d7/a0-a3,-(sp)
        moveq   #PANEL_X,d0     ; blue background
        moveq   #0,d1
        moveq   #PANEL_W,d2
        move.w  #VIEW_H,d3
        moveq   #C_BLUE,d4
        bsr     fill_rect
        lea     v_party(a5),a3
        lea     v_args(a5),a2
        moveq   #PNL_Y0,d6      ; d6 = first line of this cat
        moveq   #NPARTY-1,d7
.cat    move.w  p_name(a3),d0   ; name
        bsr     text_get
        moveq   #PNL_COL,d0
        move.w  d6,d1
        moveq   #C_WHITE,d2
        moveq   #NPARTY,d3      ; the cat whose turn it is in yellow
        sub.w   d7,d3
        cmp.w   v_cact(a5),d3
        bne.s   .nm
        moveq   #C_YEL,d2
.nm     moveq   #C_BLUE,d3
        bsr     pdraw
        move.w  p_role(a3),d0   ; role
        bsr     text_get
        moveq   #PNL_COL,d0
        move.w  d6,d1
        addq.w  #LINE_H,d1
        moveq   #C_CYAN,d2
        bsr     pdraw
        bsr     cat_status      ; status in red after the role
        subq.w  #1,d0           ; (0 = fine: nothing shown)
        bmi.s   .hp
        add.w   #T_PSTAT_SCRATCH,d0
        bsr     text_get
        moveq   #PNL_COL+8,d0
        bsr     plus_tag        ; (more than one state: a "+")
        move.w  d6,d1
        addq.w  #LINE_H,d1
        moveq   #C_RED,d2
        bsr     pdraw
.hp     moveq   #0,d0           ; hit points
        move.w  p_hp(a3),d0
        move.l  d0,(a2)
        move.w  p_hpmax(a3),d0
        move.l  d0,4(a2)
        move.w  #T_PANEL_HP,d0
        bsr     text_fmt
        moveq   #PNL_COL,d0
        move.w  d6,d1
        add.w   #2*LINE_H,d1
        moveq   #C_WHITE,d2
        ifne    BAL33
        move.w  p_hp(a3),d4     ; critical: up, but at most 1/4 of the maximum
        ble.s   .hpn            ; (the colour where the bar turns red)
        asl.w   #2,d4
        cmp.w   p_hpmax(a3),d4
        bgt.s   .hpn
        ifeq    BAL33-1
        moveq   #C_RED,d2
        endc
        ifeq    BAL33-2
        moveq   #C_RED,d3
        endc
        ifeq    BAL33-3
        moveq   #C_YEL,d2
        endc
.hpn
        endc
        bsr     pdraw
        move.w  d6,d1           ; bar
        add.w   #3*LINE_H+1,d1
        move.w  p_hp(a3),d2
        move.w  p_hpmax(a3),d3
        bsr     hp_bar
        add.w   #PNL_CAT,d6     ; next cat
        lea     p_size(a3),a3
        dbra    d7,.cat

        move.w  v_dir(a5),d0    ; compass ("Sneaking North" when sneaking)
        add.w   #T_COMPASS_N,d0
        moveq   #C_YEL,d2
        tst.w   v_sneak(a5)
        beq.s   .walk
        add.w   #T_SNEAK_N-T_COMPASS_N,d0
        moveq   #C_CYAN,d2
.walk   bsr     text_get
        moveq   #PNL_COL,d0
        move.w  #COMPASS_Y,d1
        moveq   #C_BLUE,d3
        bsr     pdraw
        ifne    DEBUG
        move.w  v_pos(a5),d0
        moveq   #31,d1
        and.w   d0,d1
        move.l  d1,(a2)         ; x
        lsr.w   #5,d0
        move.l  d0,4(a2)        ; y
        moveq   #0,d0
        move.w  v_rtime(a5),d0
        move.l  d0,8(a2)        ; frames of the last render
        move.w  #T_DEBUG_POS,d0
        bsr     text_fmt
        moveq   #PNL_COL,d0
        move.w  #DEBUG_Y,d1
        moveq   #C_WHITE,d2
        bsr     pdraw
        endc
        movem.l (sp)+,d0-d7/a0-a3
        rts

; help_show: the keys in the viewport (key H), the version top right
VER_COL   equ   VIEW_W-16       ; column of the version ("v1.12-beta2-dev", up to 15)
help_show:
        movem.l d0-d7/a0-a3,-(sp)
        bsr     clear_view
        move.w  #T_VERSION,d0   ; (text files; dist.sh checks that it is
        bsr     text_get        ; the version of the release)
        moveq   #VER_COL,d0
        moveq   #2,d1
        moveq   #C_CYAN,d2
        moveq   #C_BLACK,d3
        bsr     pdraw
        move.w  #T_HELP_TITLE,d0
        moveq   #2,d1
        moveq   #C_YEL,d2
        bsr.s   help_line
        add.w   #LINE_H,d1
        move.w  #T_HELP_1,d4
        moveq   #HELP_LINES-1,d5
.l      move.w  d4,d0
        moveq   #C_WHITE,d2
        cmp.w   #T_HELP_8,d4    ; the lines on menus and joystick
        blo.s   .w
        moveq   #C_CYAN,d2
        cmp.w   #T_HELP_11,d4   ; ... and on healing
        blo.s   .w
        moveq   #C_GREEN,d2
.w      bsr.s   help_line
        addq.w  #1,d4
        dbra    d5,.l
        movem.l (sp)+,d0-d7/a0-a3
        rts
help_line:
        movem.l d1/d4-d5,-(sp)  ; d0 = text, d1 = y, d2 = ink
        bsr     text_get
        moveq   #1,d0
        moveq   #C_BLACK,d3
        bsr     pdraw
        movem.l (sp)+,d1/d4-d5
        add.w   #LINE_H+1,d1
        rts

; level_sum: the page shown when the party leaves a level by stairs: what
;            was found and beaten there; counted from the level in v_map
level_sum:
        movem.l d0-d7/a0-a4,-(sp)
        moveq   #0,d3           ; cells seen
        lea     v_map(a5),a0
        move.w  #32*32-1,d0
.c      btst    #CELL_SEEN,(a0)+
        beq.s   .c1
        addq.w  #1,d3
.c1     dbra    d0,.c
        mulu    #100,d3         ; % of the reachable cells of this level
        move.w  v_level(a5),d0
        add.w   d0,d0
        lea     lvcells(pc),a0
        move.w  0(a0,d0.w),d0
        divu    d0,d3
        and.l   #$ffff,d3
        cmp.w   #100,d3
        bls.s   .p1
        moveq   #100,d3
.p1     moveq   #0,d4           ; marks found
        moveq   #0,d5           ; marks in the level
        lea     v_map+LV_EVENT(a5),a1
.ev     cmp.b   #EV_END,EV_X(a1)
        beq.s   .evx
        cmp.b   #EV_MARK,EV_TYPE(a1)
        bne.s   .e1
        addq.w  #1,d5
        btst    #0,EV_FLAGS(a1)
        beq.s   .e1
        addq.w  #1,d4
.e1     addq.l  #EV_SIZE,a1
        bra.s   .ev
.evx    moveq   #0,d6           ; groups in the level
        moveq   #0,d7           ; groups beaten
        sub.l   a3,a3           ; guardians in the level
        sub.l   a4,a4           ; guardians beaten
        lea     enemytab(pc),a0
        move.w  v_map+LV_GROUPS(a5),d0
        lea     v_map(a5),a1
        add.w   d0,a1
.g      cmp.b   #G_END,(a1)
        beq.s   .gx
        addq.w  #1,d6
        moveq   #0,d1
        btst    #GF_GONE,G_FLAGS(a1)
        beq.s   .g1
        moveq   #1,d1
        addq.w  #1,d7
.g1     moveq   #0,d0
        move.b  G_TYPE(a1),d0
        mulu    #e_size,d0
        tst.w   e_boss(a0,d0.w)
        beq.s   .gn
        addq.l  #1,a3
        add.l   d1,a4
.gn     addq.l  #G_SIZE,a1
        bra.s   .g
.gx     bsr     clear_view
        lea     v_args(a5),a2
        moveq   #2,d1
        moveq   #0,d0
        move.w  v_level(a5),d0
        move.l  d0,(a2)
        move.w  #T_SUM_TITLE,d0
        moveq   #C_YEL,d2
        bsr     sum_line
        addq.w  #LINE_H,d1
        move.l  d3,(a2)
        move.w  #T_SUM_EXPLORED,d0
        moveq   #C_WHITE,d2
        bsr     sum_line
        move.l  d4,(a2)
        move.l  d5,4(a2)
        move.w  #T_SUM_MARKS,d0
        bsr     sum_line
        move.l  a4,(a2)
        move.l  a3,4(a2)
        move.w  #T_SUM_GUARDS,d0
        move.l  a3,d2
        beq.s   .nog            ; (no guardian here: no line)
        moveq   #C_WHITE,d2
        bsr     sum_line
.nog    move.l  d7,(a2)
        move.l  d6,4(a2)
        move.w  #T_SUM_FOES,d0
        moveq   #C_WHITE,d2
        bsr     sum_line
        addq.w  #LINE_H,d1
        move.w  #T_SUM_MORE,d0  ; all found and beaten?
        moveq   #C_CYAN,d2
        cmp.w   d5,d4
        bne.s   .say
        cmp.w   d6,d7
        bne.s   .say
        cmp.w   #100,d3
        bne.s   .say
        move.w  #T_SUM_DONE,d0
        moveq   #C_GREEN,d2
.say    bsr     sum_line
        addq.w  #LINE_H,d1
        move.w  #T_SUM_KEY,d0
        moveq   #C_WHITE,d2
        bsr     sum_line
        bsr     wait_key
        movem.l (sp)+,d0-d7/a0-a4
        rts

; sum_line: d0 = text id, d1 = y, d2 = ink, a2 = arguments -> d1 = next y
sum_line:
        movem.l d1-d7/a0-a4,-(sp)
        bsr     text_fmt
        moveq   #1,d0
        moveq   #C_BLACK,d3
        bsr     pdraw
        movem.l (sp)+,d1-d7/a0-a4
        add.w   #LINE_H+1,d1
        rts
HELP_LINES equ  13
SKILL_LINES equ 15

; skills_show: the second help page: what the skills do (H again)
skills_show:
        movem.l d0-d7/a0-a3,-(sp)
        bsr     clear_view
        move.w  #T_HELP2_TITLE,d0
        moveq   #2,d1
        moveq   #C_YEL,d2
        bsr     help_line
        move.w  #T_SKH_1,d4
        moveq   #SKILL_LINES-1,d5
.l      move.w  d4,d0
        moveq   #C_WHITE,d2
        cmp.w   #T_SKH_3,d4     ; the names of the roles in cyan
        beq.s   .h
        cmp.w   #T_SKH_7,d4
        beq.s   .h
        cmp.w   #T_SKH_9,d4
        bne.s   .w
.h      moveq   #C_CYAN,d2
.w      bsr     help_line
        addq.w  #1,d4
        dbra    d5,.l
        movem.l (sp)+,d0-d7/a0-a3
        rts

; plus_tag: a3 = cat, a1 = the status word, d0 = its column -> the word with
;           a "+" behind it if the cat has more than one state (a fallen
;           cat shows "Fallen" alone); an 8-letter word starts one column
;           earlier so that it stays on the screen
plus_tag:
        movem.l d1-d2/a0,-(sp)
        tst.w   p_hp(a3)
        ble.s   .e
        move.w  d0,d2           ; (the column: cat_flags keeps d2)
        bsr     cat_flags
        move.w  d0,d1
        subq.w  #1,d1
        and.w   d0,d1           ; two bits or more?
        move.w  d2,d0           ; (the column back)
        tst.w   d1
        beq.s   .e
        lea     v_buf(a5),a0
.cp     move.b  (a1)+,(a0)+
        bne.s   .cp
        move.b  #'+',-1(a0)
        clr.b   (a0)
        lea     v_buf(a5),a1
        move.l  a0,d1           ; a word of 8 letters (with the "+"):
        sub.l   a1,d1           ; one column to the left
        cmp.w   #8,d1
        blo.s   .e
        subq.w  #1,d0
.e      movem.l (sp)+,d1-d2/a0
        rts

; status_list: a3 = cat -> a1 = the short words of all its states joined
;              with "+" (in v_name: the sheet formats into v_buf)
status_list:
        movem.l d0-d3/a0,-(sp)
        bsr     cat_flags
        move.w  d0,d3
        lea     v_name(a5),a0
        moveq   #0,d2           ; 0 = the first word
        moveq   #0,d1           ; state number
.nx     btst    d1,d3
        beq.s   .skip
        tst.w   d2
        beq.s   .w
        move.b  #'+',(a0)+
.w      moveq   #T_PSTAT_POISON-T_PSTAT_SCRATCH,d0
        cmp.w   #1,d1
        beq.s   .word           ; poisoned
        moveq   #T_PSTAT_AFRAID-T_PSTAT_SCRATCH,d0
        cmp.w   #2,d1
        beq.s   .word
        moveq   #T_PSTAT_WORN-T_PSTAT_SCRATCH,d0
        cmp.w   #3,d1
        beq.s   .word
        move.w  p_bleed(a3),d0  ; bleeding: Scratch, Gash, Deep Wound
        subq.w  #1,d0
.word   add.w   #T_PSTAT_SCRATCH,d0
        movem.l d1-d3/a0,-(sp)
        bsr     text_get
        movem.l (sp)+,d1-d3/a0
.cp     move.b  (a1)+,(a0)+
        bne.s   .cp
        subq.l  #1,a0
        moveq   #1,d2
.skip   addq.w  #1,d1
        cmp.w   #4,d1
        blo.s   .nx
        lea     v_name(a5),a1
        movem.l (sp)+,d0-d3/a0
        rts

; sheet_show: the party sheet in the viewport (key C)
sheet_show:
        movem.l d0-d7/a0-a3,-(sp)
        bsr     clear_view
        lea     v_args(a5),a2
        moveq   #1,d6           ; y
        move.w  #T_SHEET_TITLE,d0
        moveq   #C_YEL,d2
        bsr     .line
        addq.w  #1,d6
        lea     v_party(a5),a3
        moveq   #NPARTY-1,d7
.cat    move.w  p_name(a3),d0   ; name, role, rank
        bsr     text_get
        move.l  a1,(a2)
        move.w  p_role(a3),d0
        bsr     text_get
        move.l  a1,4(a2)
        move.w  p_rank(a3),d0
        add.w   d0,d0
        lea     rankname(pc),a0
        move.w  0(a0,d0.w),d0
        bsr     text_get
        move.l  a1,8(a2)
        move.w  #T_SHEET_NAME,d0
        moveq   #C_WHITE,d2
        bsr     .line
        moveq   #0,d0           ; hit points, XP (and the XP of the next
        move.w  p_hp(a3),d0     ; rank), status
        move.l  d0,(a2)
        move.w  p_hpmax(a3),d0
        move.l  d0,4(a2)
        move.w  p_xp(a3),d0
        move.l  d0,8(a2)
        lea     12(a2),a0
        move.w  #T_SHEET_HP_MAX,d4 ; top rank: the line without "next"
        move.w  p_rank(a3),d0
        cmp.w   #NRANKS-1,d0
        bhs.s   .top
        add.w   d0,d0
        lea     rankxp+2(pc),a1
        moveq   #0,d1
        move.w  0(a1,d0.w),d1
        move.l  d1,(a0)+
        move.w  #T_SHEET_HP,d4
.top    bsr     cat_status      ; the status (red unless fine) as
        moveq   #C_WHITE,d2     ; the last argument
        tst.w   d0
        beq.s   .ok
        moveq   #C_RED,d2
.ok     add.w   #T_STATUS_OK,d0
        bsr     text_get
        tst.w   p_hp(a3)        ; more than one state: all of them
        ble.s   .one
        movem.l d0/a0,-(sp)
        bsr     cat_flags
        move.w  d0,d1
        subq.w  #1,d1
        and.w   d0,d1
        movem.l (sp)+,d0/a0
        beq.s   .one
        bsr     status_list
.one    move.l  a1,(a0)
        move.w  d4,d0
        bsr     .line
        moveq   #0,d0           ; attack, defence, speed, find
        move.w  p_atk(a3),d0
        move.l  d0,(a2)
        move.w  p_def(a3),d0
        move.l  d0,4(a2)
        move.w  p_spd(a3),d0
        move.l  d0,8(a2)
        move.w  p_find(a3),d0
        move.l  d0,12(a2)
        move.w  #T_SHEET_STATS,d0
        moveq   #C_CYAN,d2
        bsr     .line
        move.w  p_gear(a3),d0   ; gear on the same line from column 32
        beq.s   .ng             ; (the stats line has at most 31 characters,
        bsr     item_rec        ; an item name at most 16)
        move.w  i_name(a0),d0
        bsr     text_get
        moveq   #32,d0
        move.w  d6,d1
        subq.w  #LINE_H,d1
        moveq   #C_YEL,d2
        moveq   #C_BLACK,d3
        bsr     pdraw
.ng
        moveq   #0,d0           ; moss
        move.w  p_fen(a3),d0
        move.l  d0,(a2)
        move.w  p_dry(a3),d0
        move.l  d0,4(a2)
        move.w  p_glow(a3),d0
        move.l  d0,8(a2)
        move.w  p_mosscap(a3),d0
        move.l  d0,12(a2)
        move.w  #T_SHEET_MOSS,d0
        moveq   #C_GREEN,d2
        bsr     .line
        addq.w  #1,d6
        lea     p_size(a3),a3
        dbra    d7,.cat
        movem.l (sp)+,d0-d7/a0-a3
        rts
.line   bsr     text_fmt        ; d0 = text id, d2 = ink, at line d6
        moveq   #1,d0
        move.w  d6,d1
        moveq   #C_BLACK,d3
        bsr     pdraw
        addq.w  #LINE_H,d6
        rts

; pack_show: the pack page in the viewport (key I): the items in two
;            columns, who wears what, the moss of the whole party
pack_show:
        movem.l d0-d7/a0-a4,-(sp)
        bsr     clear_view
        lea     v_args(a5),a2
        move.w  #T_PACK_TITLE,d0
        bsr     text_get
        moveq   #1,d0
        moveq   #1,d1
        moveq   #C_YEL,d2
        moveq   #C_BLACK,d3
        bsr     pdraw
        lea     v_pack(a5),a3   ; slots in use (a slot: item, count)
        moveq   #0,d7
        moveq   #PACK_SLOTS-1,d0
.cnt    tst.b   (a3)
        beq.s   .c1
        addq.w  #1,d7
.c1     addq.l  #2,a3
        dbra    d0,.cnt
        move.l  d7,(a2)         ; "(n of 12)" top right
        move.l  #PACK_SLOTS,4(a2)
        move.w  #T_PACK_USED,d0
        bsr     text_fmt
        moveq   #36,d0
        moveq   #1,d1
        moveq   #C_WHITE,d2
        bsr     pdraw
        moveq   #1+LINE_H+2,d6  ; y of the item lines
        tst.w   d7
        bne.s   .items
        move.w  #T_NOTHING,d0
        bsr     text_get
        moveq   #1,d0
        move.w  d6,d1
        bsr     pdraw
        bra.s   .worn
.items  lea     v_pack(a5),a3
        moveq   #0,d5           ; item number on the page
        moveq   #PACK_SLOTS-1,d4
.it     moveq   #0,d0
        move.b  (a3),d0
        beq.s   .inx
        bsr     item_rec        ; "<item> x<n>"
        move.w  i_name(a0),d0
        bsr     text_get
        move.l  a1,(a2)
        moveq   #0,d0
        move.b  1(a3),d0
        move.l  d0,4(a2)
        move.w  #T_MENU_COUNT,d0
        bsr     text_fmt
        moveq   #1,d0           ; two columns: 1 and 24
        btst    #0,d5
        beq.s   .col
        moveq   #24,d0
.col    move.w  d5,d1
        lsr.w   #1,d1
        mulu    #LINE_H,d1
        add.w   d6,d1
        moveq   #C_CYAN,d2
        bsr     pdraw
        addq.w  #1,d5
.inx    addq.l  #2,a3
        dbra    d4,.it
.worn   moveq   #1+LINE_H+2+PACK_SLOTS/2*LINE_H+3,d6 ; who wears what
        move.w  #T_WORN,d0      ; heading, or "Worn: nothing" if no cat
        lea     v_party(a5),a3  ; wears anything
        moveq   #NPARTY-1,d4
.any    tst.w   p_gear(a3)
        bne.s   .wt
        lea     p_size(a3),a3
        dbra    d4,.any
        move.w  #T_WORN_NONE,d0
.wt     bsr     text_get
        moveq   #1,d0
        move.w  d6,d1
        moveq   #C_WHITE,d2
        bsr     pdraw
        addq.w  #LINE_H,d6
        lea     v_party(a5),a3
        moveq   #NPARTY-1,d4
.cat    move.w  p_gear(a3),d0
        beq.s   .cnx
        bsr     item_rec        ; "<cat>: <item>"
        move.w  i_name(a0),d0
        bsr     text_get
        move.l  a1,4(a2)
        move.w  p_name(a3),d0
        bsr     text_get
        move.l  a1,(a2)
        move.w  #T_WORN_BY,d0
        bsr     text_fmt
        moveq   #2,d0
        move.w  d6,d1
        moveq   #C_YEL,d2
        bsr     pdraw
        addq.w  #LINE_H,d6
.cnx    lea     p_size(a3),a3
        dbra    d4,.cat
        addq.w  #3,d6           ; the moss of all cats together
        moveq   #0,d0
        moveq   #0,d1
        moveq   #0,d2
        lea     v_party(a5),a3
        moveq   #NPARTY-1,d4
.moss   add.w   p_fen(a3),d0
        add.w   p_dry(a3),d1
        add.w   p_glow(a3),d2
        lea     p_size(a3),a3
        dbra    d4,.moss
        move.l  d0,(a2)
        move.l  d1,4(a2)
        move.l  d2,8(a2)
        add.w   d1,d0
        add.w   d2,d0
        tst.w   d0
        seq     d0              ; none at all: "Moss: none"
        and.w   #T_PACK_NOMOSS-T_PACK_MOSS,d0
        add.w   #T_PACK_MOSS,d0
        bsr     text_fmt
        moveq   #1,d0
        move.w  d6,d1
        moveq   #C_GREEN,d2
        moveq   #C_BLACK,d3
        bsr     pdraw
        movem.l (sp)+,d0-d7/a0-a4
        rts

; hp_bar: d0 = column, d1 = y, d2 = hit points, d3 = maximum
;         green above 1/2, yellow above 1/4, red below
hp_bar:
        movem.l d0-d6,-(sp)
        moveq   #C_RED,d4
        moveq   #0,d6           ; filled segments
        tst.w   d2
        ble.s   .draw
        move.w  d2,d5           ; colour: 2 hp > max: green,
        add.w   d5,d5           ; 4 hp > max: yellow, else red
        cmp.w   d3,d5
        bls.s   .c1
        moveq   #C_GREEN,d4
        bra.s   .c2
.c1     add.w   d5,d5
        cmp.w   d3,d5
        bls.s   .c2
        moveq   #C_YEL,d4
.c2     mulu    #BAR_W,d2       ; segments, rounded up
        moveq   #0,d5
        move.w  d3,d5
        subq.l  #1,d5
        add.l   d5,d2
        divu    d3,d2
        move.w  d2,d6
        cmp.w   #BAR_W,d6
        bls.s   .draw
        moveq   #BAR_W,d6
.draw   moveq   #BAR_H,d3       ; the filled part, then the rest black
        move.w  d6,d2
        beq.s   .rest
        bsr     fill_rect
.rest   add.w   d6,d0
        moveq   #BAR_W,d2
        sub.w   d6,d2
        beq.s   .e
        moveq   #C_BLACK,d4
        bsr     fill_rect
.e      movem.l (sp)+,d0-d6
        rts

; pdraw: a1 = zero-terminated string, d0 = column (screen word), d1 = y,
;        d2 = ink, d3 = paper; one character per word, stops at the
;        right screen edge
; The font (font.inc, tools/fontc.py) has FONT_ROWS bytes per glyph,
; one byte per row with 3 pixels in bits 2-0 (pixel 3 of the word stays
; paper: the gap); fontexp turns such a byte into the Mode 8 mask of
; those pixels (all their bits), so a row is
; (ink & mask) | (paper & ~mask). colw holds the colours as
; words with all 4 pixels set.
pdraw:
        movem.l d0-d7/a0-a3,-(sp)
        lea     colw(pc),a2
        add.w   d2,d2
        move.w  0(a2,d2.w),d2   ; ink word
        add.w   d3,d3
        move.w  0(a2,d3.w),d3   ; paper word
        moveq   #LINEB/2,d7
        sub.w   d0,d7           ; characters until the right edge
        lea     SCREEN,a0       ; a0 = screen word of the first character
        mulu    #LINEB,d1
        add.l   d1,a0
        add.w   d0,d0
        add.w   d0,a0
        lea     fontexp(pc),a3
.ch     moveq   #0,d4
        move.b  (a1)+,d4
        beq.s   .e
        subq.w  #1,d7
        bmi.s   .e
        sub.w   #32,d4          ; the font starts at the space; unknown
        bcs.s   .unk            ; characters become '?'
        cmp.w   #FONT_N,d4
        blo.s   .ok
.unk    moveq   #'?'-32,d4
.ok     mulu    #FONT_ROWS,d4
        lea     font(pc),a2
        add.w   d4,a2
        moveq   #FONT_ROWS-1,d5
.row    moveq   #0,d4
        move.b  (a2)+,d4
        add.w   d4,d4
        move.w  0(a3,d4.w),d4   ; pixel mask of the glyph row
        move.w  d4,d6
        and.w   d2,d6
        not.w   d4
        and.w   d3,d4
        or.w    d6,d4
        move.w  d4,(a0)
        lea     LINEB(a0),a0
        dbra    d5,.row
        move.w  d3,(a0)         ; empty line below
        lea     2-FONT_ROWS*LINEB(a0),a0 ; next word, back to the top line
        bra.s   .ch
.e      movem.l (sp)+,d0-d7/a0-a3
        rts
