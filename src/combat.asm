;=====================================================================
; Combat (included by hum.asm)
;
; Turn order by speed, highest first; on equal speed the cats act before
; the enemies. A cat chooses Attack, Defend, Skill, Item or Flee in a
; small menu in the viewport. Front row cats are attacked more often;
; back row cats deal half damage. Bleeding and poison cost hit points
; every round.
;
; The fight runs inside combat (it returns when it is over): v_cfoe
; holds the hit points of every enemy of the group (0 = down), v_cend
; says how it ended. Hit chance (both sides): 75 % + 5 % per point of
; attack above the defence, 20..95 %. Damage: 1 + random(attack) -
; defence / 2, at least 1.
;=====================================================================
NFOE      equ   9               ; enemies per group at most
CMB_PAUSE equ   25              ; frames after a combat message
FRONT_PCT equ   75              ; chance that an enemy aims at the front row
FIGHTER_PCT equ 65              ; ... and at the fighter there (with others)
; (chance that a hit makes bleed / poisons: e_wound, per enemy, data/enemies.txt)
BLEED_MIX equ   4               ; e_bleed: a Scratch, now and then a Gash
GASH_PCT  equ   25              ; ... chance of the Gash then
GUARD_DEF equ   3               ; extra defence while keeping guard
GAP_DEF   equ   2               ; the scout's Find the Gap: defence lower by this
GAP_ROUNDS equ  4               ; ... in this round and the next three
CM_ATTACK equ   0               ; combat menu lines
CM_DEFEND equ   1
CM_SKILL  equ   2
CM_ITEM   equ   3
CM_FLEE   equ   4
CE_VICTORY equ  1               ; v_cend
CE_FLED   equ   2
TR_REVIVE equ   1               ; e_trait: gets up once more
TR_SHADOW equ   2               ; e_trait: illusions
TR_PALE   equ   3               ; e_trait: a Pale One (a choice when calm)
TR_ELDER  equ   4               ; e_trait: the Elder Pale (fight or spare)
TR_ECHO   equ   5               ; e_trait: copies the party's last action
TR_KEEPER equ   6               ; e_trait: the Hollow-Keeper (the endings)
TR_FEAR   equ   7               ; e_trait: its hits can make a cat afraid
; (e_fear: chance that such a hit frightens; e_screech: that it screeches instead
;  of a blow; e_charge: that a strong enemy winds up a blow; all in percent)
FROZEN_PCT equ  50              ; chance that an afraid cat loses its turn
SCREECH_FEAR equ 33             ; ... and that the screech frightens a cat
HEAVY_ATK  equ  8               ; (mini-bosses, and enemies with this attack)
POUNCE_HIT equ  95              ; BAL-03: a pounce hits with this chance (percent),
POUNCE_CRIT equ 25              ; ... with this chance for 1.25 times the damage; once a fight
HUM_ROUNDS equ  4               ; Hum levels: every 4th round a pulse
SHADOW_PCT equ  33              ; chance that an attack hits only a shadow

; combat: a3 = enemy group next to the party, the party faces it
combat:
        movem.l d0-d7/a0-a4,-(sp)
        tst.w   v_page(a5)      ; a page (map, sheet...) is open: the view
        beq.s   .vw             ; first, the fight happens there
        clr.w   v_page(a5)
        bsr     clear_view
        bsr     render
