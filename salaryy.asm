; ============================================================
;  Employee Salary System
;  Language  : NASM x86-64 Assembly (64-bit)
;  Platform  : Linux (64-bit)
;
;  Compile & Run:
;    nasm -f elf64 salary.asm -o salary.o
;    ld salary.o -o salary
;    ./salary
; ============================================================

section .data

    ; ── Menu ─────────────────────────────────────────────────
    menu_header     db 10,"========================================",10
                    db "     EMPLOYEE SALARY SYSTEM (RM)        ",10
                    db "========================================",10,0
    menu_opt1       db " [1] Add Employee Details",10,0
    menu_opt2       db " [2] View Employee Details",10,0
    menu_opt3       db " [3] View FDR (Fixed Deposit Record)",10,0
    menu_opt4       db " [4] Edit Employee Details",10,0
    menu_opt5       db " [5] Calculate Salary",10,0
    menu_opt6       db " [6] View Salary Receipt",10,0
    menu_opt7       db " [7] Reset Data",10,0
    menu_opt8       db " [8] Exit",10,0
    menu_prompt     db "----------------------------------------",10
                    db "Enter choice: ",0

    ; ── Input prompts ────────────────────────────────────────
    prompt_id       db "Enter Employee ID   : ",0
    prompt_name     db "Enter Employee Name : ",0
    prompt_dept     db "Enter Department    : ",0
    prompt_bsal     db "Enter Basic Salary (RM, whole number): ",0

    ; ── Display labels ───────────────────────────────────────
    lbl_divider     db "----------------------------------------",10,0
    lbl_id          db "Employee ID   : ",0
    lbl_name        db "Employee Name : ",0
    lbl_dept        db "Department    : ",0
    lbl_bsal        db "Basic Salary  : RM ",0
    lbl_allow       db "Allowance     : RM ",0
    lbl_gross       db "Gross Salary  : RM ",0
    lbl_tax         db "Tax (10%)     : RM ",0
    lbl_net         db "Net Salary    : RM ",0
    lbl_fdr_rate    db "FDR Rate      : 3% per annum",10,0
    lbl_fdr_1yr     db "Value (1 Yr)  : RM ",0
    lbl_fdr_3yr     db "Value (3 Yrs) : RM ",0
    lbl_fdr_5yr     db "Value (5 Yrs) : RM ",0

    ; ── Messages ─────────────────────────────────────────────
    msg_saved       db 10,"[OK] Employee details saved!",10,0
    msg_calc_ok     db 10,"[OK] Salary calculation successful!",10,0
    msg_reset_ok    db 10,"[OK] All data has been reset.",10,0
    msg_no_data     db 10,"[!] No employee data. Please add details first (Option 1).",10,0
    msg_no_calc     db 10,"[!] Please calculate salary first (Option 5).",10,0
    msg_bye         db 10,"Thank you for using Employee Salary System. Goodbye!",10,0
    msg_edit_hint   db "(Press Enter without typing to keep current value)",10,0
    msg_close_brk   db "]: ",0
    newline         db 10,0

    ; ── Edit prompts ─────────────────────────────────────────
    msg_edit_id     db "New Employee ID   [current: ",0
    msg_edit_name   db "New Employee Name [current: ",0
    msg_edit_dept   db "New Department    [current: ",0
    msg_edit_bsal   db "New Basic Salary  [current: RM ",0

    ; ── Section headers ──────────────────────────────────────
    msg_receipt_hdr db 10,"========================================",10
                    db "           SALARY RECEIPT               ",10
                    db "========================================",10,0
    msg_fdr_hdr     db 10,"========================================",10
                    db "       FIXED DEPOSIT RECORD (FDR)       ",10
                    db "========================================",10,0
    msg_view_hdr    db 10,"========================================",10
                    db "         EMPLOYEE DETAILS               ",10
                    db "========================================",10,0

