;=====================================================================
; Level memory, save and load, the game menu (included by hum.asm)
;
; For every level the party has been on, v_lvstore keeps what changed
; against its file (LVDELTA bytes): the cells seen (one bit each), the
; open doors, the flags of the events, the group table and, for the
; progress, the marks found and mini-bosses beaten. Entering the level
; again loads its file and puts the changes back. A save file hum_svN
; holds the party, the pack, where the party is and every kept level:
;   'HSG1', length.l, SAVE_VER.w, level.w, pos.w, dir.w, steps.w,
;   kept levels.w (bit n = level n), progress.w (%), party, names, pack,
;   deepest level.w, story flags.w, seed.w, the kept levels in ascending order (LVDELTA each)
;=====================================================================
SAVE_VER   equ  5
SAVE_SLOTS equ  3
SAVE_FIX   equ  SAVE_HEAD+NPARTY*p_size+NPARTY*NAME_LEN+2*PACK_SLOTS+6
SAVE_MAX   equ  SAVE_FIX+LVSLOTS*LVDELTA
SAVE_MAGIC equ  'HSG1'
IO_DELET   equ  $04
FS_RENAME  equ  $4a               ; QDOS: rename an open file
SLOT_TEMP  equ  36               ; 'T': the file hum_svT a save is written to first
GM_CONTINUE equ 0               ; game menu lines
GM_SAVE    equ  1
GM_LOAD    equ  2
GM_SOUND   equ  3
GM_ASAVE   equ  4
GM_QUIT    equ  5

; lv_slot: d0 = level -> a0 = its place in v_lvstore
lv_slot:
        move.l  d0,-(sp)
        and.l   #$ffff,d0
        mulu    #LVDELTA,d0
        lea     v_lvstore(a5),a0
        add.l   d0,a0
        move.l  (sp)+,d0
        rts

; lv_keep: what changed in the level in v_map into its place in v_lvstore
lv_keep:
        movem.l d0-d4/a0-a3,-(sp)
        tst.w   v_inlv(a5)
        beq     .e
        move.w  v_level(a5),d0
        bsr.s   lv_slot         ; a0 = delta
        lea     v_map(a5),a1
        move.l  a0,a2           ; cells seen: one bit each
        moveq   #128-1,d0
.sb     moveq   #0,d1
        moveq   #7,d2
.sbit   btst    #CELL_SEEN,(a1)+
        beq.s   .s0
        bset    d2,d1
.s0     dbra    d2,.sbit
        move.b  d1,(a2)+
        dbra    d0,.sb
        lea     LVD_DOORS+2(a0),a2 ; open doors
        lea     v_map(a5),a1
        moveq   #0,d1           ; count
        moveq   #0,d0           ; cell
.dr     moveq   #CELL_TYPE,d2
        and.b   0(a1,d0.w),d2
        cmp.b   #CT_DOOR_OPEN,d2
        bne.s   .d1
        cmp.w   #LVD_NDOORS,d1
        bhs.s   .d1
        move.w  d0,(a2)+
        addq.w  #1,d1
