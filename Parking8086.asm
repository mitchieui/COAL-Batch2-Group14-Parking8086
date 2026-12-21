TITLE Parking Lot Ticketing and Fee Calculator
; coal batch 2 (group 14)
; antolin, anicah kim
; bon, armon andrei
; montales, mitch

.MODEL SMALL
.STACK 0200H

MAX_SLOTS       EQU 10
PLATE_SIZE      EQU 12
MIN_ID          EQU 1001
MAX_ID          EQU 9999
MAX_HOUR        EQU 23
INPUT_BUF_CAP   EQU 16
COLON_CHAR      EQU 3AH

.DATA
; parking records
TICKET_IDS      DW 10 DUP(0)
PLATE_STRS      DB 120 DUP(' ')
VEH_TYPE        DB 10 DUP(0)
ENTRY_HOUR      DB 10 DUP(0)

; entry counts
OCCUPIED_SLOTS  DW 0
VEHICLES_SERVED DW 0
TYPE_COUNT      DW 0, 0, 0

IN_BUF          DB INPUT_BUF_CAP DUP(0)
IN_LEN          DB 0

; ticket details
TMP_ID          DW 0
TMP_PLATE       DB PLATE_SIZE DUP(' ')
TMP_TYPE        DB 0
TMP_HOUR        DB 0

; menu and prompts
CRLF            DB 13,10,'$'
LINE_EQ         DB '===========================================================',13,10,'$'
LINE_DASH       DB '-----------------------------------------------------------',13,10,'$'
MENU_HDR        DB '========================================',13,10
                DB '   8086 PARKING TICKETING & FEE SYSTEM',13,10
                DB '========================================',13,10
                DB '[1] Log Vehicle Entry (Issue Ticket)',13,10
                DB '[3] View Live Parking Slot Map',13,10
                DB '[6] Exit Program',13,10
                DB '----------------------------------------',13,10,'$'
PR_MENU         DB 'Enter Choice: $'
PR_ID           DB 'Enter Ticket ID (1001-9999): $'
PR_PLATE        DB 'Enter Plate / Owner (1-12 chars): $'
PR_TYPE         DB 'Select Vehicle Type [1-Moto, 2-Sedan, 3-SUV]: $'
PR_ENTRY        DB 'Enter Entry Hour (0-23): $'

ERR_MENU        DB '[ERR] Choose a listed menu option.',13,10,'$'
ERR_FULL        DB '[ERR] Parking lot is full (10/10 slots occupied).',13,10,'$'
ERR_ID          DB '[ERR] Enter a 4-digit ID from 1001 to 9999.',13,10,'$'
ERR_DUP         DB '[ERR] This Ticket ID is already active.',13,10,'$'
ERR_PLATE       DB '[ERR] Enter 1-12 printable characters, not just spaces.',13,10,'$'
ERR_TYPE        DB '[ERR] Choose vehicle type 1, 2 or 3.',13,10,'$'
ERR_HOUR        DB '[ERR] Enter a whole hour from 0 to 23.',13,10,'$'

MSG_ISSUED      DB '[OK] Ticket $'
MSG_SLOT        DB ' issued. Assigned to Slot $'
MSG_PERIOD      DB '.',13,10,'$'
MSG_PAUSE       DB 13,10,'Press any key to return to menu...$'
MSG_EXIT        DB 13,10,'Exiting Parking System. Goodbye!',13,10,'$'

; slot map labels
MAP_TITLE       DB '                 LIVE PARKING LOT SLOT MAP',13,10,'$'
COL_HEADINGS    DB 'SLOT  STATUS      TICKET  PLATE/OWNER   TYPE        ENTRY',13,10,'$'
TXT_VACANT      DB '   [VACANT]    ----    ------------  ----------  --:--',13,10,'$'
TXT_OCCUPIED    DB '   [OCCUPIED]  $'
TXT_MOTO        DB 'Motorcycle$'
TXT_SEDAN       DB 'Sedan/Car $'
TXT_SUV         DB 'SUV/Van   $'
TWO_SPACES      DB '  $'
FOUR_SPACES     DB '    $'
TIME_END        DB ':00$'

SUM_COUNT       DB 'Current Lot Occupancy       ',COLON_CHAR,' $'
SUM_CAPACITY    DB ' / 10 slots occupied',13,10,'$'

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
    CMP AX, 1
    JE CALL_ENTRY
    CMP AX, 3
    JE CALL_MAP
    CMP AX, 6
    JE EXIT_PROGRAM

MENU_INVALID:
    LEA DX, ERR_MENU
    CALL PRINT_STR
    JMP MENU_RETRY

CALL_ENTRY:
    CALL DO_ENTRY
    JMP MENU_RETURN

CALL_MAP:
    CALL DO_SLOT_MAP

MENU_RETURN:
    CALL PAUSE_KEY
    JMP MENU_LOOP

EXIT_PROGRAM:
    LEA DX, MSG_EXIT
    CALL PRINT_STR
    MOV AX, 4C00H
    INT 21H
MAIN ENDP