section .bss

    ; ── Employee string fields ────────────────────────────────
    emp_id          resb 20
    emp_name        resb 50
    emp_dept        resb 30

    ; ── Salary values stored as (whole ringgit × 100 + cents)
    ;    Since input is whole numbers, basic × 100 = value in cents
    basic_sal       resq 1       ; basic salary in cents
    allowance_val   resq 1       ; always 50000  (RM 500.00)
    gross_sal       resq 1
    tax_val         resq 1
    net_sal         resq 1

    ; ── FDR values (in cents) ─────────────────────────────────
    fdr_1yr         resq 1
    fdr_3yr         resq 1
    fdr_5yr         resq 1

    ; ── Flags ─────────────────────────────────────────────────
    data_entered    resb 1
    calc_done       resb 1

    ; ── Buffers ───────────────────────────────────────────────
    input_buf       resb 64
    choice_buf      resb 4
    print_buf       resb 32      ; used by print_rm_val

section .text
    global _start

; ============================================================
;  SYSCALL NUMBERS (Linux x86-64)
;    read  = 0   rax=0, rdi=fd, rsi=buf, rdx=len
;    write = 1   rax=1, rdi=fd, rsi=buf, rdx=len
;    exit  = 60  rax=60, rdi=code
; ============================================================

; ============================================================
_start:
    mov  byte [data_entered], 0
    mov  byte [calc_done],    0

.main_loop:
    call show_menu
    call read_choice

    movzx rax, byte [choice_buf]

    cmp  al, '1'
    je   .do_add
    cmp  al, '2'
    je   .do_view
    cmp  al, '3'
    je   .do_fdr
    cmp  al, '4'
    je   .do_edit
    cmp  al, '5'
    je   .do_calc
    cmp  al, '6'
    je   .do_receipt
    cmp  al, '7'
    je   .do_reset
    cmp  al, '8'
    je   .do_exit
    jmp  .main_loop

.do_add:
    call add_employee
    jmp  .main_loop
.do_view:
    call view_employee
    jmp  .main_loop
.do_fdr:
    call view_fdr
    jmp  .main_loop
.do_edit:
    call edit_employee
    jmp  .main_loop
.do_calc:
    call calc_salary
    jmp  .main_loop
.do_receipt:
    call view_receipt
    jmp  .main_loop
.do_reset:
    call reset_data
    jmp  .main_loop
.do_exit:
    mov  rsi, msg_bye
    call print_sz
    mov  rax, 60
    xor  rdi, rdi
    syscall

; ============================================================
;  show_menu
; ============================================================
show_menu:
    mov  rsi, menu_header  ; call print_sz for each menu line
    call print_sz
    mov  rsi, menu_opt1
    call print_sz
    mov  rsi, menu_opt2
    call print_sz
    mov  rsi, menu_opt3
    call print_sz
    mov  rsi, menu_opt4
    call print_sz
    mov  rsi, menu_opt5
    call print_sz
    mov  rsi, menu_opt6
    call print_sz
    mov  rsi, menu_opt7
    call print_sz
    mov  rsi, menu_opt8
    call print_sz
    mov  rsi, menu_prompt
    call print_sz
    ret

; ============================================================
;  add_employee  (Option 1)
; ============================================================
add_employee:
    mov  rsi, newline
    call print_sz
    mov  rsi, lbl_divider
    call print_sz

    ; Employee ID
    mov  rsi, prompt_id
    call print_sz
    call read_line
    mov  rsi, input_buf
    mov  rdi, emp_id
    call copy_str

    ; Employee Name
    mov  rsi, prompt_name
    call print_sz
    call read_line
    mov  rsi, input_buf
    mov  rdi, emp_name
    call copy_str

    ; Department
    mov  rsi, prompt_dept
    call print_sz
    call read_line
    mov  rsi, input_buf
    mov  rdi, emp_dept
    call copy_str

    ; Basic Salary
    mov  rsi, prompt_bsal
    call print_sz
    call read_line
    mov  rsi, input_buf
    call parse_int           ; RAX = integer (whole RM)
    mov  rcx, 100
    mul  rcx                 ; RAX = cents (e.g. 3000 → 300000)
    mov  [basic_sal], rax

    mov  byte [data_entered], 1
    mov  byte [calc_done],    0

    mov  rsi, msg_saved
    call print_sz
    ret

