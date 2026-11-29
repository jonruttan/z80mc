        ORG     100h
BDOS    EQU     0005h   ; BDOS entry point
START:  MVI     C,9     ; BDOS function: output string
        LXI     D,MSG$  ; address of msg
        CALL    BDOS
        RET
MSG$:   DB      'Hello, world!$'
        END

