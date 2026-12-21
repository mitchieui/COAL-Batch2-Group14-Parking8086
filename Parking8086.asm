TITLE Parking Lot Ticketing and Fee Calculator
; COAL Batch 2 (Group 14)
; Parking Lot Ticketing and Fee Calculator
; 
; Antolin, Anicah Kim
; Bon, Armon Andrei
; Montales, Mitch
;   


.MODEL SMALL
.STACK 0200H

.DATA
MENU_HDR        DB '========================================',13,10
                DB '   8086 PARKING TICKETING & FEE SYSTEM',13,10
                DB '========================================',13,10,'$'

.CODE
; initialize the data segment and the text display
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX
    MOV AX, 0003H               ; set the display to 80x25 text mode
    INT 10H

    LEA DX, MENU_HDR
    CALL PRINT_STR

    MOV AX, 4C00H               ; exit with status 0
    INT 21H
MAIN ENDP

; print the string at ds:dx up to the first '$'
PRINT_STR PROC
    PUSH AX
    MOV AH, 09H
    INT 21H
    POP AX
    RET
PRINT_STR ENDP

END MAIN