.vw     move.l  a3,v_cgrp(a5)
        lea     enemytab(pc),a4
        moveq   #0,d0
        move.b  G_TYPE(a3),d0
        mulu    #e_size,d0
        add.w   d0,a4
        move.l  a4,v_cetab(a5)
        lea     v_cfoe(a5),a0   ; hit points of every enemy (G_COUNT of
        moveq   #0,d1           ; them, the rest 0)
        move.b  G_COUNT(a3),d1
        moveq   #NFOE-1,d0
.init   clr.w   (a0)
        tst.w   d1
        beq.s   .in1
        move.w  e_hp(a4),(a0)
        subq.w  #1,d1
.in1    addq.l  #2,a0
        dbra    d0,.init
        move.b  G_FLAGS(a3),d0  ; a leader: the last one has its own hit points
        lsr.b   #3,d0
        beq.s   .nolead
        moveq   #0,d1
        move.b  G_COUNT(a3),d1
        subq.w  #1,d1
        move.l  a4,-(sp)
        bsr     foe_type
        move.w  e_hp(a4),d0
        move.l  (sp)+,a4
        add.w   d1,d1
        lea     v_cfoe(a5),a0
        move.w  d0,0(a0,d1.w)
.nolead
        ifd     FOEHP           ; test: the first enemy has only FOEHP hit points
        move.w  #FOEHP,v_cfoe(a5)
        endc
        clr.w   v_cend(a5)      ; the state of a new fight
        move.w  #1,v_fight(a5)
        clr.w   v_charm(a5)
        clr.w   v_charmed(a5)
        clr.w   v_gap(a5)
        clr.w   v_gapd(a5)
        clr.w   v_pounced(a5)
        bsr     scratch_reset   ; (scratches: the 2 ticks start again after the fight)
        clr.w   v_echo(a5)
        clr.w   v_cround(a5)
        lea     v_crev(a5),a0   ; (and v_cchg after it)
        moveq   #20/2-1,d0
.cr     clr.w   (a0)+
        dbra    d0,.cr
        lea     v_party(a5),a0
        moveq   #NPARTY-1,d0
.g0     clr.w   p_guard(a0)
        lea     p_size(a0),a0
        dbra    d0,.g0
        bsr     foes_draw
        move.l  v_cetab(a5),a4  ; (UI-17) an Echo Shade: the pounce is a risk
        cmp.w   #TR_ECHO,e_trait(a4)
        bne.s   .round
        move.w  #T_HINT_ECHO,d0
        moveq   #SF_HECHO,d1
        bsr     hint

.round  clr.w   v_cskip(a5)
        btst    #LF_HUM,v_map+LV_FLAGS(a5) ; the Hum: every 4th round
        beq.s   .nohum          ; nobody of the party can move
        addq.w  #1,v_cround(a5)
        move.w  v_cround(a5),d0
        and.w   #HUM_ROUNDS-1,d0
        beq.s   .pulse
        cmp.w   #HUM_ROUNDS-1,d0
        bne.s   .nohum
        move.w  #T_HUM_WARN,d0
        bsr     msg_print
        bra.s   .nohum
.pulse  move.w  #T_HUM_STUN,d0
        bsr     msg_print
        bsr     pause
        move.w  #1,v_cskip(a5)
.nohum
        ; one round: for every speed from 31 down, first the cats with
        ; that speed, then the enemies if it is theirs
        moveq   #31,d7          ; speed, highest first
.speed  moveq   #0,d6           ; cats with this speed
        lea     v_party(a5),a2
.cat    tst.w   v_cskip(a5)
        bne.s   .ncat
        cmp.w   p_spd(a2),d7
        bne.s   .ncat
        tst.w   p_hp(a2)
        ble.s   .ncat
        bsr     cat_turn
        tst.w   v_cend(a5)
        bne.s   .done
.ncat   lea     p_size(a2),a2
        addq.w  #1,d6
        cmp.w   #NPARTY,d6
        blo.s   .cat
        move.l  v_cetab(a5),a4  ; then the enemies with this speed
        cmp.w   e_spd(a4),d7
        bne.s   .nfoe
        bsr     foes_turn
.nfoe   dbra    d7,.speed
        bsr     wound_tick      ; end of the round: bleeding, poison
        bsr     party_check
        tst.w   v_charm(a5)     ; the charm wears off
        beq.s   .rnd
        subq.w  #1,v_charm(a5)
.rnd    tst.w   v_gap(a5)       ; the gap closes
        beq     .round
        subq.w  #1,v_gap(a5)
        bra     .round

.done   clr.w   v_cact(a5)
        clr.w   v_fight(a5)
        lea     v_party(a5),a0  ; Press and Hold ends with the fight
        moveq   #NPARTY-1,d0
.prs    move.w  p_press(a0),d1
        beq.s   .prn
        clr.w   p_press(a0)
        tst.w   p_hp(a0)
        ble.s   .prn
        add.w   d1,p_bleed(a0)
.prn    bclr    #PF_FEAR,p_flags+1(a0) ; fear ends with the fight
        lea     p_size(a0),a0
        dbra    d0,.prs
        cmp.w   #CE_VICTORY,v_cend(a5)
        bne.s   .e
        bsr     victory
        move.l  v_cetab(a5),a0  ; (no save after the Hollow-Keeper: it is gone
        cmp.w   #TR_KEEPER,e_trait(a0) ; and the ending follows at once; a
        beq.s   .e              ; saved game could never reach it again)
        moveq   #AS_FIGHT,d0    ; (if the player chose it)
        bsr     autosave
.e      bsr     panel_show
        movem.l (sp)+,d0-d7/a0-a4
        rts

; foe_def: a4 = enemy type -> d2 = its defence (lower while a gap is open)
foe_def:
        move.w  e_def(a4),d2
        tst.w   v_gap(a5)
        beq.s   .e
        subq.w  #GAP_DEF,d2
        bpl.s   .e
        moveq   #0,d2
.e      rts

; cat_turn: a2 = cat, d6 = its index
cat_turn:
        movem.l d0-d7/a0-a4,-(sp)
        clr.w   p_guard(a2)
        clr.w   v_echo(a5)      ; (an attack that hits sets it again)
        move.w  d6,d0
        addq.w  #1,d0
        move.w  d0,v_cact(a5)   ; highlighted in the panel
        bsr     panel_show
        move.l  v_cetab(a5),a4
        btst    #PF_FEAR,p_flags+1(a2) ; afraid: maybe too afraid to act
        beq.s   .ask
        bsr     rand100
        cmp.w   #FROZEN_PCT,d0
        bhs.s   .ask
        move.w  #T_FROZEN,d0
        move.w  p_name(a2),d1
        bsr     name_msg
        bra     .e
.ask    bsr     menu_clear      ; Attack, Defend, Item, Flee
        move.w  #T_CMB_ATTACK,d0
        bsr     menu_addt
        move.w  #T_CMB_DEFEND,d0
        bsr     menu_addt
        move.w  #T_CMB_SKILL,d0
        bsr     menu_addt
        move.w  #T_CMB_ITEM,d0
        bsr     menu_addt
        move.w  #T_CMB_FLEE,d0
        bsr     menu_addt
        move.w  p_name(a2),d0
        bsr     text_get
        bsr     menu_run
        tst.w   d0
        bmi.s   .ask
        cmp.w   #CM_DEFEND,d0
        beq.s   .guard
        cmp.w   #CM_SKILL,d0
        beq     .skill
        cmp.w   #CM_ITEM,d0
        beq     .item
        cmp.w   #CM_FLEE,d0
        beq.s   .flee
        bsr     cat_attack      ; CM_ATTACK
        bra     .e
.guard  move.w  #1,p_guard(a2)  ; until its next turn
        move.w  #T_DEFENDS,d0
        cmp.w   #T_ROLE_FIGHTER,p_role(a2) ; the fighter shields the others
        bne.s   .gd
        move.w  #T_PROTECTS,d0
.gd     move.w  p_name(a2),d1
        bsr     name_msg
        move.w  #T_HINT_GUARD,d0 ; (once per game: what guarding does)
        moveq   #SF_HGUARD,d1
        bsr     hint
        bra     .e
.flee   tst.w   e_boss(a4)      ; no way out from a mini-boss
        bne     .cannot
        move.w  v_dir(a5),d0    ; the cell behind the party must be free
        add.w   d0,d0
        lea     doff(pc),a0
        move.w  v_pos(a5),d5
        sub.w   0(a0,d0.w),d5
        lea     v_map(a5),a0
        btst    #CELL_GROUP,0(a0,d5.w)
        bne     .cannot
        moveq   #CELL_TYPE,d0
        and.b   0(a0,d5.w),d0
        lea     celltab(pc),a0
        btst    #0,0(a0,d0.w)   ; CF_BLOCK
        bne     .cannot
        move.w  p_spd(a2),d1    ; chance 50 % + 10 % per speed above the enemy
        sub.w   e_spd(a4),d1
        muls    #10,d1
        add.w   #50,d1
        moveq   #10,d2
        moveq   #90,d3
        bsr     clamp
        bsr     rand100
        cmp.w   d1,d0
        bhs.s   .fail
        move.w  d5,v_pos(a5)    ; fled: one cell back, facing the same way
        lea     v_map(a5),a0
        bset    #CELL_SEEN,0(a0,d5.w)
        move.w  #CE_FLED,v_cend(a5)
        move.w  #T_FLEES,d0
        bsr     msg_print
        bra     .e
.fail   move.w  #1,v_cskip(a5)  ; the enemies get the rest of the round
        move.w  #T_FLEE_FAILS,d0
        bsr     msg_print
        bra     .e
.cannot move.w  #T_CANNOT_FLEE,d0
        bsr     msg_print
        bra     .ask
.skill  bsr     view_refresh    ; which skill (on whom: use_skill asks)
        bsr     skill_menu
        tst.w   d0
        bmi     .re
        bsr     view_refresh
        bsr     use_skill
        beq     .re
        bsr     view_refresh
        bra     .e
.item   move.w  #T_CMB_ITEM,d0  ; which item, then on whom
        bsr     text_get
        moveq   #0,d1
        bsr     menu_pack
        tst.w   d0
        bgt.s   .it1
        tst.w   v_mcount(a5)
        bne.s   .re
        move.w  #T_NOTHING,d0
        bsr     msg_print
        bra.s   .re
.it1    move.w  d0,d5
        move.w  #T_MENU_WHO,d0
        bsr     menu_cats       ; -> a3
        tst.w   d0
        bmi.s   .re
        move.w  d5,d0
        bsr     use_item
        beq.s   .re             ; not used: choose again
        bsr     redraw
        bsr     foes_draw
        bra     .e
.re     bsr     redraw          ; the menus are gone, ask again
        bsr     foes_draw
        bra     .ask
.e      bsr     pause
        movem.l (sp)+,d0-d7/a0-a4
        rts

; cat_attack: a2 = cat, a4 = enemy type; the first enemy still up
cat_attack:
        move.w  #T_ATTACKS,d0
        tst.w   v_pounce(a5)
        beq.s   .say
        move.w  #T_POUNCES,d0
.say    move.w  p_name(a2),d1
        bsr     name_msg
        bsr     pause
        lea     v_cfoe(a5),a1
.find   tst.w   (a1)+
        beq.s   .find
        subq.l  #2,a1           ; a1 = its hit points
        move.l  a1,d1           ; its number: its own type (a leader)
        lea     v_cfoe(a5),a0
        sub.l   a0,d1
        lsr.w   #1,d1
        bsr     foe_type
        cmp.w   #TR_SHADOW,e_trait(a4) ; an illusion: only a shadow is hit
        bne.s   .real
        bsr     rand100
        ifd     PT_SHADOW       ; test: always a shadow
        moveq   #0,d0
        endc
        cmp.w   #SHADOW_PCT,d0
        bhs.s   .real
        move.w  #T_SHADOW,d0
        move.w  p_name(a2),d1
        bra     name_msg
.real   move.w  p_atk(a2),d1    ; chance 75 % + 5 % per attack above defence
                                ; (a pounce: POUNCE_HIT)
        bsr     foe_def
        sub.w   d2,d1
        muls    #5,d1
        add.w   #75,d1
        tst.w   v_pounce(a5)
        beq.s   .chance
        move.w  #POUNCE_HIT,d1  ; (BAL-03: a pounce hits for sure, almost)
.chance moveq   #20,d2
        moveq   #95,d3
        bsr     clamp
        bsr     rand100
        ifd     PT_MISS         ; test: a pounce always misses
        tst.w   v_pounce(a5)
        beq.s   .ptm
        move.w  #99,d0
.ptm
        endc
        cmp.w   d1,d0
        bhs     .miss
        tst.w   v_pounce(a5)
        bne.s   .pdmg
        move.w  p_atk(a2),d1    ; damage 1 + random(attack) - defence/2
        bsr     randn
        addq.w  #1,d0
        bsr     foe_def
        bra.s   .dm1
.pdmg   move.w  p_atk(a2),d0    ; a pounce: attack * 1.5 - defence/2 (rounded
        move.w  d0,d1           ; down), at least 1; a quarter of the time
        lsr.w   #1,d1           ; 1.25 times as much
        add.w   d1,d0
        bsr     foe_def
        lsr.w   #1,d2
        sub.w   d2,d0
        cmp.w   #1,d0
        bge.s   .pd1
        moveq   #1,d0
.pd1    move.w  d0,d3
        bsr     rand100
        ifd     PT_CRIT         ; test: a pounce always crits
        moveq   #0,d0
        endc
        ifd     PT_NOCRIT       ; test: never
        moveq   #99,d0
        endc
        cmp.w   #POUNCE_CRIT,d0
        bhs.s   .pd2
        move.w  d3,d0
        lsr.w   #2,d3
        add.w   d3,d0
        bra.s   .pos
.pd2    move.w  d3,d0
        bra.s   .pos
.dm1
        lsr.w   #1,d2
        sub.w   d2,d0
        cmp.w   #1,d0           ; at least 1 before halving (a negative
        bge.s   .pos            ; number halved unsigned would be huge)
        moveq   #1,d0
