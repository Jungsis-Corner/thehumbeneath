;=====================================================================
; Skills: the healer's skills and moss for everybody (included by hum.asm)
;
; Mossfern (role healer): Moss Pack, Press and Hold (fight), Herb Chew,
; Starfolk Charm (fight), Gather and Starfolk Call (not in a fight).
; The hunter: Pounce (fight), Track Prey (not in a fight). Every cat:
; Apply Moss, which only stops Scratch level bleeding (see STORY.md).
; Moss is carried by the cats (p_fen, p_dry, p_glow, one word each, in
; this order), so "moss kind k" is the word at p_fen + (k-1) * 2.
;=====================================================================
SK_MOSS_PACK equ 0              ; skill numbers = order of the texts
SK_PRESS     equ 1
SK_HERB      equ 2
SK_CHARM     equ 3
SK_GATHER    equ 4
SK_APPLY     equ 5
SK_POUNCE    equ 6              ; the hunter, in a fight, from the front row
SK_TRACK     equ 7              ; the hunter, outside fights: prey
SK_CALL      equ 8              ; the healer, outside fights: a fallen cat up
SK_GAP       equ 9              ; the scout, in a fight: the enemy's defence is lower
CALL_MOSS    equ 2              ; moss the Starfolk Call costs
TRACK_STEPS  equ 30             ; steps until the prey is not wary any more
TRACK_PCT    equ 40             ; chance to catch something, +5 per find point
STALE_PCT    equ 25             ; ... and that it is stale prey
RANK_POUNCES equ 1              ; the hunter may pounce from this rank on
RANK_GAPS    equ 2              ; the scout may find gaps from this rank on
PACK_HEAL    equ 3              ; hit points a Moss Pack gives
CHARM_ROUNDS equ 3              ; rounds of half damage
MOSS_FEN     equ 1              ; moss kinds (as i_value of the moss items)
MOSS_DRY     equ 2
MOSS_GLOW    equ 3

; skill_menu: a2 = cat using a skill -> d0 = skill, -1 = cancelled
;             (the list depends on its role and on v_fight)
skill_menu:
        movem.l d1-d2/a0-a1,-(sp)
        bsr     menu_clear
        lea     v_mitem(a5),a0  ; v_mitem: the skill of every menu line
        lea     .other(pc),a1   ; a1 = the skill list for this cat
        cmp.w   #T_ROLE_HUNTER,p_role(a2)
        bne.s   .nohunt
        lea     .track(pc),a1
        tst.w   v_fight(a5)
        beq.s   .list
        cmp.w   #RANK_POUNCES,p_rank(a2) ; not learned yet: no Pounce
        lea     .hunt(pc),a1    ; (lea keeps the flags)
        bhs.s   .list
        lea     .other(pc),a1
        bra.s   .list
.nohunt cmp.w   #T_ROLE_HEALER,p_role(a2)
        bne.s   .scout
        lea     .heal(pc),a1
        tst.w   v_fight(a5)
        beq.s   .list
        lea     .fight(pc),a1
        bra.s   .list
.scout  cmp.w   #T_ROLE_SCOUT,p_role(a2) ; the scout in a fight: Find the Gap
        bne.s   .list
        tst.w   v_fight(a5)
        beq.s   .list
        cmp.w   #RANK_GAPS,p_rank(a2)
        blo.s   .list
        lea     .spot(pc),a1
.list   moveq   #0,d0           ; a menu line per skill (the skill
        move.b  (a1)+,d0        ; texts follow T_SK_MOSS_PACK in order)
        bmi.s   .run
        move.b  d0,(a0)+
        cmp.w   #SK_POUNCE,d0   ; a pounce that is used up says so
        bne.s   .sk
        tst.w   v_fight(a5)
        beq.s   .sk
        tst.w   v_pounced(a5)
        beq.s   .sk
        move.w  #T_SK_POUNCE_USED,d0
        bra.s   .sk2
.sk     add.w   #T_SK_MOSS_PACK,d0
.sk2    bsr     menu_addt
        bra.s   .list
.run    move.w  p_name(a2),d0
        bsr     text_get
        bsr     menu_run
        tst.w   d0
        bmi.s   .e
        lea     v_mitem(a5),a0
        move.b  0(a0,d0.w),d0