; vehicle entry
DO_ENTRY PROC
    CALL PRINT_NEWLINE
    CMP OCCUPIED_SLOTS, MAX_SLOTS
    JB ENTRY_ID
ENTRY_FULL:
    LEA DX, ERR_FULL
    CALL PRINT_STR
    RET

ENTRY_ID:
    CALL READ_TICKET
    CALL FIND_TICKET
    JC ENTRY_UNIQUE
    LEA DX, ERR_DUP
    CALL PRINT_STR
    JMP ENTRY_ID

ENTRY_UNIQUE:
    MOV TMP_ID, AX
    XOR AX, AX
    CALL FIND_TICKET
    JC ENTRY_FULL

    CALL READ_PLATE
ENTRY_TYPE:
    LEA DX, PR_TYPE
    MOV BL, 1
    CALL READ_UINT16
    JC ENTRY_BAD_TYPE
    CMP AX, 1
    JB ENTRY_BAD_TYPE
    CMP AX, 3
    JBE ENTRY_READ_HOUR
ENTRY_BAD_TYPE:
    LEA DX, ERR_TYPE
    CALL PRINT_STR
    JMP ENTRY_TYPE

ENTRY_READ_HOUR:
    MOV TMP_TYPE, AL
    LEA DX, PR_ENTRY
    CALL READ_HOUR
    MOV TMP_HOUR, AL

    CALL PLATE_OFFSET
    PUSH DI
    XOR DI, DI
    MOV CX, PLATE_SIZE
ENTRY_COPY:
    MOV AL, TMP_PLATE[DI]
    MOV PLATE_STRS[BX], AL
    INC DI
    INC BX
    LOOP ENTRY_COPY
    POP DI

    MOV AL, TMP_TYPE
    MOV VEH_TYPE[SI], AL
    MOV AL, TMP_HOUR
    MOV ENTRY_HOUR[SI], AL
    MOV AX, TMP_ID
    MOV TICKET_IDS[DI], AX
    INC OCCUPIED_SLOTS
    INC VEHICLES_SERVED
    CALL TYPE_OFFSET
    INC TYPE_COUNT[BX]

    LEA DX, MSG_ISSUED
    CALL PRINT_STR
    MOV AX, TICKET_IDS[DI]
    CALL PRINT_UINT16
    LEA DX, MSG_SLOT
    CALL PRINT_STR
    MOV AX, SI
    INC AX
    CALL PRINT_UINT16
    LEA DX, MSG_PERIOD
    CALL PRINT_STR
    RET
DO_ENTRY ENDP

; live slot map
DO_SLOT_MAP PROC
    LEA DX, MAP_TITLE
    CALL SHOW_TITLE
    CALL PRINT_COLUMNS
    XOR SI, SI
    XOR DI, DI
MAP_LOOP:
    CALL PRINT_SLOT
    INC SI
    ADD DI, 2
    CMP SI, MAX_SLOTS
    JB MAP_LOOP

    LEA DX, LINE_EQ
    CALL PRINT_STR
    CALL PRINT_OCCUPANCY
    RET
DO_SLOT_MAP ENDP

; ticket lookup
FIND_TICKET PROC
    XOR SI, SI
    XOR DI, DI
FIND_NEXT:
    CMP TICKET_IDS[DI], AX
    JE FIND_MATCH
    INC SI
    ADD DI, 2
    CMP SI, MAX_SLOTS
    JB FIND_NEXT
    STC
    RET
FIND_MATCH:
    CLC
    RET
FIND_TICKET ENDP

TYPE_OFFSET PROC
    XOR BX, BX
    MOV BL, VEH_TYPE[SI]
    DEC BX
    ADD BX, BX
    RET
TYPE_OFFSET ENDP

PLATE_OFFSET PROC
    MOV AX, PLATE_SIZE
    MUL SI
    MOV BX, AX
    RET
PLATE_OFFSET ENDP

; slot map display
PRINT_COLUMNS PROC
    LEA DX, COL_HEADINGS
    CALL PRINT_STR
    LEA DX, LINE_DASH
    CALL PRINT_STR
    RET
PRINT_COLUMNS ENDP

PRINT_SLOT PROC
    MOV DL, ' '
    CALL PRINT_CHAR
    MOV AX, SI
    INC AX
    CALL PRINT_TWO
    CMP TICKET_IDS[DI], 0
    JNE SLOT_ACTIVE
    LEA DX, TXT_VACANT
    CALL PRINT_STR
    RET
SLOT_ACTIVE:
    LEA DX, TXT_OCCUPIED
    CALL PRINT_STR
    MOV AX, TICKET_IDS[DI]
    CALL PRINT_UINT16
    LEA DX, FOUR_SPACES
    CALL PRINT_STR
    CALL PRINT_PLATE
    LEA DX, TWO_SPACES
    CALL PRINT_STR
    CALL PRINT_TYPE
    LEA DX, TWO_SPACES
    CALL PRINT_STR
    MOV AL, ENTRY_HOUR[SI]
    CALL PRINT_TIME
    CALL PRINT_NEWLINE
    RET
PRINT_SLOT ENDP