; ============================================================
;  view_employee  (Option 2)
; ============================================================
view_employee:
    cmp  byte [data_entered], 0
    je   .no_data

    mov  rsi, msg_view_hdr
    call print_sz

    mov  rsi, lbl_id
    call print_sz
    mov  rsi, emp_id
    call print_sz
    mov  rsi, newline
    call print_sz

    mov  rsi, lbl_name
    call print_sz
    mov  rsi, emp_name
    call print_sz
    mov  rsi, newline
    call print_sz

    mov  rsi, lbl_dept
    call print_sz
    mov  rsi, emp_dept
    call print_sz
    mov  rsi, newline
    call print_sz

    mov  rsi, lbl_bsal
    call print_sz
    mov  rax, [basic_sal]
    call print_rm_val
    mov  rsi, newline
    call print_sz

    mov  rsi, lbl_divider
    call print_sz
    ret

.no_data:
    mov  rsi, msg_no_data
    call print_sz
    ret

; ============================================================
;  view_fdr  (Option 3)
;   FDR = net salary invested at 3% per annum (simple interest)
;   Year 1 : net × 103 / 100
;   Year 3 : net × 10927 / 10000   (1.03^3 = 1.092727...)
;   Year 5 : net × 11593 / 10000   (1.03^5 = 1.159274...)
; ============================================================
view_fdr:
    cmp  byte [calc_done], 0
    je   .no_calc

    mov  rsi, msg_fdr_hdr
    call print_sz

    mov  rsi, lbl_id
    call print_sz
    mov  rsi, emp_id
    call print_sz
    mov  rsi, newline
    call print_sz

    mov  rsi, lbl_name
    call print_sz
    mov  rsi, emp_name
    call print_sz
    mov  rsi, newline
    call print_sz

    mov  rsi, lbl_dept
    call print_sz
    mov  rsi, emp_dept
    call print_sz
    mov  rsi, newline
    call print_sz

    mov  rsi, lbl_divider
    call print_sz

    mov  rsi, lbl_net
    call print_sz
    mov  rax, [net_sal]
    call print_rm_val
    mov  rsi, newline
    call print_sz

    mov  rsi, lbl_fdr_rate
    call print_sz

    mov  rsi, lbl_divider
    call print_sz

    ; ── Year 1 ──────────────────────────────────────────────
    mov  rax, [net_sal]
    mov  rcx, 103
    mul  rcx                 ; RDX:RAX = net_sal × 103
    mov  rcx, 100
    div  rcx                 ; RAX = result
    mov  [fdr_1yr], rax

    mov  rsi, lbl_fdr_1yr
    call print_sz
    mov  rax, [fdr_1yr]
    call print_rm_val
    mov  rsi, newline
    call print_sz

    ; ── Year 3 ──────────────────────────────────────────────
    mov  rax, [net_sal]
    mov  rcx, 10927
    mul  rcx
    mov  rcx, 10000
    div  rcx
    mov  [fdr_3yr], rax

    mov  rsi, lbl_fdr_3yr
    call print_sz
    mov  rax, [fdr_3yr]
    call print_rm_val
    mov  rsi, newline
    call print_sz

    ; ── Year 5 ──────────────────────────────────────────────
    mov  rax, [net_sal]
    mov  rcx, 11593
    mul  rcx
    mov  rcx, 10000
    div  rcx
    mov  [fdr_5yr], rax

    mov  rsi, lbl_fdr_5yr
    call print_sz
    mov  rax, [fdr_5yr]
    call print_rm_val
    mov  rsi, newline
    call print_sz

    mov  rsi, lbl_divider
    call print_sz
    ret

.no_calc:
    mov  rsi, msg_no_calc
    call print_sz
    ret

