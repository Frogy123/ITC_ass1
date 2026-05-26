section .data
    message db "Usage: program frac1 frac2, where frac can be either nat or nat/nat", 10, 0
    frac_symbol db "/"
    fmt_plus_infinity db 0x2b, 0xe2, 0x88, 0x9e, 10, 0 ; for +∞
    fmt_minus_infinity db 0x2d, 0xe2, 0x88, 0x9e, 10, 0 ; for −∞
    fmt_nan db "NaN", 10, 0
    fmt_zero db "0", 10, 0
    fmt_integer db "%ld", 10, 0
    fmt_fraction db "%ld/%ld", 10, 0

section .text
    global main
    extern fprintf
    extern stderr
    extern strchr
    extern stdout
    extern strtol
    extern exit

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
    mov r14, [rsi + 16]  ; argv[2] string pointer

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

    ;add the fractions
    mov rax, r13
    imul rax, r15
    mov rsi, rax ; new denominator

    mov rax, r12
    imul rax, r15
    mov rcx, rax

    mov rax, r14
    imul rax, r13

    add rax, rcx
    mov rdi, rax

    mov r12, rdi ; new numerator
    mov r13, rsi ; new denominator

    mov rdi, r12
    mov rsi, r13
    call gcd
    mov rcx, rax

    cmp rcx, 0
    je .start_output ; If gcd is 0, this is nan or infinity case, we will handle it in the output logic

    mov rax, r12
    cqo
    idiv rcx
    mov r12, rax

    mov rax, r13
    cqo
    idiv rcx
    mov r13, rax

    ;r12 is the numerator of the result
    ;r13 is the denominator of the result

    .start_output:
    ; Output logic based on result
    ; Check if numerator is 0
    cmp r12, 0
    jne .check_denominator
    cmp r13, 0
    je .print_nan

    ; Print 0
    mov rdi, [rel stdout]   
    lea rsi, [rel fmt_zero]      
    xor eax, eax
    call fprintf
    jmp .cleanup

    .check_denominator:
    ; Check if denominator is 0
    cmp r13, 0
    jne .check_denominator_one
    
    ; Denominator is 0, check numerator sign
    cmp r12, 0
    jg .print_plus_infinity
    
    ; Print -∞
    mov rdi, [rel stdout]
    lea rsi, [rel fmt_minus_infinity]
    xor eax, eax
    call fprintf
    jmp .cleanup
    
    .print_plus_infinity:
    ; Print +∞
    mov rdi, [rel stdout]
    lea rsi, [rel fmt_plus_infinity]
    xor eax, eax
    call fprintf
    jmp .cleanup
    
    .check_denominator_one:
    ; Check if both numerator and denominator are 0 (shouldn't happen, but check anyway)
    cmp r12, 0
    jne .check_whole_number
    cmp r13, 0
    jne .check_whole_number
    
    .print_nan:
    ; Print NaN
    mov rdi, [rel stdout]
    lea rsi, [rel fmt_nan]
    xor eax, eax
    call fprintf
    jmp .cleanup
    
    .check_whole_number:
    ; Check if denominator is 1
    cmp r13, 1
    jne .print_fraction
    
    ; Print just numerator
    mov rdi, [rel stdout]
    lea rsi, [rel fmt_integer]
    mov rdx, r12
    xor eax, eax
    call fprintf
    jmp .cleanup
    
    .print_fraction:
    ; Print as fraction
    mov rdi, [rel stdout]
    lea rsi, [rel fmt_fraction]
    mov rdx, r12
    mov rcx, r13
    xor eax, eax
    call fprintf
    
    .cleanup:
    xor eax, eax         ; Return code 0
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    ret





parse_fraction:
    push rbp
    mov rbp, rsp
    
    ; We need to preserve registers we use internally according to calling conventions
    push r12
    push r13
    sub rsp, 16          ; Make room for strtol endptr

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
    
    mov [rsp + 8], rax       

    ; Parse Denominator
    mov rdi, r13        ; Start of denominator string
    lea rsi, [rsp]
    mov rdx, 10
    call strtol
    
    ; Check if Denominator is valid number
    mov rbx, [rsp]
    cmp rbx, rdi
    je .error_clean ; If bad input, clean up the extra push and leave
    
    mov rdx, rax        ; RDX = Parsed Denominator
    mov rax, [rsp + 8]  ; RAX = Parsed Numerator (Restore from buffer)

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

    .error_clean:
        ; If we hit bad text, we restore registers and jump straight to the main error handler
        add rsp, 16
        pop r13
        pop r12
        pop rbp
        jmp usage  ; Global label in your main code to handle usage printing

    .done:
        add rsp, 16          ; Clean up the endptr stack space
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
    je .gcd_done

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
    lea rsi, [rel message] ;moving the message as an arg
    xor eax, eax 
    call fprintf ;calling fprintf
    
    ; Exit with error code
    mov rdi, 1          ; Exit code 1 for error
    call exit