PRINT_TYPE PROC
    LEA DX, TXT_MOTO
    CMP VEH_TYPE[SI], 1
    JE TYPE_READY
    LEA DX, TXT_SEDAN
    CMP VEH_TYPE[SI], 2
    JE TYPE_READY
    LEA DX, TXT_SUV
TYPE_READY:
    CALL PRINT_STR
    RET
PRINT_TYPE ENDP

PRINT_PLATE PROC
    CALL PLATE_OFFSET
    MOV CX, PLATE_SIZE
PLATE_LOOP:
    MOV DL, PLATE_STRS[BX]
    CALL PRINT_CHAR
    INC BX
    LOOP PLATE_LOOP
    RET
PRINT_PLATE ENDP

PRINT_OCCUPANCY PROC
    LEA DX, SUM_COUNT
    CALL PRINT_STR
    MOV AX, OCCUPIED_SLOTS
    CALL PRINT_UINT16
    LEA DX, SUM_CAPACITY
    CALL PRINT_STR
    RET
PRINT_OCCUPANCY ENDP

; entry validation
READ_TICKET PROC
ID_RETRY:
    LEA DX, PR_ID
    MOV BL, 4
    CALL READ_UINT16
    JC ID_INVALID
    CMP AX, MIN_ID
    JB ID_INVALID
    CMP AX, MAX_ID
    JBE ID_VALID
ID_INVALID:
    LEA DX, ERR_ID
    CALL PRINT_STR
    JMP ID_RETRY
ID_VALID:
    RET
READ_TICKET ENDP

READ_HOUR PROC
HOUR_RETRY:
    MOV BL, 2
    CALL READ_UINT16
    JC HOUR_INVALID
    CMP AX, MAX_HOUR
    JBE HOUR_VALID
HOUR_INVALID:
    PUSH DX
    LEA DX, ERR_HOUR
    CALL PRINT_STR
    POP DX
    JMP HOUR_RETRY
HOUR_VALID:
    RET
READ_HOUR ENDP

READ_PLATE PROC
PLATE_RETRY:
    LEA DX, PR_PLATE
    CALL PRINT_STR
    CALL READ_LINE
    XOR CX, CX
    MOV CL, IN_LEN
    JCXZ PLATE_INVALID
    CMP CL, PLATE_SIZE
    JA PLATE_INVALID

    XOR BX, BX
    XOR DL, DL
PLATE_CHECK:
    MOV AL, IN_BUF[BX]
    CMP AL, ' '
    JE PLATE_NEXT
    MOV DL, 1
PLATE_NEXT:
    MOV TMP_PLATE[BX], AL
    INC BX
    LOOP PLATE_CHECK
    CMP DL, 0
    JNE PLATE_PAD
PLATE_INVALID:
    LEA DX, ERR_PLATE
    CALL PRINT_STR
    JMP PLATE_RETRY

PLATE_PAD:
    CMP BX, PLATE_SIZE
    JAE PLATE_VALID
    MOV TMP_PLATE[BX], ' '
    INC BX
    JMP PLATE_PAD
PLATE_VALID:
    RET
READ_PLATE ENDP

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

SHOW_TITLE PROC
    CALL CLEAR_SCREEN
    PUSH DX
    LEA DX, LINE_EQ
    CALL PRINT_STR
    POP DX
    CALL PRINT_STR
    LEA DX, LINE_EQ
    CALL PRINT_STR
    RET
SHOW_TITLE ENDP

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

PRINT_TIME PROC
    CALL PRINT_TWO
    LEA DX, TIME_END
    CALL PRINT_STR
    RET
PRINT_TIME ENDP

PRINT_TWO PROC
    PUSH AX
    PUSH DX
    AAM
    ADD AX, 3030H
    MOV DL, AH
    CALL PRINT_CHAR
    MOV DL, AL
    CALL PRINT_CHAR
    POP DX
    POP AX
    RET
PRINT_TWO ENDP

; number formatting
PRINT_UINT16 PROC
    PUSH DX
    XOR DX, DX
    CALL PRINT_UINT32
    POP DX
    RET
PRINT_UINT16 ENDP

PRINT_UINT32 PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH DI
    MOV BX, 10
    XOR CX, CX
NUM_DIVIDE:
    PUSH AX
    MOV AX, DX
    XOR DX, DX
    DIV BX
    MOV DI, AX
    POP AX
    DIV BX
    PUSH DX
    INC CX
    MOV DX, DI
    CMP DX, 0
    JNE NUM_DIVIDE
    CMP AX, 0
    JNE NUM_DIVIDE
NUM_PRINT:
    POP DX
    ADD DL, '0'
    CALL PRINT_CHAR
    LOOP NUM_PRINT
    POP DI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
PRINT_UINT32 ENDP

PAUSE_KEY PROC
    LEA DX, MSG_PAUSE
    CALL PRINT_STR
    MOV AH, 08H
    INT 21H
    CMP AL, 0
    JNE PAUSE_DONE
    MOV AH, 08H
    INT 21H
PAUSE_DONE:
    RET
PAUSE_KEY ENDP

END MAIN
