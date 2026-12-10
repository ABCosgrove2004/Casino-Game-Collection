
default rel

section .rdata

    ; Slots game title
    title          db 10, "========================", 10
                   db "         SLOTS", 10
                   db "========================", 10, 0

    ; Available symbols that can appear on the three reels
    symbols        db 'O', 'X', '7', '-', '/'

    ; Format used to display the three reel results
    slot_format    db "  %c | %c | %c", 10, 0

    ; Prompt and input format for collecting the player's wager
    bet_prompt     db "Enter your bet, ($10-$500, increments of $10): ", 0
    scan_format    db "%d", 0

    ; Messages displayed for invalid wagers or insufficient funds
    invalid_bet    db "Invalid bet. Must be multiple of $10 with max of $500.", 10, 0
    insufficient   db "Insufficient funds. Try a smaller bet.", 10, 0
    no_funds       db "Not enough money to place the minimum bet.", 10, 0

    ; Messages displayed depending on the slot machine result
    jackpot_text   db "JACKPOT!", 10, 0
    win_text       db "You win!", 10, 0
    small_win_text db "Two matching symbols!", 10, 0
    small_777_text db "Two 7s!", 10, 0
    loss_text      db "You lose!", 10, 0

    ; Format used to display the player's payout
    payout_format  db "Payout: $%d", 10, 0

section .text
global slots
extern printf
extern scanf
extern getchar
extern balance

; ---------------------------------------------------------
; slots
; Runs the slot machine game.
; Allows the player to place a wager and generates
; three random symbols to determine the payout.
; ---------------------------------------------------------
slots:
    push r12
    sub rsp, 48             ; Reserve stack space and maintain alignment for function calls

    ; Display the slots game title
    lea rcx, [title]
    xor eax, eax
    call printf

    ; Ensure player can afford the $10 minimum bet
    cmp dword [balance], 10
    jl .no_money

    ; -----------------------------------------
    ; Get player's wager
    ; -----------------------------------------
.bet_prompt:
    lea rcx, [bet_prompt]
    xor eax, eax
    call printf

    ; Read the wager amount
    lea rcx, [scan_format]
    lea rdx, [rsp + 32]
    xor eax, eax
    call scanf

    cmp eax, 1
    jne .bad_input          ; Handle input that could not be read as an integer

    ; -----------------------------------------
    ; Validate bet amount ($10-$500, multiple of 10)
    ; -----------------------------------------
    mov eax, [rsp + 32]

    cmp eax, 10
    jl .invalid             ; Wager must be at least $10

    cmp eax, 500
    jg .invalid             ; Wager cannot exceed $500

    ; Check that the wager is a multiple of $10
    xor edx, edx
    mov ecx, 10
    div ecx

    test edx, edx
    jnz .invalid            ; Reject the wager if there is a remainder

    ; -----------------------------------------
    ; Check available balance and deduct bet
    ; -----------------------------------------
    mov eax, [rsp + 32]     ; Load the wager amount
    cmp eax, [balance]
    jg .insufficient        ; Reject the wager if the player cannot afford it

    sub [balance], eax      ; Deduct the wager from the player's balance

    ; -----------------------------------------
    ; Generate all three reels in a loop
    ; -----------------------------------------
    ; Use R12D as the current reel index.
    ; Each reel receives a randomly selected symbol
    ; from the symbols array.
    xor r12d, r12d          ; Start at the first reel
    lea r10, [symbols]      ; Address of the available symbols
    lea r11, [rsp + 36]     ; Address of the storage area for reel results