; ============================================================
;  edit_employee  (Option 4)
; ============================================================
edit_employee:
    cmp  byte [data_entered], 0
    je   .no_data

    mov  rsi, newline
    call print_sz
    mov  rsi, lbl_divider
    call print_sz
    mov  rsi, msg_edit_hint
    call print_sz

    ; ── Edit ID ─────────────────────────────────────────────
    mov  rsi, msg_edit_id
    call print_sz
    mov  rsi, emp_id
    call print_sz
    mov  rsi, msg_close_brk
    call print_sz
    call read_line
    call str_len             ; RCX = length of input_buf
    cmp  rcx, 0
    je   .skip_id
    mov  rsi, input_buf
    mov  rdi, emp_id
    call copy_str
.skip_id:

    ; ── Edit Name ───────────────────────────────────────────
    mov  rsi, msg_edit_name
    call print_sz
    mov  rsi, emp_name
    call print_sz
    mov  rsi, msg_close_brk
    call print_sz
    call read_line
    call str_len
    cmp  rcx, 0
    je   .skip_name
    mov  rsi, input_buf
    mov  rdi, emp_name
    call copy_str
.skip_name:

    ; ── Edit Department ─────────────────────────────────────
    mov  rsi, msg_edit_dept
    call print_sz
    mov  rsi, emp_dept
    call print_sz
    mov  rsi, msg_close_brk
    call print_sz
    call read_line
    call str_len
    cmp  rcx, 0
    je   .skip_dept
    mov  rsi, input_buf
    mov  rdi, emp_dept
    call copy_str
.skip_dept:

    ; ── Edit Basic Salary ────────────────────────────────────
    mov  rsi, msg_edit_bsal
    call print_sz
    mov  rax, [basic_sal]
    call print_rm_val
    mov  rsi, msg_close_brk
    call print_sz
    call read_line
    call str_len
    cmp  rcx, 0
    je   .skip_bsal
    mov  rsi, input_buf
    call parse_int
    mov  rcx, 100
    mul  rcx
    mov  [basic_sal], rax
    mov  byte [calc_done], 0
.skip_bsal:

    mov  rsi, msg_saved
    call print_sz
    ret

.no_data:
    mov  rsi, msg_no_data
    call print_sz
    ret

; ============================================================
;  calc_salary  (Option 5)
;
;   Allowance  = RM 500.00   → stored as 50000 (cents)
;   Gross      = Basic + Allowance
;   Tax (10%)  = Gross × 10 / 100
;   Net        = Gross − Tax
;
;   Example: Basic = RM 3000 → 300000 cents
;   Gross = 300000 + 50000 = 350000 (RM 3500.00)
;   Tax   = 350000 × 10 / 100 = 35000 (RM 350.00)
;   Net   = 350000 − 35000 = 315000 (RM 3150.00)
; ============================================================
calc_salary:
    cmp  byte [data_entered], 0
    je   .no_data

    ; Allowance = RM 500 → 50000 cents
    mov  qword [allowance_val], 50000

    ; Gross = Basic + Allowance
    mov  rax, [basic_sal]
    add  rax, [allowance_val]
    mov  [gross_sal], rax

    ; Tax = Gross × 10 / 100
    mov  rax, [gross_sal]
    mov  rcx, 10
    mul  rcx                 ; RDX:RAX = gross × 10
    mov  rcx, 100
    div  rcx                 ; RAX = gross × 10 / 100  = 10% tax
    mov  [tax_val], rax

    ; Net = Gross - Tax
    mov  rax, [gross_sal]
    sub  rax, [tax_val]
    mov  [net_sal], rax

    mov  byte [calc_done], 1

    mov  rsi, msg_calc_ok
    call print_sz
    ret

.no_data:
    mov  rsi, msg_no_data
    call print_sz
    ret

