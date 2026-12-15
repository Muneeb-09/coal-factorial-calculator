; ==============================================================
;  FACTORIAL CALCULATOR  -  COAL Semester Project, Fall 2026
;  8086 assembly for emu8086
;
;  Type a number from 0 to 8 and press Enter.
;  Backspace = correct,  Q or Esc = quit.
;  The limit is 8 because 9! does not fit in 16 bits.
; ==============================================================

name "factorial"

MAX_N         equ 8          ; 8! = 40320 is the largest 16-bit factorial
MAX_DIGITS    equ 3
INPUT_ROW     equ 4
INPUT_COL     equ 8
RESULT_ROW    equ 17
MSG_ROW       equ 22
TABLE_COL     equ 52
DELAY_OUTER   equ 2          ; raise = slower steps, lower = faster
DELAY_INNER   equ 100

; --------------------------------------------------------------
data segment
    userN       dw 0              ; SIGNED: the number typed
    result      dw 0              ; UNSIGNED: n!
    topResults  dw 5 dup(0)       ; five largest results, 0 = empty
    negFlag     db 0              ; 1 if '-' was typed
    digitCount  db 0
    quitFlag    db 0

    sHead       db 'FACTORIAL CALCULATOR', 0
    sPrompt     db 'Enter a number from 0 to 8 and press Enter   (Q = quit)', 0
    sN          db 'n = ', 0
    sSteps      db 'WORKING', 0
    sZero       db '0! = 1 by definition', 0
    sTimes      db 'x', 0
    sEquals     db '=', 0
    sResult     db 'Factorial is: ', 0
    sNegative   db 'Out of bound! A negative number has no factorial.', 0
    sTooBig     db 'Out of bound! 9! and above do not fit in 16 bits.', 0
    sTable      db 'TOP 5 RESULTS', 0
    sDot        db '.', 0
    sEmpty      db '-', 0
    sAgain      db 'Press any key to continue, Q to quit', 0
    sBye        db 'Thank you for using the Factorial Calculator.$'
ends

; --------------------------------------------------------------
stack segment
    dw 128 dup(0)
ends

; --------------------------------------------------------------
code segment
start:
    mov ax, data
    mov ds, ax

    call DrawScreen                 ; drawn ONCE, never reloaded

main_loop:                          ; ---- state: ASK ----
    call ReadNumber                 ; AX = number typed
    cmp quitFlag, 1
    jne check_range
    jmp quit_program                ; unconditional JMP changes state

check_range:                        ; ---- state: CHECK ----
    mov userN, ax
    cmp userN, 0
    jl is_negative                  ; SIGNED: -3 is less than 0
    cmp userN, MAX_N
    jg is_too_big                   ; SIGNED: the value may be negative

    push userN                      ; ---- state: CALCULATE ----
    call Factorial                  ; returns n! in AX
    mov result, ax
    call ShowResult
    call AddResult
    call DrawTable
    jmp wait_next

is_negative:                        ; ---- state: ERROR ----
    mov ax, RESULT_ROW
    push ax
    mov ax, 4
    push ax
    mov ax, 0C00h                   ; light red
    push ax
    mov ax, offset sNegative
    push ax
    call PrintString
    jmp wait_next

is_too_big:
    mov ax, RESULT_ROW
    push ax
    mov ax, 4
    push ax
    mov ax, 0C00h
    push ax
    mov ax, offset sTooBig
    push ax
    call PrintString

wait_next:                          ; ---- state: WAIT ----
    mov ax, MSG_ROW
    push ax
    mov ax, 4
    push ax
    mov ax, 0D00h                   ; light magenta
    push ax
    mov ax, offset sAgain
    push ax
    call PrintString
    mov ah, 00h
    int 16h
    cmp al, 'q'
    je quit_program
    cmp al, 'Q'
    je quit_program
    cmp al, 27
    je quit_program
    call ResetRound                 ; wipe only the old round
    jmp main_loop

quit_program:                       ; ---- state: EXIT ----
    call ClearScreen
    mov dx, offset sBye
    mov ah, 09h
    int 21h
    mov ah, 4Ch
    int 21h