.roll_loop:
    rdrand eax              ; Generate a random number
    jnc .roll_loop          ; Retry if random number generation fails

    ; Convert the random number into an index from 0 to 4
    xor edx, edx
    mov ecx, 5
    div ecx

    ; Retrieve the randomly selected symbol and store it
    movzx eax, byte [r10 + rdx]
    mov [r11 + r12], al

    inc r12d                ; Move to the next reel
    cmp r12d, 3
    jl .roll_loop           ; Repeat until all three reels are generated

    ; -----------------------------------------
    ; Display the reels
    ; -----------------------------------------
    ; Pass the three generated symbols to printf.
    lea rcx, [slot_format]
    movzx edx, byte [rsp + 36]
    movzx r8d, byte [rsp + 37]
    movzx r9d, byte [rsp + 38]
    xor eax, eax
    call printf

    ; -----------------------------------------
    ; Check whether all three symbols match
    ; -----------------------------------------
    ; Compare the first reel with the second and third.
    mov al, [rsp + 36]
    cmp al, [rsp + 37]
    jne .check_other_pairs

    cmp al, [rsp + 38]
    jne .check_other_pairs

    ; All three symbols match.
    ; Three 7s receive the jackpot multiplier.
    cmp al, '7'
    je .jackpot
    jmp .win                ; Any other three matching symbols receive the regular win

    ; -----------------------------------------
    ; Check whether any two symbols match
    ; -----------------------------------------
.check_other_pairs:
    ; Check whether the first and second reels match
    mov al, [rsp + 36]
    cmp al, [rsp + 37]
    je .check_pair

    ; Check whether the second and third reels match
    mov al, [rsp + 37]
    cmp al, [rsp + 38]
    je .check_pair

    ; Check whether the first and third reels match
    mov al, [rsp + 36]
    cmp al, [rsp + 38]
    je .check_pair

    ; No matching symbols were found
    jmp .loss

    ; -----------------------------------------
    ; Win branches (set multiplier in r8d and text in r9)
    ; -----------------------------------------
.check_pair:
    ; Determine whether the matching pair consists of two 7s
    cmp al, '7'
    je .two_sevens

    ; Any other matching pair receives a 1x payout
    mov r8d, 1
    lea r9, [small_win_text]
    jmp .apply_payout

.two_sevens:
    ; Two matching 7s receive a 2x payout
    mov r8d, 2
    lea r9, [small_777_text]
    jmp .apply_payout

.win:
    ; Three matching non-7 symbols receive a 3x payout
    mov r8d, 3
    lea r9, [win_text]
    jmp .apply_payout

.jackpot:
    ; Three matching 7s receive the 6x jackpot payout
    mov r8d, 6
    lea r9, [jackpot_text]

    ; -----------------------------------------
    ; Calculate and award payout
    ; -----------------------------------------
.apply_payout:
    mov eax, [rsp + 32]     ; Load the original wager
    imul eax, r8d           ; Multiply wager by the selected payout multiplier

    add [balance], eax      ; Add the gross payout to the player's balance
    mov [rsp + 40], eax     ; Save payout amount for display

    ; Display the appropriate winning message
    mov rcx, r9
    xor eax, eax
    call printf

    ; Display the amount paid to the player
.show_payout:
    lea rcx, [payout_format]
    mov edx, [rsp + 40]
    xor eax, eax
    call printf
    jmp .return_menu

    ; -----------------------------------------
    ; Losing result
    ; -----------------------------------------
.loss:
    lea rcx, [loss_text]
    xor eax, eax
    call printf
    jmp .return_menu

    ; -----------------------------------------
    ; Invalid wager handling
    ; -----------------------------------------
.invalid:
    ; Display an error and ask the player to enter another wager
    lea rcx, [invalid_bet]
    xor eax, eax
    call printf
    jmp .bet_prompt

.insufficient:
    ; Display an error if the wager exceeds the current balance
    lea rcx, [insufficient]
    xor eax, eax
    call printf
    jmp .bet_prompt

    ; -----------------------------------------
    ; Handle non-integer input
    ; -----------------------------------------
.bad_input:
    ; Clear remaining characters from the input buffer
    call getchar
    cmp eax, -1
    je .return_menu         ; Exit if end-of-file is reached

    cmp eax, 10
    jne .bad_input          ; Continue until the newline is consumed
    jmp .bet_prompt         ; Ask for the wager again

    ; -----------------------------------------
    ; Handle insufficient starting balance
    ; -----------------------------------------
.no_money:
    ; Display a message if the player cannot afford the minimum wager
    lea rcx, [no_funds]
    xor eax, eax
    call printf

.return_menu:
    ; Restore the stack and saved register before returning
    add rsp, 48
    pop r12
    ret
