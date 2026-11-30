        ORG     0100H           ; CP/M loads .COM files at 0100H

        ; === Constants ===
MOUNT_IMAGE     EQU 00E3H       ; From Z80MC_GO.LST

        ; Drive B = 1  buffer = SDISK_BASE + 1 * 20H = FBA0H
        LD      HL,FILENAME     ; HL = pointer to zero-terminated filename
        LD      DE,0FBA0H       ; DE = SDISKB

        CALL    MOUNT_IMAGE     ; Call mount routine in Z80MC_GO
        JP      0000H           ; Return to CP/M

FILENAME:       DB "DISK-C.BIN",0

        END