; ==============================================================
;  PutChar(row, column, attribute:character)
;  Writes one cell directly into video memory.
;  offset = (row * 80 + column) * 2
; ==============================================================
PutChar proc
    push bp
    mov bp, sp
    sub sp, 2                       ; local [bp-2] = cell offset
    push ax
    push bx
    push cx
    push es

    mov ax, [bp+8]                  ; row
    mov bx, ax
    mov cl, 6
    shl ax, cl                      ; row * 64
    mov cl, 4
    shl bx, cl                      ; row * 16
    add ax, bx                      ; row * 80
    add ax, [bp+6]                  ; + column
    shl ax, 1                       ; 2 bytes per cell
    mov [bp-2], ax

    mov ax, 0B800h                  ; text video memory segment
    mov es, ax
    mov bx, [bp-2]
    mov ax, [bp+4]                  ; AH = colour, AL = ASCII code
    mov es:[bx], ax

    pop es
    pop cx
    pop bx
    pop ax
    mov sp, bp                      ; discard local
    pop bp
    ret 6
PutChar endp

; ==============================================================
;  PrintNumber(row, column, value)
;  Converts an unsigned number to ASCII digits and draws them.
; ==============================================================
PrintNumber proc
    push bp
    mov bp, sp
    sub sp, 2                       ; local [bp-2] = current column
    push ax
    push bx
    push cx
    push dx

    mov ax, [bp+6]
    mov [bp-2], ax
    mov ax, [bp+4]                  ; the value
    mov bx, 10
    xor cx, cx                      ; digit counter
nextdigit:
    xor dx, dx
    div bx                          ; AX = quotient, DX = remainder
    push dx                         ; last digit comes out first
    inc cx
    cmp ax, 0
    jne nextdigit
printdigit:
    pop dx
    add dl, '0'                     ; digit to ASCII
    mov dh, 0Fh                     ; white on black
    push word ptr [bp+8]
    push word ptr [bp-2]
    push dx
    call PutChar
    inc word ptr [bp-2]
    loop printdigit

    pop dx
    pop cx
    pop bx
    pop ax
    mov sp, bp
    pop bp
    ret 6
PrintNumber endp

; ==============================================================
;  PrintString(row, column, colour in high byte, string offset)
;  Draws a zero-terminated string with PutChar.
; ==============================================================
PrintString proc
    push bp
    mov bp, sp
    sub sp, 2                       ; local [bp-2] = current column
    push ax
    push si

    mov ax, [bp+8]
    mov [bp-2], ax
    mov si, [bp+4]                  ; address of the string
ps_next:
    mov ax, [bp+6]                  ; AH = colour
    mov al, [si]                    ; register-indirect addressing
    cmp al, 0
    je ps_done
    push word ptr [bp+10]
    push word ptr [bp-2]
    push ax
    call PutChar
    inc word ptr [bp-2]
    inc si
    jmp ps_next
ps_done:
    pop si
    pop ax
    mov sp, bp
    pop bp
    ret 8
PrintString endp

; ==============================================================
;  ClearScreen - set 80x25 text mode (clears) and hide cursor
; ==============================================================
ClearScreen proc
    push ax
    push cx
    mov ah, 00h
    mov al, 03h
    int 10h
    mov ah, 01h
    mov cx, 2000h
    int 10h
    pop cx
    pop ax
    ret
ClearScreen endp

; ==============================================================
;  DrawScreen - headings, prompt and the top-5 table
; ==============================================================
DrawScreen proc
    push ax
    call ClearScreen

    mov ax, 0
    push ax
    mov ax, 30
    push ax
    mov ax, 0B00h
    push ax
    mov ax, offset sHead
    push ax
    call PrintString

    mov ax, 2
    push ax
    mov ax, 4
    push ax
    mov ax, 0E00h
    push ax
    mov ax, offset sPrompt
    push ax
    call PrintString

    mov ax, INPUT_ROW
    push ax
    mov ax, 4
    push ax
    mov ax, 0E00h
    push ax
    mov ax, offset sN
    push ax
    call PrintString

    call DrawTable
    pop ax
    ret
DrawScreen endp

; ==============================================================
;  ClearCells(row, column, count)
;  Blanks part of one row directly in video memory.
; ==============================================================
ClearCells proc
    push bp
    mov bp, sp
    sub sp, 2                       ; local [bp-2] = start offset
    push ax
    push bx
    push cx
    push dx
    push es

    mov ax, [bp+8]                  ; row
    mov bx, 80
    mul bx                          ; row * 80 (DX stays 0)
    add ax, [bp+6]                  ; + column
    shl ax, 1                       ; 2 bytes per cell
    mov [bp-2], ax

    mov ax, 0B800h
    mov es, ax
    mov bx, [bp-2]
    mov cx, [bp+4]                  ; number of cells
cc_next:
    mov word ptr es:[bx], 0720h     ; a blank cell
    add bx, 2
    loop cc_next

    pop es
    pop dx
    pop cx
    pop bx
    pop ax
    mov sp, bp
    pop bp
    ret 6
ClearCells endp

