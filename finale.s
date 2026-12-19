        org $2ff280
        ; Invoked after the finish, bank 1 mapped and HUD cleared.
        ; A non-qualifying finish never opens the celebration.
        moveq #0,d6
        tst.w $100f62.l
        beq.s career
        cmpi.w #1,$100670.l
        beq.s draw
        tst.w $100204.l
        beq.s results
        cmpi.w #1,$100672.l
        beq.s draw
        bra.s results
career:
        cmpi.w #10,$100202.l
        bne.s results
        cmpi.w #11,$100f8a.l
        bne.s results
        cmpi.w #2,$100f96.l
        bne.s results
        cmpi.w #1,$100670.l
        bne.s results
        moveq #1,d6
        bra.s draw
results:
        jmp $2fe610.l
draw:
        moveq #$37,d0
        sub.b d6,d0
        move.b d0,$320000.l
        lea $3c0000.l,a5
        lea 2(a5),a6
        move.w #1,4(a5)
        lea colors(pc),a0
        lea $400180.l,a1
        moveq #47,d0
.colors:move.w (a0)+,(a1)+
        dbra d0,.colors
        lea $f3132.l,a0
        moveq #15,d0
.copy:  move.w (a0)+,(a1)+
        dbra d0,.copy
        move.w colors+2(pc),$401ffe.l
        lea panel(pc),a0
        lea heading(pc),a1
        moveq #64,d0
        moveq #18,d7
.col:   move.w d0,(a5)
        move.w #$c10,d1
        moveq #3,d5
.top:   move.w (a0)+,(a6)
        move.w d1,(a6)
        dbra d5,.top
        move.w #$d10,d1
        moveq #4,d5
.sky:   move.w (a0)+,(a6)
        move.w d1,(a6)
        dbra d5,.sky
        move.w #$e10,d1
        rept 2
        move.w (a0)+,(a6)
        move.w d1,(a6)
        endr
        tst.w d6
        beq.s .bonus
        move.w (a1)+,(a6)
        addq.l #2,a0
        bra.s .attr
.bonus: move.w (a0)+,(a6)
.attr:  move.w d1,(a6)
        rept 2
        move.w (a0)+,(a6)
        move.w d1,(a6)
        endr
        addi.w #64,d0
        dbra d7,.col
        ; Two copies of each strip share the same patterns. There are
        ; always 304 px between origins even across the screen wrap.
        lea scenery(pc),a0
        moveq #1,d6
.layer: movea.l a0,a1
        moveq #1,d5
.twice: movea.l a1,a0
        moveq #18,d7
.strip: move.w d0,(a5)
        move.w (a0)+,(a6)
        move.w #$d10,(a6)
        move.w #$e10,d1
        tst.w d6
        beq.s .lane
        move.w #$d10,d1
        move.w (a0)+,(a6)
        move.w d1,(a6)
.lane:  rept 2
        move.w (a0)+,(a6)
        move.w d1,(a6)
        endr
        addi.w #64,d0
        dbra d7,.strip
        dbra d5,.twice
        dbra d6,.layer
        ; 1..19 static, 20..57 grandstand, 58..95 track, 96..143 paper, 144..155 car
        move.w #144*64,d0
        lea soles(pc),a0
        move.w #$b710,d1
        moveq #11,d7
.car:   move.w d0,(a5)
        rept 2
        move.w d1,(a6)
        move.w #$f40,(a6)
        addq.w #1,d1
        endr
        move.w d1,(a6)
        ; Wheel row 2 is in C1 for only the four animated columns.
        move.w #$f40,d2
        cmpi.w #145*64,d0
        blo.s .plain
        cmpi.w #146*64,d0
        bls.s .rim
        cmpi.w #152*64,d0
        blo.s .plain
        cmpi.w #153*64,d0
        bhi.s .plain
.rim:   move.w #$f10,d2
.plain: move.w d2,(a6)
        addq.w #1,d1
        move.w (a0)+,(a6)
        move.w #$f10,(a6)
        addq.w #1,d1
        addi.w #64,d0
        dbra d7,.car
        move.w #$8001,(a5)
        move.w #154,d0
.zoom:  move.w #$fff,(a6)
        dbra d0,.zoom
        move.w #$8401,(a5)
        move.w #$400,(a6)
        ; Constant paper attributes, tile indices selected each tick.
        move.w #96*64+1,d0
        moveq #47,d1
.paper: move.w d0,(a5)
        move.w #$c10,(a6)
        addi.w #64,d0
        dbra d1,.paper
        move.w #$8490,(a5)
        move.w #$2000,(a6)
        moveq #0,d5
        moveq #0,d6
        bsr tick
        move.w #$8201,(a5)
        move.w #$f80e,(a6)
        moveq #64,d1
        moveq #17,d0
.back:  move.w d1,(a6)
        dbra d0,.back
        move.w #$8214,(a5)
        moveq #3,d2
.layers:move.w #$d804,d0
        btst #1,d2
        bne.s .stands
        move.w #$b803,d0
.stands:move.w d0,(a6)
        rept 9
        move.w d1,(a6)
        endr
        move.w d0,(a6)
        rept 8
        move.w d1,(a6)
        endr
        dbra d2,.layers
        move.w #$8290,(a5)
        move.w #$c604,(a6)
        moveq #10,d0