.d1     addq.w  #1,d0
        cmp.w   #32*32,d0
        blo.s   .dr
        move.w  d1,LVD_DOORS(a0)
        lea     v_map+LV_EVENT(a5),a1 ; event flags; marks found
        lea     LVD_EVENTS+2(a0),a2 ; (one byte per event, in the order of
        moveq   #0,d1           ; the level file: new events only at the
        moveq   #0,d3           ; end, so that old saves still fit)
.ev     cmp.b   #EV_END,EV_X(a1)
        beq.s   .evx
        move.b  EV_FLAGS(a1),(a2)+
        cmp.b   #EV_MARK,EV_TYPE(a1)
        bne.s   .e1
        btst    #0,EV_FLAGS(a1)
        beq.s   .e1
        addq.w  #1,d3
.e1     addq.w  #1,d1
        addq.l  #EV_SIZE,a1
        bra.s   .ev
.evx    move.w  d1,LVD_EVENTS(a0)
        move.w  d3,LVD_MARKS(a0)
        move.w  v_map+LV_GROUPS(a5),d0 ; the group table; bosses beaten
        lea     v_map(a5),a1
        add.w   d0,a1
        lea     LVD_GROUPS(a0),a2
        lea     enemytab(pc),a3
        moveq   #0,d3
.gr     move.b  (a1),d0         ; copy every group (place, mode, flags);
        cmp.b   #G_END,d0       ; count the beaten mini-bosses
        beq.s   .grx
        btst    #GF_GONE,G_FLAGS(a1)
        beq.s   .g1
        moveq   #0,d2
        move.b  G_TYPE(a1),d2
        mulu    #e_size,d2
        tst.w   e_boss(a3,d2.w)
        beq.s   .g1
        addq.w  #1,d3
.g1     moveq   #G_SIZE-1,d2
.gc     move.b  (a1)+,(a2)+
        dbra    d2,.gc
        bra.s   .gr
.grx    move.b  #G_END,(a2)
        move.w  d3,LVD_BOSSES(a0)
        move.w  v_level(a5),d0  ; level kept
        move.w  v_lvok(a5),d1
        bset    d0,d1
        move.w  d1,v_lvok(a5)
.e      movem.l (sp)+,d0-d4/a0-a3
        rts

; lv_fetch: d0 = level -> EQ = it was kept: its file is loaded into v_map
;           and the changes are put back
lv_fetch:
        movem.l d0-d4/a0-a2,-(sp)
        move.w  v_lvok(a5),d1
        btst    d0,d1
        beq     .no
        bsr     level_load      ; (d0 = error code)
        bne     .no
        move.l  (sp),d0         ; the level again
        bsr     lv_slot         ; a0 = delta
        lea     v_map(a5),a1    ; cells seen
        move.l  a0,a2
        moveq   #128-1,d0
.sb     move.b  (a2)+,d1
        moveq   #7,d2
.sbit   btst    d2,d1
        beq.s   .s0
        bset    #CELL_SEEN,(a1)
.s0     addq.l  #1,a1
        dbra    d2,.sbit
        dbra    d0,.sb
        lea     v_map(a5),a1    ; open doors
        lea     LVD_DOORS(a0),a2
        move.w  (a2)+,d1
        bra.s   .dn
.dl     move.w  (a2)+,d0
        and.b   #~CELL_TYPE,0(a1,d0.w)
        or.b    #CT_DOOR_OPEN,0(a1,d0.w)
.dn     dbra    d1,.dl
        lea     v_map+LV_EVENT(a5),a1 ; event flags (only as many as the
        lea     LVD_EVENTS+2(a0),a2 ; delta holds: events added to the file
        move.w  LVD_EVENTS(a0),d3 ; since the save keep their fresh flags)
.ev     tst.w   d3
        beq.s   .evx
        cmp.b   #EV_END,EV_X(a1)
        beq.s   .evx
        move.b  (a2)+,EV_FLAGS(a1)
        subq.w  #1,d3
        addq.l  #EV_SIZE,a1
        bra.s   .ev
.evx    lea     v_map(a5),a1    ; groups: off the map, the kept table, on
        move.w  #32*32-1,d0
.gb     bclr    #CELL_GROUP,(a1)+
        dbra    d0,.gb
        move.w  v_map+LV_GROUPS(a5),d0
        lea     v_map(a5),a1
        add.w   d0,a1
        lea     LVD_GROUPS(a0),a2
.gr     move.b  (a2),d0
        cmp.b   #G_END,d0
        beq.s   .ok
        move.b  G_MODE(a1),d2   ; the mode the level file has now
        moveq   #G_SIZE-1,d1
.gc     move.b  (a2)+,(a1)+
        dbra    d1,.gc
        cmp.b   #GM_FLUTTER,G_MODE-G_SIZE(a1) ; flutter never changes in
        bne.s   .gf             ; play, so a saved flutterer takes the
        move.b  d2,G_MODE-G_SIZE(a1) ; file's mode (v1.8: an owl pair guards)
.gf     btst    #GF_GONE,G_FLAGS-G_SIZE(a1)
        bne.s   .gr
        moveq   #0,d0
        move.b  G_Y-G_SIZE(a1),d0
        lsl.w   #5,d0
        moveq   #0,d1
        move.b  G_X-G_SIZE(a1),d1
        add.w   d1,d0
        lea     v_map(a5),a0    ; (the delta pointer is not needed any more)
        bset    #CELL_GROUP,0(a0,d0.w)
        bra.s   .gr
.ok     lea     v_map(a5),a0    ; groups added to the level file after the
.new    cmp.b   #G_END,(a1)     ; save was made follow in the table as the
        beq.s   .done           ; file has them: on the map too
        btst    #GF_GONE,G_FLAGS(a1)
        bne.s   .nn
        moveq   #0,d0
        move.b  G_Y(a1),d0
        lsl.w   #5,d0
        moveq   #0,d1
        move.b  G_X(a1),d1
        add.w   d1,d0
        bset    #CELL_GROUP,0(a0,d0.w)
.nn     addq.l  #G_SIZE,a1
        bra.s   .new
.done   movem.l (sp)+,d0-d4/a0-a2
        move    #4,ccr          ; EQ
        rts
.no     movem.l (sp)+,d0-d4/a0-a2
        move    #0,ccr          ; NE
        rts

; lv_count: -> d1 = number of kept levels
lv_count:
        movem.l d0/d2,-(sp)
        moveq   #0,d1
        move.w  v_lvok(a5),d2
        moveq   #15,d0
.l      btst    d0,d2
        beq.s   .n
        addq.w  #1,d1
.n      dbra    d0,.l
        movem.l (sp)+,d0/d2
        rts

; fwrite: a0 = channel, a1 = source, d4.l = number of bytes -> EQ = ok
fwrite:
        movem.l d1-d4/a1-a2,-(sp)
.chunk  move.l  d4,d2           ; IO.SSTRG takes a word length: chunks
        cmp.l   #$4000,d2       ; of at most 16K
        bls.s   .n
        move.l  #$4000,d2
.n      move.l  a1,a2           ; trap #3 changes a1
        moveq   #IO_SSTRG,d0
        moveq   #-1,d3
        trap    #3
        tst.l   d0
        bne.s   .e
        and.l   #$ffff,d1       ; d1 = bytes written
        move.l  a2,a1
        add.l   d1,a1
        sub.l   d1,d4
        bne.s   .chunk
.e      movem.l (sp)+,d1-d4/a1-a2
        tst.l   d0
        rts

; save_open: d0 = slot 1-3, d3 = 1 to read, 2 to write a new file
;            -> d0 = error (EQ = ok), a0 = channel
save_open:
        movem.l d1-d4/a1-a3,-(sp)
        bsr.s   save_name
        bsr     file_open
        movem.l (sp)+,d1-d4/a1-a3
        tst.l   d0
        rts

; save_name: d0 = slot (SLOT_TEMP: the temporary file) -> a2 = v_svn, its name
save_name:
        movem.l d1/a0-a1,-(sp)
        lea     svname(pc),a0   ; 'hum_sv0' with the slot as last digit
        lea     v_svn(a5),a2
        move.l  a2,a1
        moveq   #2+7-1,d1
.cp     move.b  (a0)+,(a1)+
        dbra    d1,.cp
        add.b   d0,-1(a1)
        movem.l (sp)+,d1/a0-a1
        rts

; save_delete: d0 = slot: the file is deleted (errors do not matter)
save_delete:
        movem.l d0-d4/a0-a3,-(sp)
        bsr.s   save_name
        move.w  v_dev(a5),d4
        lea     v_name(a5),a3
        bsr     dev_name
        moveq   #IO_DELET,d0
        moveq   #-1,d1
        trap    #2
        movem.l (sp)+,d0-d4/a0-a3
        rts

; save_replace: d0 = slot: the finished temporary file replaces that slot's
;               file (the old one is deleted, the temporary one renamed)
;               -> EQ = done
save_replace:
        movem.l d1-d4/a0-a2,-(sp)
        move.w  d0,d4
        bsr.s   save_delete     ; the old file away
        lea     svname(pc),a0   ; the new name (no device) in v_args
        lea     v_args(a5),a1
        moveq   #2+7-1,d1
.cp     move.b  (a0)+,(a1)+
        dbra    d1,.cp
        add.b   d4,-1(a1)
        moveq   #SLOT_TEMP,d0
        moveq   #0,d3
        bsr     save_open       ; the temporary file (old, exclusive), to rename it
        bne.s   .e
        lea     v_args(a5),a1
        moveq   #FS_RENAME,d0
        moveq   #-1,d3
        trap    #3
        move.l  d0,d4
        moveq   #IO_CLOSE,d0
        trap    #2
        move.l  d4,d0
.e      movem.l (sp)+,d1-d4/a0-a2
        tst.l   d0
        rts

; file_open: a2 = QDOS file name, d3 = 1 to read, 2 to write a new file;
;            on the device the game came from -> d0 = error, a0 = channel
file_open:
        movem.l d1-d4/a1-a3,-(sp)
        move.w  v_dev(a5),d4    ; a0 = a3 = device + name in v_name
        lea     v_name(a5),a3
        bsr     dev_name
        cmp.w   #2,d3
        bne.s   .open
        moveq   #IO_DELET,d0    ; a new file: away with the old one
        moveq   #-1,d1
        trap    #2
        move.l  a3,a0
        moveq   #2,d3           ; (the trap may change d3)
.open   moveq   #IO_OPEN,d0
        moveq   #-1,d1
        trap    #2
        movem.l (sp)+,d1-d4/a1-a3
        tst.l   d0
        rts

; game_save: d0 = slot -> EQ = saved. The file is written as hum_svT first
;            and then takes the place of the old one: a failure while
;            writing leaves the old save alone. If that does not work (no
;            second file, no rename) the file is written the old way.
game_save:
        movem.l d1-d6/a0-a2,-(sp)
        move.w  d0,d6           ; slot
        bsr     progress        ; (keeps the current level too) -> d0 = %
        move.w  d0,d5
        moveq   #SLOT_TEMP,d0
        moveq   #2,d3
        bsr     save_open
        bne.s   .direct         ; no temporary file: write the file itself
        bsr.s   save_write
        bne.s   .tfail
        move.w  d6,d0
        bsr     save_replace
        beq.s   .e
        ifd     NOFALLBACK      ; test: an error instead of the old way
        moveq   #-1,d0
        bra.s   .e
        endc
        bra.s   .direct         ; (the old one may be gone: write it again)
.tfail  moveq   #SLOT_TEMP,d0   ; a write error: away with the part file,
        bsr     save_delete     ; the old save is untouched
        moveq   #-1,d0
        bra.s   .e
.direct move.w  d6,d0
        moveq   #2,d3
        bsr     save_open
        bne.s   .e
        bsr.s   save_write
        move.l  d0,-(sp)
        moveq   #SLOT_TEMP,d0
        bsr     save_delete
        move.l  (sp)+,d0
.e      movem.l (sp)+,d1-d6/a0-a2
        tst.l   d0
        rts

; save_write: a0 = the open channel, d5 = progress %: writes the whole save
;             and closes the channel -> d0 = error (EQ = ok)
save_write:
        movem.l d1-d6/a0-a2,-(sp)
        lea     v_shdr(a5),a1   ; header and where the party is
        ; 0 magic.l, 4 file length.l, 8 version, 10 level, 12 position,
        ; 14 facing, 16 steps, 18 kept levels (bits), 20 progress %
        move.l  #SAVE_MAGIC,(a1)
        bsr     lv_count
        mulu    #LVDELTA,d1
        add.l   #SAVE_FIX,d1
        move.l  d1,4(a1)
        move.w  #SAVE_VER,8(a1)
        move.w  v_level(a5),10(a1)
        move.w  v_pos(a5),12(a1)
        move.w  v_dir(a5),14(a1)
        move.w  v_steps(a5),16(a1)
        move.w  v_lvok(a5),18(a1)
        move.w  d5,20(a1)       ; progress
        moveq   #SAVE_HEAD,d4
        bsr     fwrite
        bne.s   .cl
        lea     v_party(a5),a1
        move.l  #NPARTY*p_size,d4
        bsr     fwrite
        bne.s   .cl
        lea     v_cname(a5),a1
        moveq   #NPARTY*NAME_LEN,d4
        bsr     fwrite
        bne.s   .cl
        lea     v_pack(a5),a1   ; pack, deepest level, story, seed
        moveq   #2*PACK_SLOTS+6,d4
        bsr     fwrite
        bne.s   .cl
        moveq   #0,d5           ; the kept levels, lowest first
.lv     move.w  v_lvok(a5),d1
        btst    d5,d1
        beq.s   .nx
        move.l  a0,a2           ; (a0 = the channel)
        move.w  d5,d0
        bsr     lv_slot
        move.l  a0,a1
        move.l  a2,a0
        move.l  #LVDELTA,d4
        bsr     fwrite
        bne.s   .cl
.nx     addq.w  #1,d5
        cmp.w   #LVSLOTS,d5
        blo.s   .lv
        moveq   #0,d0
.cl     move.l  d0,d4           ; (a write error, else the error of closing)
        moveq   #IO_CLOSE,d0
        trap    #2
        tst.l   d4
        beq.s   .e
        move.l  d4,d0
.e      movem.l (sp)+,d1-d6/a0-a2
        tst.l   d0
        rts

; save_head: d0 = slot -> EQ = v_shdr holds the header of a good save
save_head:
        movem.l d1-d4/a0-a1,-(sp)
        moveq   #1,d3
        bsr     save_open
        bne.s   .e
        lea     v_shdr(a5),a1
        moveq   #SAVE_HEAD,d4
        bsr     fread
        move.l  d0,d4
        moveq   #IO_CLOSE,d0
        trap    #2
        move.l  d4,d0
        bne.s   .e
        moveq   #-1,d0          ; magic and version must fit
        lea     v_shdr(a5),a1
        cmp.l   #SAVE_MAGIC,(a1)
        bne.s   .e
        cmp.w   #SAVE_VER,8(a1)
        bne.s   .e
        moveq   #0,d0
.e      movem.l (sp)+,d1-d4/a0-a1
        tst.l   d0
        rts

; game_load: d0 = slot -> d0 = 0 loaded, 1 no save, -1 damaged.
;   The whole file is read into the wall set buffer and checked there (header,
;   position, level bits, door, event and group tables); only then it is
;   copied into the game, so a bad file changes nothing but the wall set,
;   which is loaded again.
game_load:
        movem.l d1-d6/a0-a3,-(sp)
        move.w  d0,d5
        bsr     save_head
        beq.s   .open
        moveq   #1,d0           ; no (usable) save
        bra     .e
.open   move.w  d5,d0
        moveq   #1,d3
        bsr     save_open
        bne     .bad0
        lea     v_shdr(a5),a1   ; the header once more, then check it
        moveq   #SAVE_HEAD,d4
        bsr     fread
        bne     .badc
        lea     v_shdr(a5),a1
        move.w  18(a1),d1       ; the kept levels: only levels 0..LVSLOTS-1
        move.w  d1,d2
        and.w   #~((1<<LVSLOTS)-1),d2
        bne     .badc
        move.w  d1,-(sp)        ; length must match the kept levels
        move.w  v_lvok(a5),-(sp) ; (lv_count counts v_lvok: the save's
        move.w  d1,v_lvok(a5)   ; bits for a moment)
        bsr     lv_count
        move.w  (sp)+,v_lvok(a5)
        mulu    #LVDELTA,d1
        add.l   #SAVE_FIX,d1
        move.w  (sp)+,d2        ; kept levels of the save
        cmp.l   4(a1),d1
        bne     .badc
        move.w  10(a1),d0       ; its level is one of them and has a file
        cmp.w   #LVSLOTS,d0
        bhs     .badc
        btst    d0,d2
        beq     .badc
        cmp.w   #32*32,12(a1)   ; position and facing
        bhs     .badc
        cmp.w   #4,14(a1)
        bhs     .badc
        bsr     level_exists
        bne     .badc
        lea     v_walls(a5),a1  ; the rest of the file into the scratch buffer
        move.l  d1,d4
        sub.l   #SAVE_HEAD,d4
        bsr     fread
        bne     .badr
        move.l  d0,d4
        moveq   #IO_CLOSE,d0
        trap    #2
        lea     v_walls(a5),a3  ; the pack: item numbers must exist
        lea     NPARTY*p_size+NPARTY*NAME_LEN(a3),a0
        moveq   #PACK_SLOTS-1,d0
.pk     cmp.b   #IT_RUSTY_KEY,(a0)
        bhi     .badw
        addq.l  #2,a0
        dbra    d0,.pk
        lea     v_walls(a5),a3  ; check the level changes in the buffer
        lea     NPARTY*p_size+NPARTY*NAME_LEN+2*PACK_SLOTS+6(a3),a2
        moveq   #0,d5
.chk    btst    d5,d2
        beq.s   .c2
        move.w  LVD_DOORS(a2),d0 ; doors: a count and cells
        cmp.w   #LVD_NDOORS,d0
        bhi     .badw
        lea     LVD_DOORS+2(a2),a0
        bra.s   .d1
.d0     cmp.w   #32*32,(a0)+
        bhs     .badw
.d1     dbra    d0,.d0
        cmp.w   #64,LVD_EVENTS(a2) ; events: the flags kept
        bhi     .badw
        lea     LVD_GROUPS(a2),a0 ; groups: cells on the map, end mark
        moveq   #16,d0
.g      cmp.b   #G_END,(a0)
        beq.s   .cn
        cmp.b   #NENEMY,G_TYPE(a0) ; (an enemy type that exists)
        bhs     .badw
        cmp.b   #32,G_X(a0)
        bhs     .badw
        cmp.b   #32,G_Y(a0)
        bhs     .badw
        addq.l  #G_SIZE,a0
        dbra    d0,.g
        bra     .badw           ; (no end mark)
.cn     lea     LVDELTA(a2),a2  ; (the next kept level)
.c2     addq.w  #1,d5
        cmp.w   #LVSLOTS,d5
        blo.s   .chk
        lea     v_walls(a5),a0  ; fine: into the game
        lea     v_party(a5),a1
        move.l  #NPARTY*p_size,d4
        bsr     mcopy
        bsr     roles_set       ; (text ids may have moved since the save)
        lea     v_cname(a5),a1
        move.l  #NPARTY*NAME_LEN,d4
        bsr     mcopy
        lea     v_pack(a5),a1   ; pack, deepest level, story, seed
        moveq   #2*PACK_SLOTS+6,d4
        bsr     mcopy
        moveq   #0,d5           ; the kept levels
.lv     btst    d5,d2
        beq.s   .nx
        move.l  a0,a3
        move.w  d5,d0
        bsr     lv_slot
        move.l  a0,a1
        move.l  a3,a0
        move.l  #LVDELTA,d4
        bsr     mcopy
.nx     addq.w  #1,d5
        cmp.w   #LVSLOTS,d5
        blo.s   .lv
        lea     v_shdr(a5),a1   ; take over where the party is
        move.w  10(a1),d0
        move.w  12(a1),v_pos(a5)
        move.w  14(a1),v_dir(a5)
        move.w  16(a1),v_steps(a5)
        move.w  d2,v_lvok(a5)
        clr.w   v_inlv(a5)
        bsr     lv_fetch        ; its level into v_map
        beq.s   .fetched
        move.w  v_level(a5),d0  ; (its file was checked: a clear stop, not a
        move.w  #T_NO_LEVEL,d1  ; game of mixed data)
        bra     level_fatal
.fetched move.w #1,v_inlv(a5)
        clr.w   v_wsnum(a5)     ; and that level's pictures
        clr.w   v_ssnum(a5)
        bsr     level_sets
        clr.w   v_page(a5)
        clr.w   v_sneak(a5)     ; what the file does not hold starts as in a
        clr.w   v_humc(a5)      ; new game (they are only phases and timers)
        clr.w   v_regen(a5)
        clr.w   v_slow(a5)
        move.w  #TRACK_STEPS,v_track(a5)
        moveq   #0,d0
        bra.s   .e
.badr   moveq   #IO_CLOSE,d0    ; a read error: the file is still open
        trap    #2
.badw   clr.w   v_wsnum(a5)     ; the wall set buffer was used: load it again
        tst.w   v_inlv(a5)
        beq.s   .bad0
        bsr     level_sets
        bra.s   .bad0
.badc   moveq   #IO_CLOSE,d0
        trap    #2
.bad0   moveq   #-1,d0
.e      movem.l (sp)+,d1-d6/a0-a3
        tst.l   d0
        rts

; mcopy: a0 = source, a1 = destination, d4.l = bytes -> a0 behind the source
mcopy:  move.b  (a0)+,(a1)+
        subq.l  #1,d4
        bne.s   mcopy
        rts

; roles_set: every cat's role again from partyinit (the role is a text
;            id; a save made with older texts would point elsewhere)
roles_set:
        movem.l d0/a0-a1,-(sp)
        lea     partyinit+p_role(pc),a0
        lea     v_party+p_role(a5),a1
        moveq   #NPARTY-1,d0
.r      move.w  (a0),(a1)
        lea     p_size(a0),a0
        lea     p_size(a1),a1
        dbra    d0,.r
        movem.l (sp)+,d0/a0-a1
        rts

; slot_menu: d0 = title text id -> d0 = slot, -1 = cancelled. Saving:
;            slots 1-3; loading: the two automatic saves first (the newest
;            on top), then 1-3
AUTO2      equ  4               ; the second automatic save (hum_sv4)
slot_menu:
        movem.l d1-d6/a0-a3,-(sp)
        move.w  d0,d5
        bsr     menu_clear
        lea     v_slots(a5),a3  ; the slot of every line ($ff = end)
        cmp.w   #T_GM_LOAD,d5
        bne.s   .own
        moveq   #0,d0
        moveq   #AUTO2,d1
        tst.w   v_aslot(a5)     ; AUTO2 is the newest: first
        beq.s   .a1
        exg     d0,d1
.a1     move.b  d0,(a3)+
        move.b  d1,(a3)+
.own    moveq   #1,d0
.o      move.b  d0,(a3)+
        addq.w  #1,d0
        cmp.w   #SAVE_SLOTS,d0
        bls.s   .o
        st      (a3)
        lea     v_slots(a5),a3
        lea     v_args(a5),a2
.line   moveq   #0,d4
        move.b  (a3)+,d4
        cmp.b   #$ff,d4
        beq.s   .run
        moveq   #1,d6           ; d6 = number shown: slot, or 1/2 for auto
        tst.w   d4
        beq.s   .n1
        moveq   #2,d6
        cmp.w   #AUTO2,d4
        beq.s   .n1
        move.w  d4,d6
.n1     move.l  d6,(a2)
        move.w  d4,d0           ; used: "<n>: level x, y% done"
        bsr     save_head
        bne.s   .empty
        moveq   #0,d0
        move.w  v_shdr+10(a5),d0
        move.l  d0,4(a2)
        move.w  v_shdr+20(a5),d0
        move.l  d0,8(a2)
        move.w  #T_SLOT_USED,d0
        bra.s   .auto
.empty  move.w  #T_SLOT_EMPTY,d0
.auto   tst.w   d4              ; the automatic saves: their own lines
        beq.s   .au
        cmp.w   #AUTO2,d4
        bne.s   .add
.au     add.w   #T_SLOT_AUTO-T_SLOT_USED,d0 ; (USED, EMPTY, AUTO, NOAUTO)
.add    bsr     text_fmt
        bsr     menu_add
        bra.s   .line
.run    move.w  d5,d0
        bsr     text_get
        bsr     menu_run
        tst.w   d0
        bmi.s   .e
        lea     v_slots(a5),a3
        move.b  0(a3,d0.w),d0
        ext.w   d0
.e      movem.l (sp)+,d1-d6/a0-a3
        rts

; autosave: d0 = why (AS_LEVEL, AS_FIGHT, AS_STEPS): saves into the older
;           of the two automatic slots if the setting (v_asave) asks for
;           it: AS_LEVEL always (unless AS_OFF), the others when chosen
AS_LEVEL   equ  0               ; v_asave: on a new level only
AS_FIGHT   equ  1               ; ... and after every won fight
AS_STEPS   equ  2               ; ... and every AS_EVERY steps
AS_OFF     equ  3               ; never
AS_EVERY   equ  100
autosave:
        movem.l d0-d1/a2,-(sp)
        move.w  v_asave(a5),d1
        cmp.w   #AS_OFF,d1
        beq.s   .e
        tst.w   d0              ; AS_LEVEL: always; else only if it is
        beq.s   .do             ; the chosen setting
        cmp.w   d0,d1
        bne.s   .e
.do     clr.w   v_asteps(a5)
        bchg    #0,v_aslot+1(a5) ; the other slot this time
        moveq   #0,d0           ; v_aslot 0: slot 0 (Auto 1), 1: AUTO2
        tst.w   v_aslot(a5)
        beq.s   .s
        moveq   #AUTO2,d0
.s      bsr     game_save
        beq.s   .ok
        bchg    #0,v_aslot+1(a5) ; failed: the same slot is the older one again,
        bra.s   .e              ; the good one is not touched next time
.ok     bsr     cfg_save        ; (which slot is the newest)
        lea     v_args(a5),a2   ; "(The game was saved: Auto 1.)"
        moveq   #1,d0
        add.w   v_aslot(a5),d0
        move.l  d0,(a2)
        move.w  #T_AUTOSAVED,d0
        bsr     msg_print
.e      movem.l (sp)+,d0-d1/a2
        rts

; game_menu: (ESC, or Game in the space menu) continue, save, load, quit
game_menu:
        movem.l d0-d2/a0-a2,-(sp)
.menu   bsr     menu_clear
        move.w  #T_GM_CONTINUE,d0
        bsr     menu_addt
        move.w  #T_GM_SAVE,d0
        bsr     menu_addt
        move.w  #T_GM_LOAD,d0
        bsr     menu_addt
        move.w  #T_GM_SOUND_ON,d0
        add.w   v_mute(a5),d0   ; (T_GM_SOUND_OFF follows)
        bsr     menu_addt
        move.w  #T_GM_AS_LEVEL,d0 ; (LEVEL, FIGHT, STEPS, OFF in a row)
        add.w   v_asave(a5),d0
        bsr     menu_addt
        move.w  #T_GM_QUIT,d0
        bsr     menu_addt
        move.w  #T_TITLE,d0
        bsr     text_get
        bsr     menu_run
        cmp.w   #GM_SAVE,d0
        beq.s   .save
        cmp.w   #GM_LOAD,d0
        beq.s   .load
        cmp.w   #GM_QUIT,d0
        beq     .quit
        cmp.w   #GM_SOUND,d0
        beq.s   .sound
        cmp.w   #GM_ASAVE,d0
        beq.s   .asave
.e      bsr     redraw
        movem.l (sp)+,d0-d2/a0-a2
        rts
.asave  addq.w  #1,v_asave(a5)  ; the next autosave setting
        and.w   #3,v_asave(a5)
        clr.w   v_asteps(a5)
        bsr     cfg_save
        bra     .back
.sound  bchg    #0,v_mute+1(a5) ; sound on/off
        moveq   #S_FOUND,d0     ; (heard only when on)
        bsr     sound
        bra     .back
.save   bsr     view_refresh
        move.w  #T_GM_SAVE,d0
        bsr     slot_menu
        tst.w   d0
        bmi.s   .back
        bsr     game_save
        bne.s   .fail
        move.w  #T_SAVED,d0
        bra.s   .say
.fail   move.w  #T_SAVE_FAILED,d0
.say    bsr     msg_print
        bra.s   .e
.back   bsr     view_refresh
        bra     .menu
.load   bsr     view_refresh
        move.w  #T_GM_LOAD,d0
        bsr     slot_menu
        tst.w   d0
        bmi.s   .back
        bsr     game_load
        beq.s   .loaded
        bmi.s   .damaged
        move.w  #T_NO_SAVE,d0
        bsr     msg_print
        bra.s   .back
.damaged move.w #T_LOAD_FAILED,d0
        bsr     msg_print
        bra     .e
.loaded move.w  #T_LOADED,d0
        bsr     msg_print
        bra     .e
.quit   bsr     view_refresh    ; really?
        bsr     menu_clear
        move.w  #T_NO,d0
        bsr     menu_addt
        move.w  #T_YES,d0
        bsr     menu_addt
        move.w  #T_QUIT_ASK,d0
        bsr     text_get
        bsr     menu_run
        cmp.w   #1,d0
        bne.s   .back
        bra     to_title