; ==============================================================
;  ResetRound - erase input, working, result and message.
;  Headings and the top-5 table stay on screen.
; ==============================================================
ResetRound proc
    push ax
    push bx

    mov ax, INPUT_ROW               ; the typed number
    push ax
    mov ax, INPUT_COL
    push ax
    mov ax, 8
    push ax
    call ClearCells

    mov bx, 8                       ; working rows 8 to 15
rr_row:
    push bx
    mov ax, 4
    push ax
    mov ax, 40                      ; stops before the table
    push ax
    call ClearCells
    inc bx
    cmp bx, 15
    jbe rr_row                      ; UNSIGNED: row numbers

    mov ax, RESULT_ROW              ; result or error
    push ax
    mov ax, 0
    push ax
    mov ax, 80
    push ax
    call ClearCells

    mov ax, MSG_ROW                 ; "Press any key"
    push ax
    mov ax, 0
    push ax
    mov ax, 80
    push ax
    call ClearCells

    pop bx
    pop ax
    ret
ResetRound endp

; ==============================================================
;  ReadNumber - read ASCII keys and build a signed number
;  Returns the number in AX, or sets quitFlag
; ==============================================================
ReadNumber proc
    push bx
    push cx
    push dx
    xor bx, bx                      ; BX = value so far
    mov negFlag, 0
    mov digitCount, 0
    mov cx, INPUT_COL               ; CX = screen column

rn_key:
    mov ah, 00h
    int 16h                         ; AL = ASCII code

    cmp al, 13                      ; Enter
    jne rn_not_enter
    jmp rn_enter
rn_not_enter:
    cmp al, 8                       ; Backspace
    jne rn_not_back
    jmp rn_back
rn_not_back:
    cmp al, 'q'
    je rn_quit
    cmp al, 'Q'
    je rn_quit
    cmp al, 27                      ; Esc
    je rn_quit
    cmp al, '-'
    je rn_minus

    cmp al, '0'
    jb rn_key                       ; UNSIGNED: ASCII codes are 0..255
    cmp al, '9'
    ja rn_key                       ; UNSIGNED: not a digit
    cmp digitCount, MAX_DIGITS
    jae rn_key                      ; UNSIGNED: a count is never negative

    mov dl, al                      ; show the digit
    mov dh, 0Fh
    mov ax, INPUT_ROW
    push ax
    push cx
    push dx
    call PutChar
    inc cx
    inc digitCount

    mov al, dl
    sub al, '0'                     ; ASCII to number
    mov ah, 0
    mov dx, bx
    shl bx, 1                       ; value * 2
    shl dx, 1
    shl dx, 1
    shl dx, 1                       ; value * 8
    add bx, dx                      ; value * 10
    add bx, ax                      ; + new digit
    jmp rn_key

rn_minus:
    cmp cx, INPUT_COL               ; '-' only as the first character
    jne rn_key
    mov negFlag, 1
    mov dl, '-'
    mov dh, 0Fh
    mov ax, INPUT_ROW
    push ax
    push cx
    push dx
    call PutChar
    inc cx
    jmp rn_key

rn_quit:
    mov quitFlag, 1
    jmp rn_done

rn_back:
    cmp cx, INPUT_COL
    jbe rn_key                      ; nothing to erase
    dec cx
    mov ax, INPUT_ROW
    push ax
    push cx
    mov ax, 0720h                   ; blank cell
    push ax
    call PutChar
    cmp digitCount, 0
    je rn_drop_minus
    dec digitCount
    mov ax, bx
    xor dx, dx
    mov bx, 10
    div bx                          ; remove the last digit
    mov bx, ax
    jmp rn_key
rn_drop_minus:
    mov negFlag, 0
    jmp rn_key

rn_enter:
    cmp digitCount, 0
    jne rn_have
    jmp rn_key                      ; nothing typed yet
rn_have:
    mov ax, bx
    cmp negFlag, 1
    jne rn_done
    neg ax                          ; make it negative
rn_done:
    pop dx
    pop cx
    pop bx
    ret
ReadNumber endp

; ==============================================================
;  Factorial(n) - returns n! in AX and shows every step
; ==============================================================
Factorial proc
    push bp
    mov bp, sp
    sub sp, 4                       ; [bp-2] = product, [bp-4] = i
    push bx
    push cx
    push dx

    mov word ptr [bp-2], 1
    mov word ptr [bp-4], 1

    mov ax, 6
    push ax
    mov ax, 4
    push ax
    mov ax, 0E00h
    push ax
    mov ax, offset sSteps
    push ax
    call PrintString

    mov cx, [bp+4]                  ; CX = n
    cmp cx, 0
    jne fa_step
    mov ax, 8
    push ax
    mov ax, 4
    push ax
    mov ax, 0700h
    push ax
    mov ax, offset sZero
    push ax
    call PrintString
    jmp fa_done

