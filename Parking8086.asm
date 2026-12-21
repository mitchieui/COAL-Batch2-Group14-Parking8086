TITLE Parking Lot Ticketing and Fee Calculator
; coal batch 2 (group 14)
; antolin, anicah kim
; bon, armon andrei
; montales, mitch

.MODEL SMALL
.STACK 0200H

INPUT_BUF_CAP   EQU 16

.DATA
IN_BUF          DB INPUT_BUF_CAP DUP(0)
IN_LEN          DB 0

; menu and prompts
CRLF            DB 13,10,'$'
MENU_HDR        DB '========================================',13,10
                DB '   8086 PARKING TICKETING & FEE SYSTEM',13,10
                DB '========================================',13,10
                DB '[6] Exit Program',13,10
                DB '----------------------------------------',13,10,'$'
PR_MENU         DB 'Enter Choice: $'

ERR_MENU        DB '[ERR] Choose a listed menu option.',13,10,'$'

MSG_EXIT        DB 13,10,'Exiting Parking System. Goodbye!',13,10,'$'

.CODE
; main menu
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX
    MOV AX, 0003H
    INT 10H

MENU_LOOP:
    CALL CLEAR_SCREEN
    LEA DX, MENU_HDR
    CALL PRINT_STR

MENU_RETRY:
    LEA DX, PR_MENU
    MOV BL, 1
    CALL READ_UINT16
    JC MENU_INVALID
    CMP AX, 6
    JE EXIT_PROGRAM

MENU_INVALID:
    LEA DX, ERR_MENU
    CALL PRINT_STR
    JMP MENU_RETRY

EXIT_PROGRAM:
    LEA DX, MSG_EXIT
    CALL PRINT_STR
    MOV AX, 4C00H
    INT 21H
MAIN ENDP

; keyboard input
READ_UINT16 PROC
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    CALL PRINT_STR
    CALL READ_LINE
    XOR CX, CX
    MOV CL, IN_LEN
    JCXZ NUM_ERROR
    CMP CL, BL
    JA NUM_ERROR

    XOR AX, AX
    XOR SI, SI
    MOV BX, 10
NUM_DIGIT:
    CMP IN_BUF[SI], '0'
    JB NUM_ERROR
    CMP IN_BUF[SI], '9'
    JA NUM_ERROR
    MUL BX
    MOV DL, IN_BUF[SI]
    SUB DL, '0'
    ADD AX, DX
    INC SI
    LOOP NUM_DIGIT
    CLC
    JMP NUM_DONE
NUM_ERROR:
    STC
NUM_DONE:
    POP SI
    POP DX
    POP CX
    POP BX
    RET
READ_UINT16 ENDP

READ_LINE PROC
    PUSH AX
    PUSH BX
    PUSH DX
    XOR BX, BX
LINE_READ:
    MOV AH, 08H
    INT 21H
    CMP AL, 0DH
    JE LINE_ENTER
    CMP AL, 08H
    JE LINE_BACK
    CMP AL, 00H
    JE LINE_EXTENDED
    CMP AL, 20H
    JB LINE_READ
    CMP AL, 7EH
    JA LINE_READ
    CMP BX, INPUT_BUF_CAP
    JAE LINE_READ
    MOV IN_BUF[BX], AL
    INC BX
    MOV DL, AL
    CALL PRINT_CHAR
    JMP LINE_READ

LINE_EXTENDED:
    MOV AH, 08H
    INT 21H
    JMP LINE_READ

LINE_BACK:
    CMP BX, 0
    JE LINE_READ
    DEC BX
    MOV DL, 08H
    CALL PRINT_CHAR
    MOV DL, ' '
    CALL PRINT_CHAR
    MOV DL, 08H
    CALL PRINT_CHAR
    JMP LINE_READ

LINE_ENTER:
    MOV IN_LEN, BL
    CALL PRINT_NEWLINE
    POP DX
    POP BX
    POP AX
    RET
READ_LINE ENDP

; screen output
CLEAR_SCREEN PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    MOV AX, 0600H
    MOV BH, 07H
    XOR CX, CX
    MOV DX, 184FH
    INT 10H
    MOV AH, 02H
    XOR BH, BH
    XOR DX, DX
    INT 10H
    POP DX
    POP CX
    POP BX
    POP AX
    RET
CLEAR_SCREEN ENDP

PRINT_STR PROC
    PUSH AX
    MOV AH, 09H
    INT 21H
    POP AX
    RET
PRINT_STR ENDP

PRINT_CHAR PROC
    PUSH AX
    MOV AH, 02H
    INT 21H
    POP AX
    RET
PRINT_CHAR ENDP

PRINT_NEWLINE PROC
    PUSH DX
    LEA DX, CRLF
    CALL PRINT_STR
    POP DX
    RET
PRINT_NEWLINE ENDP

END MAIN