.pos    tst.w   p_row(a2)       ; back row: half
        beq.s   .min
        addq.w  #1,d0
        lsr.w   #1,d0
.min    cmp.w   #1,d0
        bge.s   .dmg
        moveq   #1,d0
.dmg    move.w  d0,d2
        moveq   #S_HIT,d0
        bsr     sound
        moveq   #FX_HIT,d0      ; the enemy flashes white
        moveq   #HIT_FRAMES,d1
        bsr     foe_fx
        sub.w   d2,(a1)
        move.w  d2,v_echo(a5)   ; what an Echo Shade copies
        move.w  #T_HIT_FOR,d0
        move.w  e_name(a4),d1
        bsr     name_num_msg
        tst.w   (a1)
        bgt.s   .draw
        clr.w   (a1)
        moveq   #S_FALL,d0
        bsr     sound
        move.w  #T_FALLS,d0
        move.w  e_name(a4),d1
        bsr     name_msg
        cmp.w   #TR_REVIVE,e_trait(a4) ; it gets up again, once
        bne.s   .left
        move.l  a1,d0
        lea     v_cfoe(a5),a0
        sub.l   a0,d0
        lsr.w   #1,d0           ; enemy number
        lea     v_crev(a5),a0
        bset    #0,0(a0,d0.w)
        bne.s   .left
        move.w  e_hp(a4),d0     ; with half its hit points
        addq.w  #1,d0
        lsr.w   #1,d0
        move.w  d0,(a1)
        move.w  #T_GETS_UP,d0
        move.w  e_name(a4),d1
        bsr     name_msg
        bra.s   .draw
.left   bsr     foes_left
        bne.s   .draw
        move.w  #CE_VICTORY,v_cend(a5)
.draw   bra     foes_draw
.miss   moveq   #S_MISS,d0
        bsr     sound
        move.w  #T_MISSES,d0
        move.w  p_name(a2),d1
        bra     name_msg

; foes_turn: every enemy still up attacks
HIT_FRAMES equ  4               ; an enemy flashes when it is hit

foes_turn:
        movem.l d0-d7/a0-a4,-(sp)
        move.l  v_cetab(a5),a4
        lea     v_cfoe(a5),a0
        moveq   #NFOE-1,d7
