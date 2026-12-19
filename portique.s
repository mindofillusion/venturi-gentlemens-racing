        org $f2670
        ; Entered only in the final 96 positions. Split screen and
        ; the banked venue keep their own sprite allocations.
        tst.w $1006dc.l
        beq.w $efd5c
        tst.w $100e60.l
        beq.w $efd5c
        jsr $fae9a.l
        jmp $1148.l
after:
        tst.w $1006dc.l
        beq.s second
        lea $100220.l,a6
        cmpi.w #1856,12(a6)
        blo.s normal
        tst.w $100e60.l
        beq.s normal
        ; Move the existing clear and draw across the normal wait.
        ; Do not advance the race clock or wait for a second blank.
        move.w $100200.l,d7
.wait:  cmp.w $100200.l,d7
        beq.s .wait
        lea $3c0000.l,a2
        move.w #1,4(a2)
        move.w #$8254,(a2)+
        moveq #0,d0
        moveq #37,d1
.clear: move.w d0,(a2)
        dbra d1,.clear
        jsr $fb514.l
        jmp $4ba.l
normal: jmp $4ac.l
second: jmp $870.l