.e      movem.l (sp)+,d1-d2/a0-a1
        rts
; the skill lists: healer in a fight / outside, others, hunter in a fight
; / outside
.fight  dc.b    SK_MOSS_PACK,SK_PRESS,SK_HERB,SK_CHARM,-1
.heal   dc.b    SK_MOSS_PACK,SK_HERB,SK_GATHER,SK_CALL,-1
.other  dc.b    SK_APPLY,-1
.spot   dc.b    SK_GAP,SK_APPLY,-1
.hunt   dc.b    SK_POUNCE,SK_APPLY,-1
.track  dc.b    SK_TRACK,SK_APPLY,-1
        even

; use_skill: d0 = skill, a2 = cat using it -> NE = done (a turn used)
;            asks on whom when the skill needs a target
use_skill:
        movem.l d1-d7/a0-a4,-(sp)
        move.w  d0,d7           ; d7 = skill; a2 = user, a3 = target
        cmp.w   #SK_CHARM,d7    ; (these five have no target)
        beq     .charm
        cmp.w   #SK_GAP,d7
        beq     .gap
        cmp.w   #SK_GATHER,d7
        beq     .gather
        cmp.w   #SK_POUNCE,d7
        beq     .pounce
        cmp.w   #SK_TRACK,d7
        beq     .track
        move.w  #T_MENU_WHO,d0  ; the others need a cat to work on
        bsr     menu_cats       ; -> a3
        tst.w   d0
        bmi     .no
        cmp.w   #SK_CALL,d7
        beq     .call
        tst.w   p_hp(a3)
        bgt.s   .alive
        move.w  #T_CANNOT_HELP,d0
        move.w  p_name(a3),d1
        bsr     name_msg
        bra     .no
.alive  cmp.w   #SK_MOSS_PACK,d7
        beq.s   .pack
        cmp.w   #SK_PRESS,d7
        beq     .press
        cmp.w   #SK_HERB,d7
        beq     .herb

        ; Apply Moss: stops Scratch only, any moss
        move.w  p_bleed(a3),d1
        beq     .noneed
        cmp.w   #1,d1
        bne     .weak
        lea     .any(pc),a0
        bsr     moss_take
        bmi     .nomoss
        move.w  #T_PRESSES_MOSS,d0
        move.w  p_name(a2),d1
        bsr     name_msg
        clr.w   p_bleed(a3)
        clr.w   p_press(a3)
        move.w  #T_BLEED_STOPS,d0
        bsr     msg_print
        bra     .done

.pack   lea     .forpoison(pc),a0 ; Moss Pack: the weakest moss that helps
        btst    #PF_POISON,p_flags+1(a3)
        beq.s   .p1
        move.w  #MOSS_GLOW,d0   ; poisoned: glowcap cures it, if there is any
        bsr     moss_has
        bne.s   .p3
.p1     lea     .fordeep(pc),a0
        cmp.w   #3,p_bleed(a3)
        beq.s   .p3
        lea     .any(pc),a0
        tst.w   p_bleed(a3)
        bne.s   .p3
        move.w  p_hpmax(a3),d0  ; worn out (lower maximum): it helps
        cmp.w   p_hpbase(a3),d0
        blo.s   .p3
        move.w  p_hp(a3),d0     ; no wound: only when hit points are missing
        cmp.w   p_hpmax(a3),d0
        bge     .noneed
.p3     bsr     moss_take       ; -> d0 = kind
        bmi     .weak
        move.w  d0,d6           ; d6 = the moss used
        move.w  #T_MOSS_PACK,d0
        move.w  p_name(a2),d1
        bsr     name_msg
        tst.w   p_bleed(a3)
        beq.s   .p4
        clr.w   p_bleed(a3)
        clr.w   p_press(a3)
        move.w  #T_BLEED_STOPS,d0
        bsr     msg_print
.p4     move.w  p_hpbase(a3),p_hpmax(a3) ; a Deep Wound is healed too
        cmp.w   #MOSS_GLOW,d6
        bne.s   .p5
        bclr    #PF_POISON,p_flags+1(a3)
        beq.s   .p5
        move.w  #T_POISON_FADES,d0
        bsr     msg_print