.foe    tst.w   (a0)+
        beq.s   .nx
        moveq   #NFOE-1,d6      ; d6 = the enemy's number
        sub.w   d7,d6
        move.w  d6,d1
        bsr     foe_type        ; (its own type: a leader differs)
        bsr     foe_attack
.nx     dbra    d7,.foe
        movem.l (sp)+,d0-d7/a0-a4
        rts

; foe_attack: a4 = enemy type, d6 = its number. A mini-boss or a strong
;             enemy may wind up a blow instead (shown with "!" in the
;             enemy line); next turn it hits for sure and twice as hard -
;             time to keep guard, to shield with the fighter, or to heal.
;             An enemy that frightens may screech instead: every standing
;             cat may become afraid.
foe_attack:
        movem.l d0-d7/a0-a4,-(sp)
        moveq   #0,d5           ; 1 = the heavy blow
        lea     v_cchg(a5),a1   ; v_cchg: a byte per enemy, 1 = wound up
        tst.b   0(a1,d6.w)
        beq.s   .wind
        clr.b   0(a1,d6.w)
        moveq   #1,d5
        move.w  #T_FULL_FORCE,d0
        bra.s   .say0
.wind   cmp.w   #TR_FEAR,e_trait(a4)
        bne.s   .w0
        ifd     SCREECHTEST     ; test: a fear enemy always screeches
        bra     .scr
        endc
        bsr     rand100
        moveq   #$7f,d1         ; (bit 7: the screech does not replace the blow)
        and.b   e_screech(a4),d1
        cmp.b   d1,d0
        blo     .scr
.w0     tst.w   e_boss(a4)
        bne.s   .w1
        cmp.w   #HEAVY_ATK,e_atk(a4)
        blo.s   .norm
.w1     bsr     rand100
        cmp.b   e_charge(a4),d0
        bhs.s   .norm
        move.b  #1,0(a1,d6.w)
        move.w  #T_WINDS_UP,d0
        move.w  e_name(a4),d1
        bsr     name_msg
        bsr     foes_draw
        bra     .e
.norm   move.w  #T_ATTACKS,d0
.say0   move.w  e_name(a4),d1
        bsr     name_msg
        moveq   #FX_ATTACK,d0   ; it leaps at the party, glowing red
        moveq   #CMB_PAUSE,d1
        bsr     foe_fx
        bsr     pick_target     ; -> a3 = cat
        bsr     foes_draw       ; (the "!" is gone)
        tst.w   d5
        bne.s   .def0
        cmp.w   #TR_ECHO,e_trait(a4) ; an Echo Shade copies the last action
        bne.s   .def0
        move.w  #T_ECHO_WAIT,d0 ; (no blow to copy: it waits)
        move.w  e_name(a4),d1
        move.w  v_echo(a5),d2
        beq.s   .say
        move.w  #T_ECHO_BLOW,d0 ; the same blow back, it always hits
        bsr     name_msg
        move.w  d2,d0
        bra     .dmg
.say    bsr     name_msg
        bra     .e
.def0   bsr     cat_def         ; d4 = the cat's defence (gear, guard)
        move.w  d0,d4
        tst.w   p_guard(a3)
        beq.s   .def
        addq.w  #GUARD_DEF,d4
.def    move.w  e_atk(a4),d1    ; hit chance as for the cats
        sub.w   d4,d1
        muls    #5,d1
        add.w   #75,d1
        moveq   #20,d2
        moveq   #95,d3
        bsr     clamp
        tst.w   d5              ; the heavy blow always hits
        bne.s   .hit
        bsr     rand100
        cmp.w   d1,d0
        bhs     .miss
