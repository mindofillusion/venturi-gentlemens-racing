        org $2ff150
        ; D6 = 8*motif + 4*left. D3 = width per original strip.
        ; Bank 0 is already mapped by the scenery emitter.
        lea $f3d90.l,a0
        cmpi.w #12,d3
        bls.s small
        jmp $fbd5a.l
small:
        move.w 2(a0,d6.w),d4
        andi.w #$ff00,d4
        ori.w #$10,d4
        lea sizes(pc),a0
        move.w d3,d7
        add.w d7,d7
        move.w (a0,d7.w),d7
        lea atlas(pc),a0
        adda.w d7,a0
        adda.w d6,a0
        moveq #1,d7
        cmpi.w #8,d3
        bls.s two
        lsr.w #1,d6
        adda.w d6,a0
        addq.w #1,d7
two:
        lsl.w #7,d1
        lsl.w #4,d3
        subi.w #1,d3
        ori.w #$f00,d3
        lea $3c0000.l,a1
        lea 2(a1),a2
        move.w d0,d6
        ori.w #$8000,d6
        move.w d6,(a1)
        move.w d3,(a2)
        move.w d3,(a2)
        move.w d3,(a2)
        addi.w #$200,d6
        move.w d6,(a1)
        move.w d2,(a2)
        move.w d2,(a2)
        tst.w d7
        cmpi.w #1,d7
        beq.s blank
        move.w d2,(a2)
        bra.s xcoord
blank:  moveq #0,d5
        move.w d5,(a2)
xcoord: moveq #0,d5
        move.w d5,(a2)
        addi.w #$200,d6
        move.w d6,(a1)
        move.w d1,(a2)
        addi.w #$800,d1
        move.w d1,(a2)
        addi.w #$800,d1
        move.w d1,(a2)
        lsl.w #6,d0
        move.w #$8436,d1
        moveq #$40,d2
next:
        move.w d0,(a1)
        move.w (a0)+,d3
        rept 4
        move.w d3,(a2)
        move.w d4,(a2)
        addq.w #1,d3
        endr
        rept 3
        move.w d1,(a2)
        move.w d2,(a2)
        endr
        addi.w #64,d0
        dbra d7,next
        rts
sizes:  dc.w 0,0,0,0,0,0,0,320,640,960,1440,1920,2400
atlas:
        incbin "adresses.bin"

