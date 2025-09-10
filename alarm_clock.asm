; ============================================================================
; 2810 Final - Alarm Clock in Assembly - Judah Richardson
;
; INSTRUCTIONS:
; 1. Run this program in a 32-bit Linux environment.
; 2. You will be prompted to enter a time in the format HH:MM:SS.
;    * Max input: 23:59:59
; 3. The countdown will begin immediately.
; 4. When time runs out, an alarm message with some funny emojis will appear!
;
; TO COMPILE AND RUN:
;     nasm -f elf32 alarm.asm -o alarm.o
;     ld -m elf_i386 alarm.o -o alarm
;     ./alarm
;
; NOTE: This is different than my project proposal, I spoke with Dr. Mario and
;       he approved the change. Also did a demo in class, and he reaffirmed 
;       the change. Thanks!
; ============================================================================

section .data
    prompt      db "Enter alarm time (HH:MM:SS): ", 0
    prompt_len  equ $ - prompt

    newline     db 10
    newline_len equ $ - newline

    bell        db 7                    ; loads in our fun sound!

    label_msg   db "Time left: ", 0     ; defines user prompt
    label_len   equ $ - label_msg

    error_msg db "Invalid input. Use HH:MM:SS (max 23:59:59)", 10
    error_len equ $ - error_msg

    clear_line db 13, 27, '[', 'K', 0    ; "\r\033[K"
    clear_len  equ $ - clear_line

    ; add in clock art
    ascii_clock db 10
            db " ._______________________________________.", 10
            db " |  ._________________________________.  |", 10
            db " |  |   ___  __    ___  ___   _  __   |  |", 10
            db " |  |  |  _||  |  | _ ||  _| | | / /  |  |", 10
            db " |  |  | |  |  |  || ||| |   | |/ /   |  |", 10
            db " |  |  | |  |  |  || ||| |   |   <    |  |", 10
            db " |  |  | |_ |  |_ ||_||| |_  | |\ \   |  |", 10
            db " |  |  |___||____||___||___| |_| \_\  |  |", 10
            db " |  |_________________________________|  |", 10
            db " |_______________________________________|", 10
            db 10, 0
    ascii_len   equ $ - ascii_clock

    alarm_emoji db 27,'[1;33m', "🔔 WAKE UP 🔔", 27,'[0m', 10, 0

section .bss
    input resb 9           ; HH:MM:SS format
    total_seconds resd 1   ; countdown total
    current_time resd 1    ; finds current UNIX time
    target_time resd 1     
    time_buffer resb 16    ; small buffer before displaying HH:MM:SS

section .text
    global _start

_start:
    ; prints my clock art
    mov eax, 4
    mov ebx, 1
    mov ecx, ascii_clock
    mov edx, ascii_len
    int 0x80

input_loop:
    ; prompt user
    mov eax, 4
    mov ebx, 1
    mov ecx, prompt
    mov edx, prompt_len
    int 0x80

    ; read the input
    mov eax, 3
    mov ebx, 0
    mov ecx, input
    mov edx, 9
    int 0x80

    ; check user used the correct format
    call validate_input
    cmp al, 1
    jne show_error

    ; parsing HH
    movzx eax, byte [input]
    sub eax, '0'
    imul eax, 10
    mov ebx, eax
    movzx eax, byte [input+1]
    sub eax, '0'
    add ebx, eax
    cmp ebx, 23         ; make sure user inputs less than 23 hours
    ja show_error

    ; parsing MM
    movzx eax, byte [input+3]
    sub eax, '0'
    imul eax, 10
    mov ecx, eax
    movzx eax, byte [input+4]
    sub eax, '0'
    add ecx, eax
    cmp ecx, 59         ; make sure user inputs less than 59 minutes
    ja show_error

    ; parsing SS
    movzx eax, byte [input+6]
    sub eax, '0'
    imul eax, 10
    mov edx, eax
    movzx eax, byte [input+7]
    sub eax, '0'
    add edx, eax
    cmp edx, 59          ; make sure user inputs less than 59 minutes
    ja show_error

    jmp convert_to_seconds