.p5     btst    #PF_POISON,p_flags+1(a3) ; (UI-19) the pack does not cure poison
        beq.s   .p7             ; unless it has glowcap moss: say so
        move.w  #T_POISON_STAYS,d0
        bsr     msg_print
.p7     add.w   #PACK_HEAL,p_hp(a3) ; +3, at most the maximum
        move.w  p_hpmax(a3),d0
        cmp.w   p_hp(a3),d0
        bge.s   .p6
        move.w  d0,p_hp(a3)
.p6     move.w  #T_HEALED,d0
        move.w  p_name(a3),d1
        bsr     name_msg
        bra     .done

.press  move.w  p_bleed(a3),d0  ; Press and Hold: one level less until the
        beq     .noneed         ; fight is over, no moss needed
        subq.w  #1,p_bleed(a3)
        addq.w  #1,p_press(a3)
        move.w  #T_PRESS_HOLD,d0
        move.w  p_name(a2),d1
        bsr     name_msg
        move.w  #T_BLEED_SLOWS,d0
        tst.w   p_bleed(a3)
        bne.s   .pr1
        move.w  #T_BLEED_STOPS,d0
.pr1    bsr     msg_print
        bra     .done

.herb   btst    #PF_POISON,p_flags+1(a3) ; Herb Chew: one herb cures poison
        beq     .noneed
        move.w  #IT_HERB,d0
        bsr     pack_count
        bne.s   .h1
        move.w  #T_NO_HERB,d0
        bsr     msg_print
        bra     .no
.h1     bsr     pack_take
        move.w  #T_HERB_CHEW,d0
        move.w  p_name(a2),d1
        bsr     name_msg
        bclr    #PF_POISON,p_flags+1(a3)
        move.w  #T_POISON_FADES,d0
        bsr     msg_print
        bra     .done

.charm  tst.w   v_charmed(a5)   ; Starfolk Charm: once per fight
        beq.s   .c1
        move.w  #T_CHARM_USED,d0
        bsr     msg_print
        bra     .no
.c1     move.w  #1,v_charmed(a5)
        move.w  #CHARM_ROUNDS,v_charm(a5)
        move.w  #T_CHARM_ON,d0
        bsr     msg_print
        bra     .done

.gap    tst.w   v_gapd(a5)      ; Find the Gap: once per fight
        beq.s   .gp1
        move.w  #T_GAP_USED,d0
        bsr     msg_print
        bra     .no
.gp1    bsr     foes_kind       ; the first enemy up: no defence, no gap, no turn used
        tst.w   e_def(a4)
        bne.s   .gp2
        move.w  #T_GAP_NONE,d0
        bsr     msg_print
        bra     .no
.gp2    move.w  #1,v_gapd(a5)
        move.w  #GAP_ROUNDS,v_gap(a5)
        move.w  #T_GAP_ON,d0
        move.w  p_name(a2),d1
        bsr     name_msg
        bra     .done

.gather move.w  v_pos(a5),d0    ; Gather: a spot in this cell, once
        moveq   #EV_GATHER,d1
        bsr     event_at
        cmpa.w  #0,a3
        beq.s   .g0
        bset    #0,EV_FLAGS(a3) ; bit 0 = gathered already
        beq.s   .g1
.g0     move.w  #T_FINDS_NOTHING,d0
        move.w  p_name(a2),d1
        bsr     name_msg
        bra     .done
