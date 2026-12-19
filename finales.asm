    org $b00
    jp choose
    jp tick
; Z80 fixed ROM. No changes to the music banks or to the sound command FIFO.
song equ $f823
cursor equ $f802
outptr equ $f82a
srcptr equ $f82c
remain equ $f82e
row equ $f840
window equ $fa00
choose:
    cp $36
    jp c,$600
    cp $38
    jp nc,$600
    ld hl,career
    cp $37
    jr nz,start
    ld hl,endurance
start:
    ld (cursor),hl
    xor a
    ld ($f800),a
    ld (remain),a
    call $983
    ld de,$1001
    call $535
    ld hl,window
    ld (outptr),hl
    ld a,$fe
    ld (song),a
    jp prepare
tick:
    cp $fe
    jr z,play
    ld hl,(cursor)
    jp $9c8
; Prepared in advance so the musical timing is independent of LZ matches.
play:
    ld hl,row
.next:
    ld c,(hl)
    inc hl
    ld a,c
    or a
    jr z,prepare
    ld d,(hl)
    inc hl
    ld e,(hl)
    inc hl
    out (c),d
    nop
    nop
    nop
    nop
    inc c
    out (c),e
    ld b,9
.wait:
    djnz .wait
    jr .next
prepare:
    ld de,row
.next:
    call token
    or a
    jr z,.ready
    ld b,0
    cp $bd
    jr c,.direct
    push af
    call token
    ld l,a
    ld h,0
    pop af
    ld bc,189
    add hl,bc
    cp $be
    jr nz,.lookup
    add hl,bc
    jr .lookup
.direct:
    ld l,a
    ld h,b
.lookup:
    ld b,h
    ld c,l
    add hl,hl
    add hl,bc
    ld bc,dict-3
    add hl,bc
    ldi
    ldi
    ldi
    jr .next
.ready:
    ld (de),a
    ret
; Tokens are one byte, even within escaped writes. Each block starts with
; an empty history. Matches may overlap and can span any number of ticks.
token:
    ld a,(remain)
    or a
    jr nz,.copy
.read:
    ld hl,(cursor)
    ld a,(hl)
    inc hl
    ld (cursor),hl
    cp $bf
    jr c,.save
    jr nz,.match
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    ld (cursor),hl
    ld hl,window
    ld (outptr),hl
    jr .read
.match:
    ld b,a
    and 3
    add a,high window
    ld c,(hl)
    inc hl
    ld (cursor),hl
    ld h,a
    ld l,c
    ld (srcptr),hl
    ld a,b
    and $3c
    rrca
    rrca
    add a,3
.copy:
    dec a
    ld (remain),a
    ld hl,(srcptr)
    ld c,(hl)
    call advance
    ld (srcptr),hl
    ld a,c
.save:
    ld hl,(outptr)
    ld (hl),a
    ld c,a
    call advance
    ld (outptr),hl
    ld a,c
    ret
advance:
    inc hl
    ld a,h
    cp $fe
    ret nz
    ld h,high window
    ret
dict:
    incbin "dict.bin"
career:
    incbin "tour.bin"
    db $bf
    dw refrain
refrain:
    incbin "tour-loop.bin"
    db $bf
    dw refrain
endurance:
    incbin "aube.bin"
    db $bf
    dw sarthe
sarthe:
    incbin "aube-loop.bin"
    db $bf
    dw sarthe