convert_to_seconds:
    ; Convert to total seconds
    mov eax, ebx
    imul eax, 3600
    mov ebx, eax
    mov eax, ecx
    imul eax, 60
    add ebx, eax
    add ebx, edx
    mov [total_seconds], ebx

    ; get the current UNIX time
    mov eax, 13       ; syscall: sys_time
    mov ebx, 0
    int 0x80
    mov [current_time], eax

    add eax, [total_seconds]
    mov [target_time], eax

wait_for_alarm:
    call delay_one_second

    ; get new time
    mov eax, 13
    mov ebx, 0
    int 0x80

    mov ebx, [target_time]
    sub ebx, eax
    cmp ebx, 0
    jle ring_alarm

    mov [total_seconds], ebx
    jmp countdown

countdown:
    mov eax, [total_seconds]
    cmp eax, 0
    je ring_alarm

    ; computes HH
    mov ecx, eax
    xor edx, edx
    mov ebx, 3600 
    div ebx
    mov esi, eax        ; hours
    mov ecx, edx

    ; computes MM:SS
    xor edx, edx
    mov eax, ecx
    mov ebx, 60
    div ebx
    mov edi, eax        ; minutes
    mov ebp, edx        ; seconds

    ; clear line
    mov eax, 4
    mov ebx, 1
    mov ecx, clear_line
    mov edx, clear_len
    int 0x80

    ; printing my label "Time left: ##:##:##"
    mov eax, 4
    mov ebx, 1
    mov ecx, label_msg
    mov edx, label_len
    int 0x80

    ; format HH:MM:SS
    ; format HH
    mov eax, esi
    call byte_to_ascii
    mov [time_buffer], bl
    mov [time_buffer + 1], bh
    mov byte [time_buffer + 2], ':'

    ; format MM
    mov eax, edi
    call byte_to_ascii
    mov [time_buffer + 3], bl
    mov [time_buffer + 4], bh
    mov byte [time_buffer + 5], ':'

    ; format SS
    mov eax, ebp
    call byte_to_ascii
    mov [time_buffer + 6], bl
    mov [time_buffer + 7], bh
    mov byte [time_buffer + 8], 0

    ; prints the full label
    mov eax, 4
    mov ebx, 1
    mov ecx, time_buffer
    mov edx, 8
    int 0x80

    jmp wait_for_alarm

ring_alarm:
    ; clear line
    mov eax, 4
    mov ebx, 1
    mov ecx, clear_line
    mov edx, clear_len
    int 0x80

    ; prints newline
    mov eax, 4
    mov ebx, 1
    mov ecx, newline
    mov edx, newline_len
    int 0x80

    ; prints our flashing loop 5 times
    mov esi, 5
.flash_loop:
    ; print fun bells
    mov eax, 4
    mov ebx, 1
    mov ecx, alarm_emoji
    mov edx, 27
    int 0x80

    ; prints newline
    mov eax, 4
    mov ebx, 1
    mov ecx, newline
    mov edx, newline_len
    int 0x80

    call short_delay
    dec esi
    jnz .flash_loop

    ; exit program
    mov eax, 1
    xor ebx, ebx
    int 0x80

; convert our bytes to ASCII decimal
byte_to_ascii:
    xor ah, ah
    mov bl, al
    mov bh, 0
    mov cl, 10
    div cl
    add al, '0'
    mov bl, al
    add ah, '0'
    mov bh, ah
    ret

delay_one_second:
    mov ecx, 200000000
.loop:
    dec ecx
    jnz .loop
    ret
short_delay:
    mov ecx, 50000000     ; short delay on flashing
.delay_loop:
    dec ecx
    jnz .delay_loop
    ret

show_error:
    ; display the input error message
    mov eax, 4
    mov ebx, 1
    mov ecx, error_msg
    mov edx, error_len
    int 0x80
    jmp input_loop

; checks the format: ##:##:##
validate_input:
    mov al, [input + 2]
    cmp al, ':'
    jne .invalid
    mov al, [input + 5]
    cmp al, ':'
    jne .invalid
    mov ecx, 0

.check_digit_loop:
    cmp ecx, 8
    je .valid
    cmp ecx, 2
    je .skip
    cmp ecx, 5
    je .skip
    mov al, [input + ecx]
    cmp al, '0' 
    jb .invalid
    cmp al, '9'
    ja .invalid

; moves to next character and repeats loop
.skip:
    inc ecx
    jmp .check_digit_loop
.valid:
    mov al, 1
    ret
.invalid:
    mov al, 0
    ret