.front: move.w d1,(a6)
        dbra d0,.front
        bra.s .update
.wait:  bsr tick
.update:bsr.w moveCar
        bsr.w shower

        move.w d5,d0
        andi.w #127,d0
        cmpi.w #15,d0
        bhi.s .button
        add.w d0,d0
        lea gloss(pc),a0
        move.w (a0,d0.w),$400196.l
.button:move.b $300000.l,d0
        tst.w $100204.l
        beq.s .one
        and.b $340000.l,d0
.one:   andi.b #$10,d0
        bne.s .up
        tst.b d6
        bne.s .done
.up:    move.b d0,d6
        addq.w #1,d5
        ; LCM of 1216 (stands), 608 (ground), 192 (tyres), 1024 (paper).
        cmpi.w #58368,d5
        bne.w .wait
        moveq #0,d5
        bra.w .wait
.done:  move.b #$15,$320000.l
        move.w #$8201,(a5)
        move.w #154,d0
.hide:  move.w #0,(a6)
        dbra d0,.hide
        bra.w results
tick:   move.w $100200.l,d7
.loop:  cmp.w $100200.l,d7
        beq.s .loop
        rts
moveCar:
        ; A tracking camera. Road moves one pixel in two ticks, stands
        ; in four, distant skyline and presentation stay stationary.
        moveq #0,d0
        move.w d5,d0
        lsr.w #2,d0
        move.w #$8414,d1
        bsr.s scroll
        moveq #0,d0
        move.w d5,d0
        lsr.w #1,d0
        move.w #$843a,d1
        bsr.s scroll
        moveq #0,d0
        move.w d5,d0
        lsr.w #1,d0
        ; 96 pixels per wheel revolution, phase tied to displacement.
        andi.l #$ffff,d0
        divu.w #3,d0
        andi.w #31,d0
        lsl.w #4,d0
        lea wheels(pc),a0
        adda.w d0,a0
        move.w #2,4(a5)
        move.w #145*64+4,(a5)
        move.w (a0)+,(a6)
        move.w (a0)+,(a6)
        move.w #146*64+4,(a5)
        move.w (a0)+,(a6)
        move.w (a0)+,(a6)
        move.w #152*64+4,(a5)
        move.w (a0)+,(a6)
        move.w (a0)+,(a6)
        move.w #153*64+4,(a5)
        move.w (a0)+,(a6)
        move.w (a0)+,(a6)
        rts
scroll: divu.w #304,d0
        swap d0
        neg.w d0
        addq.w #8,d0
        ; Park invisible half-strips outside the 304 px window. Long
        ; unsplit chains would wrap on the opposite side of the 512 px plane.
        bsr.s .place
        addi.w #160,d0
        addi.w #10,d1
        bsr.s .place
        addi.w #144,d0
        addi.w #9,d1
        bsr.s .place
        addi.w #160,d0
        addi.w #10,d1
.place: move.w d0,d2
        cmpi.w #-152,d2
        ble.s .park
        cmpi.w #312,d2
        blt.s .show
.park:  move.w #320,d2
.show:  lsl.w #7,d2
        move.w d1,(a5)
        move.w d2,(a6)
        rts
shower:
        lea drops(pc),a0
        lea sway(pc),a2
        lea paper(pc),a3
        move.w d5,d7
        move.w #$200,4(a5)
        move.w #96*64,d4
        move.w #$8260,d3
.loop:  moveq #0,d0
        move.b (a0)+,d0
        move.w d0,d2
        lsr.w #2,d2
        add.w d2,d0
        move.w d7,d1
        cmpi.w #$8270,d3
        blo.s .fall
        lsr.w #1,d1
        cmpi.w #$8280,d3
        blo.s .fall
        add.w d7,d1
        lsr.w #1,d1
.fall:  add.b (a0)+,d1
        move.w d7,d2
        add.b (a0)+,d2
        andi.w #127,d2
        move.b (a2,d2.w),d2
        ext.w d2
        add.w d2,d0
        ; Hardware Y is inverted. First 100 rows are above the screen.
        andi.w #255,d1
        subi.w #84,d1
        neg.w d1
        lsl.w #7,d1
        addq.w #1,d1
        lsl.w #7,d0
        move.w d3,(a5)
        move.w d1,(a6)
        move.w d0,(a6)
        moveq #0,d2
        move.b (a0)+,d2
        move.w d7,d0
        add.w d3,d0
        lsr.w #2,d0
        andi.w #6,d0
        add.w d0,d2
        move.w d4,(a5)
        move.w (a3,d2.w),(a6)
        addi.w #64,d4
        addq.w #1,d3
        cmpi.w #$8290,d3
        bne.s .loop
        move.w #1,4(a5)
        rts
scenery: incbin "suivi.bin"
soles:  incbin "sol.bin"
wheels: incbin "rotation.bin"
paper:  incbin "papier.bin"
drops:  incbin "averses.bin"
sway:   incbin "vent.bin"

colors: incbin "couleurs.bin"
gloss:  incbin "eclat.bin"
heading: incbin "variante.bin"
panel:  incbin "tableau.bin"


