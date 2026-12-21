; UART 8N1 transmitter reference sequence (program sketch)
; GPIO logical pin 8 is TX. R0 holds the byte, R1 is the bit counter.
; The host preloads R0 through the register/debug interface before starting.
; DELAY immediate is the number of extra core cycles after the instruction cycle.
        OE      R2, 8          ; R2 must contain 1
        MOVI    R2, 1
        OE      R2, 8
        MOVI    R3, 0
        OUT     R3, 8          ; start bit
        DELAY   6249           ; example divider for 9600 baud at 60 MHz
        MOVI    R1, 8
bit_loop:
        OUT     R0, 8          ; data bit 0
        SHR     R0, R0, R4     ; R4 must contain 1
        DELAY   6249
        DEC     R1
        JNZ     R1, bit_loop
        MOVI    R3, 1
        OUT     R3, 8          ; stop bit
        DELAY   6249
        HALT
