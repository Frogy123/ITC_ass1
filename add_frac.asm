section .data
    message db "Usage: program frac1 frac2, where frac can be either nat or nat/nat", 10, 0
    frac_symbol db "/"
    fmt_plus_infinity db 0x2b, 0xe2, 0x88, 0x9e, 0x00 ; for +∞
    fmt_minus_infinity db 0x2d, 0xe2, 0x88, 0x9e, 0x00 ; for −∞

section .text
    global main
    extern fprintf
    extern stderr
    extern strchr
    extern strtol

main:
    push rbp
    mov rbp, rsp
    push r12
    push r13
    push r14
    push r15

    cmp rdi, 3         
    jne usage

    ; Save the args pointers 
    mov r12, [rsi + 8]   ; argv[1] string pointer 
    mov r13, [rsi + 16]  ; argv[2] string pointer

    ;PARSE FRACTION 1
    mov rdi, r12       
    call parse_fraction
    mov r12, rax         ; R12 = Numerator 1 
    mov r13, rdx         ; R13 = Denominator 1

    ; PARSE FRACTION 2
    mov rdi, r14         
    call parse_fraction
    mov r14, rax         ; R14 = Numerator 2 
    mov r15, rdx         ; R15 = Denominator 2

    cmp r12

    ;add the fractions
    mov rax, r13
    imul rax, r15
    mov rsi, rax ; new denominator

    mov rax, r12
    imul rax, r15
    mov rcx, rax

    mov rax, r14
    imul rax, r13

    add rax rcx
    mov rdi, rax

    mov rdi, r12
    mov rsi, r13
    call gcd

    mov rcx, rax

    mov rax, r12
    cqo
    idiv rcx
    mov r12, rax

    mov rax, r13
    cqo
    idiv rcx
    mov r13, rax



    ;rdi is the numerator of the result
    ;rsi is the denumerator of the result





parse_fraction:
    push rbp
    mov rbp, rsp
    
    ; We need to preserve registers we use internally according to calling conventions
    push r12
    push r13
    sub rsp, 8          ; Make room for strtol endptr

    mov r12, rdi        ; Save the start of the string in R12

    ; 1. Look for the slash
    mov rsi, '/'        ; Look for '/'
    call strchr         ; RDI is already our string!
    
    cmp rax, 0
    je .is_integer      ; If no slash found, jump to whole integer logic

    ; 2. Real Fraction Case: Split the string
    mov byte [rax], 0   ; Temporarily replace '/' with null terminator
    mov r13, rax
    inc r13             ; R13 now points to the start of the denominator string

    ; Parse Numerator
    mov rdi, r12        ; Start of numerator string
    lea rsi, [rsp]      ; Pointer to our stack slot
    mov rdx, 10
    call strtol
    
    ; Check if Numerator is valid number
    mov rbx, [rsp]
    cmp rbx, rdi
    je .error_clean     ; If no digits parsed, it's bad input
    push rax            ; Safely save the parsed numerator on the stack for a moment

    ; Parse Denominator
    mov rdi, r13        ; Start of denominator string
    lea rsi, [rsp]
    mov rdx, 10
    call strtol
    
    ; Check if Denominator is valid number
    mov rbx, [rsp]
    cmp rbx, rdi
    je .error_clean_stack ; If bad input, clean up the extra push and leave
    
    mov rdx, rax        ; RDX = Parsed Denominator
    pop rax             ; RAX = Parsed Numerator (restored from stack)

    ; Optional: Restore the slash in the original string
    mov byte [r13 - 1], '/'
    jmp .done

    .is_integer:
        ; 3. Whole Integer Case
        mov rdi, r12
        lea rsi, [rsp]
        mov rdx, 10
        call strtol
        
        mov rbx, [rsp]
        cmp rbx, rdi
        je .error_clean     ; Bad input if no digits parsed
        
        mov rdx, 1          ; Denominator is automatically 1
        jmp .done

    .error_clean_stack:
        add rsp, 8          ; Discard the temporary pushed numerator
    .error_clean:
        ; If we hit bad text, we restore registers and jump straight to the main error handler
        add rsp, 8
        pop r13
        pop r12
        pop rbp
        jmp .invalid_input  ; Global label in your main code to handle usage printing

    .done:
        add rsp, 8          ; Clean up the endptr stack space
        pop r13             ; Restore registers
        pop r12
        pop rbp
        ret                


gcd: 
    push rbp
    mov rbp, rsp

    mov rax, rdi
    mov rcx, rsi

    ;check for negative numbers
    cmp rax,0 
    jge .check_b
    neg rax

    .check_b:
    cmp rcx, 0
    jge .gcd_loop
    neg rcx

    .gcd_loop:
    cmp rcx, 0
    jmp .gcd_donr

    xor rdx, rdx
    idiv rcx ;rcx is the reminder
    mov rax, rcx ;
    mov rcx, rdx
    jmp .gcd_loop

    .gcd_done:
    pop rbp
    ret








usage:
    ;calling fprintf which is extension of printf with an option to specify channel
    mov rdi, [rel stderr] ;moving stderr as an argumnet (cdelc)
    mov rsi message ;movint ht message as an arg
    xor eax, eax 
    call fprintf ;calling fprintf