; ============================================================
;  view_receipt  (Option 6)
; ============================================================
view_receipt:
    cmp  byte [calc_done], 0
    je   .no_calc

    mov  rsi, msg_receipt_hdr
    call print_sz

    mov  rsi, lbl_id
    call print_sz
    mov  rsi, emp_id
    call print_sz
    mov  rsi, newline
    call print_sz

    mov  rsi, lbl_name
    call print_sz
    mov  rsi, emp_name
    call print_sz
    mov  rsi, newline
    call print_sz

    mov  rsi, lbl_dept
    call print_sz
    mov  rsi, emp_dept
    call print_sz
    mov  rsi, newline
    call print_sz

    mov  rsi, lbl_divider
    call print_sz

    mov  rsi, lbl_bsal
    call print_sz
    mov  rax, [basic_sal]
    call print_rm_val
    mov  rsi, newline
    call print_sz

    mov  rsi, lbl_allow
    call print_sz
    mov  rax, [allowance_val]
    call print_rm_val
    mov  rsi, newline
    call print_sz

    mov  rsi, lbl_gross
    call print_sz
    mov  rax, [gross_sal]
    call print_rm_val
    mov  rsi, newline
    call print_sz

    mov  rsi, lbl_tax
    call print_sz
    mov  rax, [tax_val]
    call print_rm_val
    mov  rsi, newline
    call print_sz

    mov  rsi, lbl_divider
    call print_sz

    mov  rsi, lbl_net
    call print_sz
    mov  rax, [net_sal]
    call print_rm_val
    mov  rsi, newline
    call print_sz

    mov  rsi, lbl_divider
    call print_sz
    ret

.no_calc:
    mov  rsi, msg_no_calc
    call print_sz
    ret

; ============================================================
;  reset_data  (Option 7)
; ============================================================
reset_data:
    ; Zero string fields
    mov  rdi, emp_id
    mov  rcx, 20
    xor  al,  al
    rep  stosb

    mov  rdi, emp_name
    mov  rcx, 50
    xor  al,  al
    rep  stosb

    mov  rdi, emp_dept
    mov  rcx, 30
    xor  al,  al
    rep  stosb

    ; Zero numeric fields
    mov  qword [basic_sal],     0
    mov  qword [allowance_val], 0
    mov  qword [gross_sal],     0
    mov  qword [tax_val],       0
    mov  qword [net_sal],       0
    mov  qword [fdr_1yr],       0
    mov  qword [fdr_3yr],       0
    mov  qword [fdr_5yr],       0

    mov  byte [data_entered], 0
    mov  byte [calc_done],    0

    mov  rsi, msg_reset_ok
    call print_sz
    ret

; ============================================================
;  SUBROUTINE: print_sz
;    RSI = pointer to null-terminated string
;    Writes to stdout (fd=1)
; ============================================================
print_sz:
    push rax
    push rdi
    push rdx
    push rcx
    push rsi

    ; Compute string length
    mov  rdi, rsi
    xor  rcx, rcx
.ps_count:
    cmp  byte [rdi], 0
    je   .ps_write
    inc  rdi
    inc  rcx
    jmp  .ps_count
.ps_write:
    test rcx, rcx
    jz   .ps_done
    ; sys_write(1, rsi, rcx)
    mov  rax, 1
    mov  rdi, 1
    mov  rdx, rcx
    syscall
.ps_done:
    pop  rsi
    pop  rcx
    pop  rdx
    pop  rdi
    pop  rax
    ret

; ============================================================
;  SUBROUTINE: read_line
;    Reads up to 63 bytes from stdin into input_buf.
;    Strips trailing newline. Null-terminates.
; ============================================================
read_line:
    push rax
    push rdi
    push rsi
    push rdx

    mov  rax, 0              ; sys_read
    mov  rdi, 0              ; stdin
    mov  rsi, input_buf
    mov  rdx, 63
    syscall                  ; RAX = bytes read

    test rax, rax
    jle  .rl_done
    dec  rax                 ; index of last byte
    cmp  byte [input_buf + rax], 10  ; newline?
    jne  .rl_no_nl
    mov  byte [input_buf + rax], 0
    jmp  .rl_done
.rl_no_nl:
    inc  rax
    mov  byte [input_buf + rax], 0
.rl_done:
    pop  rdx
    pop  rsi
    pop  rdi
    pop  rax
    ret