.hit    move.w  e_atk(a4),d1    ; damage 1 + random(attack) - defence/2
        bsr     randn           ; (the defence without the guard bonus:
        addq.w  #1,d0           ; keeping guard halves the damage below)
        move.w  d0,d1
        bsr     cat_def
        exg     d0,d1
        lsr.w   #1,d1
        sub.w   d1,d0
        cmp.w   #1,d0           ; at least 1 before doubling and halving
        bge.s   .pos
        moveq   #1,d0
.pos    tst.w   d5              ; ... twice as hard
        beq.s   .one
        add.w   d0,d0
.one
        tst.w   p_guard(a3)     ; keeping guard: half
        beq.s   .chm
        addq.w  #1,d0
        lsr.w   #1,d0
.chm    tst.w   v_charm(a5)     ; the Starfolk watch over the party: half
        beq.s   .min
        addq.w  #1,d0
        lsr.w   #1,d0
.min    cmp.w   #1,d0
        bge.s   .dmg
        moveq   #1,d0
.dmg    move.w  d0,d2
        moveq   #S_HURT,d0
        bsr     sound
        bsr     view_shake
        sub.w   d2,p_hp(a3)
        move.w  #T_HIT_FOR,d0
        move.w  p_name(a3),d1
        bsr     name_num_msg
        tst.w   p_hp(a3)
        ble     .fall
        cmp.w   #TR_FEAR,e_trait(a4) ; the hit may frighten
        bne.s   .bld
        btst    #PF_FEAR,p_flags+1(a3)
        bne.s   .bld
        bsr     rand100
        cmp.b   e_fear(a4),d0
        bhs.s   .bld
        bset    #PF_FEAR,p_flags+1(a3)
        move.w  #T_AFRAID,d0
        move.w  p_name(a3),d1
        bsr     name_msg
        move.w  #T_HINT_FEAR,d0 ; (once per game: what fear does)
        moveq   #SF_HFEAR,d1
        bsr     hint
.bld    tst.w   p_guard(a3)     ; keeping guard: no wound, no poison
        bne.s   .fall
        move.w  e_bleed(a4),d2  ; the wound may bleed (e_bleed = level;
        beq.s   .poison         ; only if worse than the bleeding now)
        bsr     rand100
        cmp.b   e_wound(a4),d0
        bhs.s   .poison
        cmp.w   #BLEED_MIX,d2   ; mixed: mostly a Scratch, sometimes a Gash
        bne.s   .bl1
        moveq   #1,d2
        bsr     rand100
        cmp.w   #GASH_PCT,d0
        bhs.s   .bl1
        moveq   #2,d2
.bl1    move.w  p_bleed(a3),d0  ; (what Press and Hold holds back still
        add.w   p_press(a3),d0  ; counts: only a worse wound is new)
        cmp.w   d0,d2
        bls.s   .poison
        move.w  d2,p_bleed(a3)
        clr.w   p_press(a3)
        move.w  #T_BLEEDING,d0
        move.w  p_name(a3),d1
        bsr     name_msg
.poison tst.w   e_poison(a4)    ; or poison
        beq.s   .fall
        bsr     rand100
        cmp.b   e_wound(a4),d0
        bhs.s   .fall
        bsr     poison_cat
.fall   bsr     fall_check
        bsr     panel_show
        bsr     party_check
        bra.s   .e
.scr    move.w  #T_SCREECHES,d0 ; the screech: no blow this turn
        move.w  e_name(a4),d1
        bsr     name_msg
        moveq   #S_TRAP,d0
        bsr     sound
        lea     v_party(a5),a3
        moveq   #NPARTY-1,d3
.sc     tst.w   p_hp(a3)
        ble.s   .sn
        btst    #PF_FEAR,p_flags+1(a3)
        bne.s   .sn
        bsr     rand100
        cmp.w   #SCREECH_FEAR,d0
        bhs.s   .sn
        bset    #PF_FEAR,p_flags+1(a3)
        move.w  #T_AFRAID,d0
        move.w  p_name(a3),d1
        bsr     name_msg
        move.w  #T_HINT_FEAR,d0
        moveq   #SF_HFEAR,d1
        bsr     hint
.sn     lea     p_size(a3),a3
        dbra    d3,.sc
        bsr     panel_show
        tst.b   e_screech(a4)   ; BAL-34 (Throb Moth): then its blow, as always
        bpl.s   .e
        moveq   #0,d5
        bra     .norm
.miss   moveq   #S_MISS,d0
        bsr     sound
        move.w  #T_MISSES,d0
        move.w  e_name(a4),d1
        bsr     name_msg
.e      bsr     pause
        movem.l (sp)+,d0-d7/a0-a4
        rts

; pick_target: -> a3 = a standing cat; the front row with FRONT_PCT %
pick_target:
        movem.l d0-d3/a0,-(sp)
        lea     v_party(a5),a3  ; a fighter keeping guard draws every attack
        moveq   #NPARTY-1,d0
.pf     tst.w   p_hp(a3)
        ble.s   .pn
        tst.w   p_guard(a3)
        beq.s   .pn
        cmp.w   #T_ROLE_FIGHTER,p_role(a3)
        beq     .e
.pn     lea     p_size(a3),a3
        dbra    d0,.pf
        moveq   #0,d2           ; d2, d3 = standing cats in front, behind
        moveq   #0,d3
        lea     v_party(a5),a0
        moveq   #NPARTY-1,d0
.cnt    tst.w   p_hp(a0)
        ble.s   .c1
        tst.w   p_row(a0)
        bne.s   .back
        addq.w  #1,d2
        bra.s   .c1
.back   addq.w  #1,d3
.c1     lea     p_size(a0),a0
        dbra    d0,.cnt
        moveq   #0,d1           ; row to aim at: 0 front, 1 back
        tst.w   d3              ; (only one row standing: that one)
        beq.s   .row
        moveq   #1,d1
        tst.w   d2
        beq.s   .row
        bsr     rand100
        cmp.w   #FRONT_PCT,d0
        bhs.s   .row
        moveq   #0,d1
        move.w  d2,d3
.row    tst.w   d1              ; the front row with the fighter and
        bne.s   .any            ; another cat: the fighter draws most hits
        cmp.w   #2,d2
        blo.s   .any
        bsr     rand100
        cmp.w   #FIGHTER_PCT,d0
        bhs.s   .any
        lea     v_party(a5),a3
        moveq   #NPARTY-1,d0
.ff     tst.w   p_hp(a3)
        ble.s   .fn
        tst.w   p_row(a3)
        bne.s   .fn
        cmp.w   #T_ROLE_FIGHTER,p_role(a3)
        beq.s   .e
.fn     lea     p_size(a3),a3
        dbra    d0,.ff
        moveq   #0,d1           ; (no fighter in front after all)
.any    move.w  d1,-(sp)        ; one of the cats in that row: the n-th
        move.w  d3,d1           ; standing one, n = random(cats there)
        tst.w   (sp)
        bne.s   .r1
        move.w  d2,d1
.r1     bsr     randn
        move.w  (sp)+,d1
        lea     v_party(a5),a3
.find   tst.w   p_hp(a3)
        ble.s   .nx
        cmp.w   p_row(a3),d1
        bne.s   .nx
        subq.w  #1,d0
        bmi.s   .e
.nx     lea     p_size(a3),a3
        bra.s   .find
.e      movem.l (sp)+,d0-d3/a0
        rts

; victory: XP for every standing cat, ranks, the group is gone
victory:
        movem.l d0-d3/a0-a3,-(sp)
        moveq   #S_VICTORY,d0
        bsr     sound
        move.w  #T_VICTORY,d0
        bsr     msg_print
        bsr     pause
.nos    move.l  v_cgrp(a5),a3
        move.l  v_cetab(a5),a0
        moveq   #0,d3           ; XP = enemy XP x count (a leader: its own)
        move.b  G_COUNT(a3),d3
        moveq   #0,d1
        move.b  G_FLAGS(a3),d1
        lsr.b   #3,d1
        beq.s   .nolead
        subq.w  #1,d3
        mulu    e_xp(a0),d3
        subq.w  #1,d1
        mulu    #e_size,d1
        lea     enemytab(pc),a1
        add.w   d1,a1
        add.w   e_xp(a1),d3
        bra.s   .xpd
.nolead mulu    e_xp(a0),d3
.xpd
        lea     v_args(a5),a2
        move.l  d3,(a2)
        move.w  #T_GAIN_XP,d0
        bsr     msg_print
        lea     v_party(a5),a3
        moveq   #NPARTY-1,d2
.cat    tst.w   p_hp(a3)
        ble     .nx
        add.w   d3,p_xp(a3)
.rank   move.w  p_rank(a3),d0   ; next rank reached?
        cmp.w   #NRANKS-1,d0
        bhs     .nx
        add.w   d0,d0
        lea     rankxp+2(pc),a0
        move.w  0(a0,d0.w),d1
        cmp.w   p_xp(a3),d1
        bhi     .nx
        addq.w  #1,p_rank(a3)
        moveq   #S_RANK,d0
        bsr     sound
        ifne    UP_HP
        addq.w  #UP_HP,p_hpbase(a3)
        addq.w  #UP_HP,p_hpmax(a3)
        addq.w  #UP_HP,p_hp(a3)
        endc
        ifne    UP_ATK
        addq.w  #UP_ATK,p_atk(a3)
        endc
        ifne    UP_DEF
        addq.w  #UP_DEF,p_def(a3)
        endc
        ifne    UP_SPD
        addq.w  #UP_SPD,p_spd(a3)
        endc
        move.w  p_name(a3),d0   ; "<cat> rises to <rank>."
        bsr     text_get
        move.l  a1,(a2)
        move.w  p_rank(a3),d0
        add.w   d0,d0
        lea     rankname(pc),a0
        move.w  0(a0,d0.w),d0
        bsr     text_get
        move.l  a1,4(a2)
        move.w  #T_RISES,d0
        bsr     msg_print
        move.w  #T_LEARNS_POUNCE,d0 ; a skill learned with this rank?
        moveq   #RANK_POUNCES,d1
        cmp.w   #T_ROLE_HUNTER,p_role(a3)
        beq.s   .learn
        move.w  #T_LEARNS_GAP,d0
        moveq   #RANK_GAPS,d1
        cmp.w   #T_ROLE_SCOUT,p_role(a3)
        bne     .rank
.learn  cmp.w   p_rank(a3),d1
        bne     .rank
        move.w  p_name(a3),d1
        bsr     name_msg
        cmp.w   #RANK_POUNCES,p_rank(a3) ; the pounce: what it does, once per game
        bne     .rank
        cmp.w   #T_ROLE_HUNTER,p_role(a3)
        bne     .rank
        move.w  #T_HINT_POUNCE,d0
        moveq   #SF_HPOUNCE,d1
        bsr     hint
        bra     .rank
.nx     lea     p_size(a3),a3
        dbra    d2,.cat
        lea     v_party(a5),a3  ; the fallen stay down (the healer's
        moveq   #NPARTY-1,d2    ; Starfolk Call, a resting place),
.wk     cmp.w   #T_ROLE_HEALER,p_role(a3) ; but the Starfolk wake a fallen
        bne.s   .wn             ; healer, so that she can call them
        tst.w   p_hp(a3)
        bgt.s   .wn
        move.w  #1,p_hp(a3)
        move.w  #T_WAKE_HEALER,d0
        move.w  p_name(a3),d1
        bsr     name_msg
.wn     lea     p_size(a3),a3
        dbra    d2,.wk
        move.l  v_cgrp(a5),a3   ; the group is gone
        bset    #GF_GONE,G_FLAGS(a3)
        moveq   #0,d0
        move.b  G_Y(a3),d0
        lsl.w   #5,d0
        moveq   #0,d1
        move.b  G_X(a3),d1
        add.w   d1,d0
        lea     v_map(a5),a0
        bclr    #CELL_GROUP,0(a0,d0.w)
        movem.l (sp)+,d0-d3/a0-a3
        rts

; foes_left: -> d0 = enemies still up, NE if any
foes_left:
        movem.l d1/a0,-(sp)
        lea     v_cfoe(a5),a0
        moveq   #0,d0
        moveq   #NFOE-1,d1
.l      tst.w   (a0)+
        beq.s   .n
        addq.w  #1,d0
.n      dbra    d1,.l
        movem.l (sp)+,d1/a0
        tst.w   d0
        rts

; foes_draw: the enemy box at the top right of the viewport (drawn on the
;            screen, so it is redrawn after every render during a fight):
;            "<n> <enemies>" (a single enemy: its name), the hit points of
;            every enemy (coloured), its picture, attack and defence, and
;            what it can do
BOXW      equ   17              ; words
BOXX      equ   VIEW_W-BOXW
BOXH      equ   94              ; lines
BOX_PICB  equ   75              ; the picture ends on this line
foes_draw:
        movem.l d0-d7/a0-a4,-(sp)
        moveq   #BOXX-1,d0      ; black, with a frame: the word left of
        moveq   #0,d1           ; the box carries the vertical line
        moveq   #BOXW+1,d2
        moveq   #BOXH,d3
        moveq   #C_BLACK,d4
        bsr     fill_rect
        moveq   #BOXX-1,d0      ; top and bottom line
        moveq   #0,d1
        moveq   #BOXW+1,d2
        moveq   #1,d3
        moveq   #C_CYAN,d4
        bsr     fill_rect
        moveq   #BOXH-1,d1
        bsr     fill_rect
        lea     SCREEN+(BOXX-1)*2,a0 ; left line: the third pixel of the word
        lea     colw(pc),a1
        move.w  2*C_CYAN(a1),d0
        and.w   #$0c0c,d0
        moveq   #BOXH-1,d1
.fl     move.w  d0,(a0)
        lea     LINEB(a0),a0
        dbra    d1,.fl
        bsr     foes_kind       ; a4 = the first enemy up, d0 = how many
        beq     .e              ; all down: nothing to show
        move.w  e_name(a4),d1
        cmp.w   #1,d0
        beq.s   .one
        lea     v_args(a5),a2
        move.l  d0,(a2)
        move.w  e_plural(a4),d0
        bsr     text_get
        move.l  a1,4(a2)
        move.w  #T_CMB_FOES,d0
        bsr     text_fmt
        bra.s   .nm
.one    move.w  d1,d0
        bsr     text_get
.nm     moveq   #BOXX,d0
        moveq   #2,d1           ; (below the frame)
        moveq   #C_WHITE,d2
        moveq   #C_BLACK,d3
        bsr     pdraw
        moveq   #0,d6           ; d6 = how far the hit points move down
        bsr     lead_line       ; a leader still up: "+ 1 <name>" below
        beq.s   .nl
        moveq   #BOXX,d0
        moveq   #LINE_H+2,d1
        moveq   #C_WHITE,d2
        moveq   #C_BLACK,d3
        bsr     pdraw
        moveq   #LINE_H,d6
.nl        move.l  v_cgrp(a5),a3   ; under it the hit points of every enemy
        moveq   #0,d7           ; still up, coloured: green above 1/2,
        move.b  G_COUNT(a3),d7  ; yellow above 1/4, else red; a single
        subq.w  #1,d7           ; enemy as "now/max"; with one-digit
        move.w  d6,-(sp)        ; maxima four to a row, with two digits
        moveq   #4,d3           ; two (field 4 or 6 wide); too many for
        moveq   #0,d4           ; two rows: only "now", five to a row
.dm     move.w  d4,d6
        add.w   d6,d6
        lea     v_cfoe(a5),a0
        tst.w   0(a0,d6.w)
        beq.s   .dn
        move.w  d4,d1
        bsr     foe_type
        cmp.w   #10,e_hp(a4)
        blo.s   .dn
        moveq   #6,d3
.dn     addq.w  #1,d4
        cmp.w   d7,d4
        bls.s   .dm
        moveq   #4,d6           ; enemies per row
        cmp.w   #4,d3
        beq.s   .pr
        moveq   #2,d6
.pr     moveq   #0,d5
        move.b  G_COUNT(a3),d5
        move.w  d6,d4
        add.w   d4,d4
        cmp.w   d4,d5           ; fits in two rows?
        bls.s   .fits
        moveq   #3,d3
        moveq   #5,d6
.fits   lea     v_cfoe(a5),a0
        moveq   #BOXX,d0        ; column
        moveq   #0,d4           ; enemy number
        lea     -12(sp),sp      ; 0-7 the number as text, 8 per row,
        move.w  d6,8(sp)        ; 10 field width, 12 the move down
        move.w  d3,10(sp)
.bar    move.w  (a0)+,d5
        beq     .nx
        move.w  d4,d1           ; (its own type: a leader)
        bsr     foe_type
        moveq   #C_RED,d2
        move.w  d5,d6
        add.w   d6,d6
        cmp.w   e_hp(a4),d6
        bls.s   .y
        moveq   #C_GREEN,d2
        bra.s   .put
.y      add.w   d6,d6
        cmp.w   e_hp(a4),d6
        bls.s   .put
        moveq   #C_YEL,d2
.put    move.l  sp,a1
        bsr     .num
        cmp.w   #3,10(sp)       ; (the short form has no maximum)
        beq.s   .z
        move.b  #'/',(a1)+
        move.w  e_hp(a4),d5
        bsr     .num
.z      lea     v_cchg(a5),a2   ; winding up a blow: "!"
        tst.b   0(a2,d4.w)
        beq.s   .z1
        move.b  #'!',(a1)+
.z1     clr.b   (a1)
        move.l  sp,a1
        moveq   #LINE_H+2,d1
        cmp.w   8(sp),d4
        blo.s   .r1
        moveq   #2*LINE_H+3,d1
.r1     add.w   12(sp),d1
        moveq   #C_BLACK,d3
        bsr     pdraw
.nx     add.w   10(sp),d0
        addq.w  #1,d4
        cmp.w   8(sp),d4
        bne.s   .nr
        moveq   #BOXX,d0
.nr     dbra    d7,.bar
        move.l  v_cgrp(a5),a3   ; UI-15: where the picture may start: under the
        moveq   #0,d5           ; last row of hit points that is in use (the
        move.b  G_COUNT(a3),d5  ; highest enemy still up)
        lea     v_cfoe(a5),a0
.hi     subq.w  #1,d5
        bmi.s   .hi0
        move.w  d5,d1
        add.w   d1,d1
        tst.w   0(a0,d1.w)
        beq.s   .hi
.hi0    moveq   #LINE_H+2,d3
        cmp.w   8(sp),d5
        blt.s   .hr
        moveq   #2*LINE_H+3,d3
.hr     add.w   12(sp),d3       ; (a leader line moves it down)
        add.w   #LINE_H+2,d3    ; below the row, a gap of 2 lines
        lea     14(sp),sp
        bsr     foes_kind       ; the first one up: picture, values, ability
        move.w  d3,-(sp)        ; (the picture bottom replaces it)
        bsr     foe_pic         ; its picture
        beq     .nopic
        movem.w (a1),d4-d7      ; x0, y0, width, height: centred, the
        move.w  (sp),d1         ; bottom: top + height, at most BOX_PICB
        add.w   d7,d1           ; (then the box is as high as before)
        cmp.w   #BOX_PICB,d1
        bls.s   .pb
        move.w  #BOX_PICB,d1
.pb     move.w  d1,(sp)
        sub.w   d7,d1
        move.w  #BOXW,d0
        sub.w   d6,d0
        lsr.w   #1,d0
        add.w   #BOXX,d0
        lea     SCREEN,a0
        mulu    #LINEB,d1
        add.l   d1,a0
        add.w   d0,d0
        add.w   d0,a0
        move.w  d6,d1
        subq.w  #1,d1
        subq.w  #1,d7
        moveq   #8,d3           ; offset of the first row pointer
.prow   moveq   #0,d2
        move.w  0(a1,d3.w),d2
        addq.w  #2,d3
        lea     0(a1,d2.l),a3
        move.l  a0,a2
        move.w  d1,d5
.pcol   move.w  (a3)+,d4        ; screen = screen & mask | data
        and.w   d4,(a2)
        move.w  (a3)+,d4
        or.w    d4,(a2)+
        dbra    d5,.pcol
        lea     LINEB(a0),a0
        dbra    d7,.prow
.nopic  move.w  (sp)+,d7        ; d7 = the picture bottom
        lea     v_args(a5),a2   ; attack and defence
        move.w  e_atk(a4),d0
        ext.l   d0
        move.l  d0,(a2)
        move.w  e_def(a4),d0
        ext.l   d0
        move.l  d0,4(a2)
        move.w  #T_CMB_STATS,d0
        bsr     text_fmt
        moveq   #BOXX,d0
        move.w  d7,d1
        addq.w  #2,d1
        moveq   #C_CYAN,d2
        moveq   #C_BLACK,d3
        bsr     pdraw
        move.w  e_trait(a4),d0  ; what it can do
        bne.s   .tr
        move.w  #T_ABL_POISON,d0
        tst.w   e_poison(a4)
        bne.s   .ab
        move.w  #T_ABL_BLEED,d0
        tst.w   e_bleed(a4)
        bne.s   .ab
        move.w  #T_ABL_NONE,d0
        bra.s   .ab
.tr     add.w   d0,d0
        lea     abltab(pc),a0
        move.w  -2(a0,d0.w),d0
.ab     bsr     text_get
        moveq   #BOXX,d0
        move.w  d7,d1
        add.w   #2+LINE_H+1,d1
        moveq   #C_YEL,d2
        moveq   #C_BLACK,d3
        bsr     pdraw
        add.w   #2+2*LINE_H+2,d7 ; the box ends here (UI-15): below it the
        cmp.w   #BOXH,d7         ; view shows again (from v_vbuf, not black)
        bhs.s   .e
        bsr     box_trim
.e      movem.l (sp)+,d0-d7/a0-a4
        rts
.num    ext.l   d5              ; d5 (0-99) as digits at a1 (no leading 0)
        divu    #10,d5
        tst.w   d5
        beq.s   .n1
        add.b   #'0',d5
        move.b  d5,(a1)+
.n1     swap    d5
        add.b   #'0',d5
        move.b  d5,(a1)+
        rts
abltab: dc.w    T_ABL_REVIVE,T_ABL_SHADOW,T_ABL_PALE,T_ABL_ELDER,T_ABL_ECHO
        dc.w    T_ABL_KEEPER,T_ABL_FEAR

; box_trim: d7 = the new height of the enemy box (< BOXH): the lines below
;           it are restored from the view buffer, the bottom line moves up
box_trim:
        movem.l d0-d7/a0-a3,-(sp)
        move.w  d7,d6           ; the first line to restore
        move.w  #BOXH-1,d5
        sub.w   d6,d5           ; (lines - 1)
        move.w  d6,d0
        mulu    #LINEB,d0
        lea     SCREEN+(BOXX-1)*2,a1
        add.l   d0,a1
        move.w  d6,d0
        mulu    #VIEWB,d0
        lea     v_vbuf(a5),a0
        add.l   #(BOXX-1)*2,a0
        add.l   d0,a0
.row    move.w  #BOXW,d4        ; BOXW + 1 words (the frame word too)
        move.l  a0,a2
        move.l  a1,a3
.col    move.w  (a2)+,(a3)+
        dbra    d4,.col
        lea     VIEWB(a0),a0
        lea     LINEB(a1),a1
        dbra    d5,.row
        moveq   #BOXX-1,d0      ; the bottom line, one above the first
        move.w  d6,d1           ; restored line
        subq.w  #1,d1
        moveq   #BOXW+1,d2
        moveq   #1,d3
        moveq   #C_CYAN,d4
        bsr     fill_rect
        movem.l (sp)+,d0-d7/a0-a3
        rts

; lead_line: -> NE and a1 = "+ 1 <name>" (in v_buf) if the group has a leader
;            that is up and is not the kind shown (a4); EQ = no such line
lead_line:
        movem.l d0-d2/a0/a2-a4,-(sp)
        move.l  v_cgrp(a5),a3
        move.b  G_FLAGS(a3),d0
        lsr.b   #3,d0
        beq.s   .no
        moveq   #0,d1
        move.b  G_COUNT(a3),d1
        subq.w  #1,d1           ; the leader's number
        move.w  d1,d2
        add.w   d2,d2
        lea     v_cfoe(a5),a0
        tst.w   0(a0,d2.w)
        beq.s   .no             ; it is down
        move.l  a4,-(sp)
        bsr     foe_type
        move.l  a4,d0
        move.l  (sp)+,a4
        cmp.l   a4,d0
        beq.s   .no             ; the leader is the kind shown
        move.l  d0,a4
        move.w  e_name(a4),d0
        bsr     text_get
        lea     v_args(a5),a2
        move.l  a1,(a2)
        move.w  #T_CMB_LEAD,d0
        bsr     text_fmt
        movem.l (sp)+,d0-d2/a0/a2-a4
        moveq   #1,d0           ; (a1 stays, NE)
        rts
.no     movem.l (sp)+,d0-d2/a0/a2-a4
        moveq   #0,d0
        rts

; foe_type: d1 = enemy number -> a4 = its type (the last of a group with a
;           leader is of the leader's type, bits 3-7 of G_FLAGS + 1)
foe_type:
        movem.l d2/a3,-(sp)
        move.l  v_cgrp(a5),a3
        moveq   #0,d2
        move.b  G_FLAGS(a3),d2
        lsr.b   #3,d2
        beq.s   .main
        move.b  G_COUNT(a3),d2
        subq.w  #1,d2
        cmp.w   d2,d1
        bne.s   .main
        moveq   #0,d2
        move.b  G_FLAGS(a3),d2
        lsr.b   #3,d2
        subq.w  #1,d2
        mulu    #e_size,d2
        lea     enemytab(pc),a4
        add.w   d2,a4
        bra.s   .e
.main   move.l  v_cetab(a5),a4
.e      movem.l (sp)+,d2/a3
        rts

; foes_kind: -> a4 = the type of the first enemy up, d0 = how many of that
;            type are up (EQ = none)
foes_kind:
        movem.l d1-d3/a0,-(sp)
        lea     v_cfoe(a5),a0
        moveq   #0,d1
.f      tst.w   (a0)+
        bne.s   .got
        addq.w  #1,d1
        cmp.w   #NFOE,d1
        blo.s   .f
        moveq   #0,d0
        bra.s   .e
.got    bsr     foe_type
        move.l  a4,d3
        moveq   #0,d0
        lea     v_cfoe(a5),a0
        moveq   #0,d1
.c      tst.w   (a0)+
        beq.s   .nx
        bsr     foe_type
        cmp.l   a4,d3
        bne.s   .nx
        addq.w  #1,d0
.nx     addq.w  #1,d1
        cmp.w   #NFOE,d1
        blo.s   .c
        move.l  d3,a4
.e      tst.w   d0
        movem.l (sp)+,d1-d3/a0
        rts

; foe_pic: a4 = the kind shown -> a1 = its picture at depth 2 (a
;          small one: 8-16 words wide), EQ = the set has none
foe_pic:
        movem.l d4-d5/a3,-(sp)
        move.l  a4,d5           ; the kind shown (a4): its number in the
        lea     enemytab(pc),a3 ; enemy table is the picture's number
        sub.l   a3,d5
        divu    #e_size,d5
        and.l   #$ffff,d5
        mulu    #12,d5          ; HS_TABLE: 3 offsets per picture
        addq.w  #4,d5           ; depth 2
        lea     v_walls(a5),a1  ; (v_sprites+HS_TABLE)
        add.l   #WALLMAX+HS_TABLE,a1
        move.l  0(a1,d5.w),d4
        beq.s   .e
        lea     v_walls(a5),a1  ; (v_sprites)
        add.l   #WALLMAX,a1
        add.l   d4,a1
        moveq   #1,d5           ; NE
.e      movem.l (sp)+,d4-d5/a3
        rts

; name_msg:     d0 = message id, d1 = text id of a name for %s
; name_num_msg: the same with d2 = number for %d
name_msg:
name_num_msg:
        movem.l d0-d2/a1-a2,-(sp)
        lea     v_args(a5),a2
        move.w  d0,-(sp)
        move.w  d1,d0
        bsr     text_get
        move.l  a1,(a2)
        ext.l   d2
        move.l  d2,4(a2)
        move.w  (sp)+,d0
        bsr     msg_print
        movem.l (sp)+,d0-d2/a1-a2
        rts

pause:  movem.l d0-d1,-(sp)     ; time to read a combat message
        moveq   #CMB_PAUSE-1,d1
.w      bsr     frame
        dbra    d1,.w
        movem.l (sp)+,d0-d1
        rts

; rand100: -> d0 = 0..99;  randn: d1 = n -> d0 = 0..n-1
rand100:
        move.l  d1,-(sp)
        moveq   #100,d1
        bsr.s   randn
        move.l  (sp)+,d1
        rts
randn:  bsr     rand            ; random word * n / 65536
        mulu    d1,d0
        clr.w   d0
        swap    d0
        rts

; clamp: d1 limited to d2..d3
clamp:  cmp.w   d2,d1
        bge.s   .lo
        move.w  d2,d1
.lo     cmp.w   d3,d1
        ble.s   .hi
        move.w  d3,d1
.hi     rts
