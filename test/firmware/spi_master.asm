; SPI mode-0 master reference sequence (program sketch)
; GPIO logical pins: 8=SCLK, 9=MOSI, 10=MISO, 11=CS_N.
; R0 contains outgoing data; R1 is the bit count; R2 is the sampled input.
        MOVI    R3, 1
        OE      R3, 8
        OE      R3, 9
        OE      R3, 11
        MOVI    R3, 0
        OUT     R3, 8          ; CPOL=0
        OUT     R3, 11         ; assert CS_N low
        MOVI    R1, 8
bit_loop:
        OUT     R0, 9
        SHL     R3, R3, R4     ; delay/clock low phase (R4=1)
        OUT     R3, 8          ; rising edge
        IN      R2, 10         ; sample MISO
        OUT     R3, 8          ; return clock low after toggling R3 in full program
        DEC     R1
        JNZ     R1, bit_loop
        MOVI    R3, 1
        OUT     R3, 11         ; deassert CS_N
        HALT