.g1     moveq   #0,d0
        move.b  EV_PARAM(a3),d0 ; item
        moveq   #0,d1
        move.b  EV_PARAM+1(a3),d1 ; count
        moveq   #0,d5
        move.b  EV_FLAGS(a3),d5 ; minus the pieces taken before (BAL-17:
        lsr.b   #2,d5           ; flag bits 2-3)
        and.w   #3,d5
        sub.w   d5,d1
        move.w  d1,d5           ; d5 = what lies there
        bsr     pack_add
        bne.s   .gok
        bclr    #0,EV_FLAGS(a3) ; no room: the spot stays for later
        bsr     item_rec
        move.w  #T_PACK_FULL,d0
        cmp.w   #IK_MOSS,i_kind(a0)
        bne.s   .gf
        move.w  #T_MOSS_FULL,d0
.gf     bsr     msg_print
        bra     .no
.gok    move.w  d0,d3           ; item and count for "Found: ..."
        move.w  d1,d4
        bsr     item_rec
        move.w  #T_GATHERS_MOSS,d2
        cmp.w   #IK_MOSS,i_kind(a0)
        beq.s   .g2
        move.w  #T_FINDS_HERBS,d2
.g2     move.w  d2,d0
        move.w  p_name(a2),d1
        bsr     name_msg
        move.w  d3,d0
        move.w  d4,d1
        bsr     found_msg
        cmp.w   d5,d4           ; not all of it found room: the spot stays,
        beq     .done           ; with what is left (BAL-17)
        bclr    #0,EV_FLAGS(a3)
        move.w  d4,d0
        lsl.b   #2,d0
        add.b   d0,EV_FLAGS(a3)
        sub.w   d4,d5
        ext.l   d5
        lea     v_args(a5),a2
        move.l  d5,(a2)
        move.w  d3,d0           ; (BUG-05: the herbs are no moss)
        bsr     item_rec
        move.w  #T_ITEM_LEFT,d0
        cmp.w   #IK_MOSS,i_kind(a0)
        bne.s   .gl
        move.w  #T_MOSS_LEFT,d0
.gl     bsr     msg_print
        bra     .done

.track  cmp.w   #TRACK_STEPS,v_track(a5) ; Track Prey: not again too soon
        bhs.s   .t1
        move.w  #T_TOO_SOON,d0
        bsr     msg_print
        bra     .no
.t1     clr.w   v_track(a5)     ; (v_track counts the steps since)
        move.w  p_find(a2),d1   ; chance TRACK_PCT + 5 * find
        mulu    #5,d1
        add.w   #TRACK_PCT,d1
        bsr     rand100
        cmp.w   d1,d0
        bhs     .g0             ; nothing (as Gather)
        move.w  #IT_FRESH_PREY,d3
        bsr     rand100
        cmp.w   #STALE_PCT,d0
        bhs.s   .t2
        move.w  #IT_STALE_PREY,d3
.t2     move.w  d3,d0
        moveq   #1,d1
        bsr     pack_add
        bne.s   .tok
        move.w  #T_PACK_FULL,d0 ; (the prey runs off; the turn is used)
        bsr     msg_print
        bra     .done
.tok    move.w  #T_CATCHES,d0
        move.w  p_name(a2),d1
        bsr     name_msg
        move.w  d3,d0           ; "Found: <prey> x1."
        moveq   #1,d1
        bsr     found_msg
        bra     .done

.call   tst.w   p_hp(a3)        ; Starfolk Call: a fallen cat stands up
        ble.s   .cl0            ; with a quarter of its hit points
        bra     .noneed
.cl0    bsr     moss_count
        cmp.w   #CALL_MOSS,d0
        bhs.s   .cl1
        move.w  #T_NEED_MOSS2,d0
        bsr     msg_print
        bra     .no
.cl1    moveq   #CALL_MOSS-1,d1 ; CALL_MOSS pieces, any kind
.cl2    lea     .any(pc),a0
        bsr     moss_take
        dbra    d1,.cl2
        move.w  #T_CALLS,d0
        move.w  p_name(a2),d1
        bsr     name_msg
        move.w  p_hpmax(a3),d0  ; a quarter, at least 1
        lsr.w   #2,d0
        bne.s   .cl3
        moveq   #1,d0
.cl3    move.w  d0,p_hp(a3)
        move.w  #T_STARLIGHT,d0
        move.w  p_name(a3),d1
        bsr     name_msg
        bsr     panel_show
        bra     .done

.pounce tst.w   v_pounced(a5)   ; Pounce: once a fight (a miss uses it up too)
        beq.s   .pc0
        move.w  #T_POUNCE_USED,d0 ; (no turn used)
        bsr     msg_print
        bra     .no
.pc0    tst.w   p_row(a2)       ; only with room (from the front row)
        beq.s   .pc
        move.w  #T_NO_ROOM,d0
        move.w  p_name(a2),d1
        bsr     name_msg
        bra     .no
.pc     move.l  v_cetab(a5),a4  ; an attack with v_pounce set (cat_attack)
        move.w  #1,v_pounced(a5)
        move.w  #1,v_pounce(a5)
        bsr     cat_attack
        clr.w   v_pounce(a5)
        bra     .done

.noneed move.w  #T_NO_NEED,d0
        move.w  p_name(a3),d1
        bsr     name_msg
        bra.s   .no
.weak   bsr     moss_total      ; no moss at all, or only the wrong kind?
        bne.s   .wk
.nomoss move.w  #T_NO_MOSS,d0
        bsr     msg_print
        bra.s   .no
.wk     move.w  #T_MOSS_WEAK,d0
        cmp.w   #SK_MOSS_PACK,d7 ; (UI-19) a Moss Pack on a deep wound with dry
        bne.s   .wk1            ; moss only: which moss it needs
        cmp.w   #3,p_bleed(a3)
        bne.s   .wk1
        move.w  #T_NEED_DEEP,d0
.wk1    bsr     msg_print
.no     movem.l (sp)+,d1-d7/a0-a4
        cmp.w   d0,d0           ; EQ: nothing done
        rts
.done   bsr     panel_show
        movem.l (sp)+,d1-d7/a0-a4
        moveq   #1,d0           ; NE
        rts
.any       dc.b MOSS_DRY,MOSS_FEN,MOSS_GLOW,0 ; moss kinds to try, in order
.fordeep   dc.b MOSS_FEN,MOSS_GLOW,0
.forpoison dc.b MOSS_GLOW,0
        even

; moss_take: a0 = moss kinds to try (zero-terminated), a2 = cat using it;
;            one piece from that cat, else from the others
;            -> d0 = kind taken, MI = none of these kinds
moss_take:
        movem.l d1/a0-a1/a3,-(sp)
.kind   moveq   #0,d0
        move.b  (a0)+,d0
        beq.s   .none
        move.w  d0,d1
        subq.w  #1,d1
        add.w   d1,d1           ; offset from p_fen
        lea     p_fen(a2),a1    ; the user's own moss first
        tst.w   0(a1,d1.w)
        bne.s   .take
        lea     v_party(a5),a3  ; then any other cat's
        moveq   #NPARTY-1,d0
.cat    lea     p_fen(a3),a1
        tst.w   0(a1,d1.w)
        bne.s   .take1
        lea     p_size(a3),a3
        dbra    d0,.cat
        bra.s   .kind
.take1  move.w  d1,d0           ; (d0 is set again below: these three
        lsr.w   #1,d0           ; lines have no effect)
        addq.w  #1,d0
.take   subq.w  #1,0(a1,d1.w)
        move.w  d1,d0
        lsr.w   #1,d0
        addq.w  #1,d0           ; kind (PL)
        bra.s   .e
.none   moveq   #-1,d0
.e      movem.l (sp)+,d1/a0-a1/a3
        tst.w   d0
        rts

; moss_count: -> d0 = all moss of all cats
moss_count:
        movem.l d1/a0,-(sp)
        moveq   #0,d0
        lea     v_party(a5),a0
        moveq   #NPARTY-1,d1
.l      add.w   p_fen(a0),d0
        add.w   p_dry(a0),d0
        add.w   p_glow(a0),d0
        lea     p_size(a0),a0
        dbra    d1,.l
        movem.l (sp)+,d1/a0
        rts

; moss_has: d0 = moss kind -> NE if any cat carries it
moss_has:
        movem.l d0-d1/a0,-(sp)
        subq.w  #1,d0
        add.w   d0,d0
        moveq   #0,d1
        lea     v_party+p_fen(a5),a0
        add.w   d0,a0
        moveq   #NPARTY-1,d0
.l      add.w   (a0),d1
        lea     p_size(a0),a0
        dbra    d0,.l
        tst.w   d1
        movem.l (sp)+,d0-d1/a0  ; (keeps the flags)
        rts

; moss_total: -> NE if the party carries any moss at all
;             (the same sum as moss_count, kept for the flags)
moss_total:
        movem.l d0-d1/a0,-(sp)
        moveq   #0,d1
        lea     v_party(a5),a0
        moveq   #NPARTY-1,d0
.l      add.w   p_fen(a0),d1
        add.w   p_dry(a0),d1
        add.w   p_glow(a0),d1
        lea     p_size(a0),a0
        dbra    d0,.l
        tst.w   d1
        movem.l (sp)+,d0-d1/a0
        rts