fa_step:
    mov bx, [bp-4]
    add bx, 7                       ; screen row for this step

    push bx                         ; old product
    mov ax, 4
    push ax
    push word ptr [bp-2]
    call PrintNumber

    push bx                         ; "x"
    mov ax, 11
    push ax
    mov ax, 0700h
    push ax
    mov ax, offset sTimes
    push ax
    call PrintString

    push bx                         ; i
    mov ax, 13
    push ax
    push word ptr [bp-4]
    call PrintNumber

    push bx                         ; "="
    mov ax, 16
    push ax
    mov ax, 0700h
    push ax
    mov ax, offset sEquals
    push ax
    call PrintString

    mov ax, [bp-2]
    mul word ptr [bp-4]             ; DX:AX = product * i
    mov [bp-2], ax                  ; n <= 8, so DX is always 0

    push bx                         ; new product
    mov ax, 18
    push ax
    push word ptr [bp-2]
    call PrintNumber

    call Delay
    inc word ptr [bp-4]
    loop fa_step

fa_done:
    mov ax, [bp-2]                  ; return value
    pop dx
    pop cx
    pop bx
    mov sp, bp
    pop bp
    ret 2
Factorial endp

; ==============================================================
ShowResult proc
    push ax
    mov ax, RESULT_ROW
    push ax
    mov ax, 4
    push ax
    mov ax, 0A00h                   ; light green
    push ax
    mov ax, offset sResult
    push ax
    call PrintString

    mov ax, RESULT_ROW
    push ax
    mov ax, 18
    push ax
    push result
    call PrintNumber
    pop ax
    ret
ShowResult endp

; ==============================================================
;  AddResult - keep the result if it beats the smallest one
; ==============================================================
AddResult proc
    push ax
    push bx
    mov bx, 8                       ; 5th word = offset 8
    mov ax, result
    cmp ax, topResults[bx]          ; indexed addressing
    jbe ar_done                     ; UNSIGNED: 40320 looks negative if signed
    mov topResults[bx], ax
    call SortResults
ar_done:
    pop bx
    pop ax
    ret
AddResult endp

; ==============================================================
;  SortResults - bubble sort, highest first
; ==============================================================
SortResults proc
    push ax
    push cx
    push si
    mov cx, 4                       ; passes = count - 1
sr_outer:
    push cx
    mov si, offset topResults
sr_inner:
    mov ax, [si]
    cmp ax, [si+2]
    jae sr_noswap                   ; UNSIGNED comparison
    xchg ax, [si+2]
    mov [si], ax
sr_noswap:
    add si, 2
    loop sr_inner
    pop cx
    loop sr_outer
    pop si
    pop cx
    pop ax
    ret
SortResults endp

; ==============================================================
DrawTable proc
    push ax
    push bx
    push cx
    push si

    mov ax, 6
    push ax
    mov ax, TABLE_COL
    push ax
    mov ax, 0B00h
    push ax
    mov ax, offset sTable
    push ax
    call PrintString

    mov si, 0                       ; byte index into topResults
    mov bx, 8                       ; screen row
    mov cx, 5
dt_row:
    push bx                         ; rank
    mov ax, TABLE_COL
    push ax
    mov ax, bx
    sub ax, 7
    push ax
    call PrintNumber

    push bx
    mov ax, TABLE_COL + 1
    push ax
    mov ax, 0F00h
    push ax
    mov ax, offset sDot
    push ax
    call PrintString

    cmp topResults[si], 0
    je dt_empty
    push bx
    mov ax, TABLE_COL + 4
    push ax
    push topResults[si]
    call PrintNumber
    jmp dt_next
dt_empty:
    push bx
    mov ax, TABLE_COL + 4
    push ax
    mov ax, 0800h
    push ax
    mov ax, offset sEmpty
    push ax
    call PrintString
dt_next:
    add si, 2
    inc bx
    loop dt_row

    pop si
    pop cx
    pop bx
    pop ax
    ret
DrawTable endp

; ==============================================================
;  Delay - nested loops so each step can be watched
; ==============================================================
Delay proc
    push cx
    mov cx, DELAY_OUTER
dl_outer:
    push cx
    mov cx, DELAY_INNER
dl_inner:
    loop dl_inner
    pop cx
    loop dl_outer
    pop cx
    ret
Delay endp

ends

end start