; ============================================================
;  SUBROUTINE: read_choice
;    Reads up to 3 bytes from stdin into choice_buf.
; ============================================================
read_choice:
    push rax
    push rdi
    push rsi
    push rdx
    mov  rax, 0
    mov  rdi, 0
    mov  rsi, choice_buf
    mov  rdx, 3
    syscall
    pop  rdx
    pop  rsi
    pop  rdi
    pop  rax
    ret

; ============================================================
;  SUBROUTINE: copy_str
;    RSI = source (null-terminated)
;    RDI = destination
; ============================================================
copy_str:
    push rax
    push rsi
    push rdi
.cs_loop:
    mov  al, [rsi]
    mov  [rdi], al
    inc  rsi
    inc  rdi
    test al, al
    jnz  .cs_loop
    pop  rdi
    pop  rsi
    pop  rax
    ret

; ============================================================
;  SUBROUTINE: str_len
;    Returns length of input_buf in RCX (not counting null)
; ============================================================
str_len:
    push rsi
    mov  rsi, input_buf
    xor  rcx, rcx
.sl_loop:
    cmp  byte [rsi], 0
    je   .sl_done
    inc  rsi
    inc  rcx
    jmp  .sl_loop
.sl_done:
    pop  rsi
    ret

; ============================================================
;  SUBROUTINE: parse_int
;    RSI = pointer to ASCII digit string
;    Returns RAX = integer value
;    Stops at non-digit or null
; ============================================================
parse_int:
    push rbx
    push rcx
    push rsi
    xor  rax, rax
    xor  rcx, rcx
.pi_loop:
    movzx rcx, byte [rsi]
    test cl, cl
    jz   .pi_done
    cmp  cl, '0'
    jl   .pi_done
    cmp  cl, '9'
    jg   .pi_done
    sub  cl, '0'
    mov  rbx, 10
    mul  rbx                 ; RDX:RAX = RAX × 10
    add  rax, rcx
    inc  rsi
    jmp  .pi_loop
.pi_done:
    pop  rsi
    pop  rcx
    pop  rbx
    ret

; ============================================================
;  SUBROUTINE: print_rm_val
;    RAX = amount in cents  (e.g. RM 3150.00 → RAX = 315000)
;    Prints as "ddddd.cc"
;    Uses print_buf as scratch space (built right-to-left).
; ============================================================
print_rm_val:
    push rax
    push rbx
    push rcx
    push rdx
    push rdi
    push rsi

    ; RDI points to END of print_buf
    lea  rdi, [print_buf + 31]
    mov  byte [rdi], 0       ; null terminator

    ; ── Cents (last 2 digits of RAX) ────────────────────────
    xor  rdx, rdx
    mov  rcx, 100
    div  rcx                 ; RAX = ringgit part, RDX = cents (0..99)

    ; Units digit of cents
    push rax
    mov  rax, rdx
    xor  rdx, rdx
    mov  rcx, 10
    div  rcx                 ; RAX = tens digit, RDX = units digit
    add  dl, '0'
    dec  rdi
    mov  [rdi], dl           ; units of cents
    add  al, '0'
    dec  rdi
    mov  [rdi], al           ; tens of cents
    pop  rax

    ; Decimal point
    dec  rdi
    mov  byte [rdi], '.'

    ; ── Ringgit part ────────────────────────────────────────
    test rax, rax
    jnz  .prm_digits
    dec  rdi
    mov  byte [rdi], '0'
    jmp  .prm_print

.prm_digits:
    xor  rdx, rdx
.prm_loop:
    test rax, rax
    jz   .prm_print
    xor  rdx, rdx
    mov  rcx, 10
    div  rcx                 ; RAX = quotient, RDX = remainder
    add  dl, '0'
    dec  rdi
    mov  [rdi], dl
    jmp  .prm_loop

.prm_print:
    mov  rsi, rdi
    call print_sz

    pop  rsi
    pop  rdi
    pop  rdx
    pop  rcx
    pop  rbx
    pop  rax
    ret
