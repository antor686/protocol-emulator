; I2C controller reference sequence (program sketch)
; GPIO logical pins: 8=SCL, 9=SDA. Both are open-drain: output 0 or release OE.
; External pull-up resistors are required. R0/R1 are used for data and bit count.
        MOVI    R2, 0
        OUT     R2, 8
        OUT     R2, 9
        OE      R2, 8          ; drive SCL low
        OE      R2, 9          ; drive SDA low
        MOVI    R2, 1
        OE      R2, 8          ; release SCL
        OE      R2, 9          ; release SDA
        HALT
