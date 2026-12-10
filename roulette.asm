
default rel

section .rdata
    ; Roulette game title
    title db 10, "========================", 10
          db "        ROULETTE", 10
          db "========================", 10, 0

    ; Menu displaying the available betting options
    menu db 10, "Choose your bet:", 10
         db "1. Red", 10
         db "2. Black", 10
         db "3. Odd", 10
         db "4. Even", 10
         db "5. Low (1-18)", 10
         db "6. High (19-36)", 10
         db "7. 1st Dozen (1-12)", 10
         db "8. 2nd Dozen (13-24)", 10
         db "9. 3rd Dozen (25-36)", 10
         db "10. Straight Number (0-36)", 10
         db 10, "Enter your choice: ", 0

    ; Prompts for selecting a specific number and entering a wager
    number_prompt db "Enter a number (0-36): ", 0
    wager_prompt  db "Enter your wager (minimum $10, multiples of $10): $", 0

    ; Format used to read integer input
    scan_format   db "%d", 0

    ; Formats and messages for displaying the balance and handling errors
    balance_format db 10, "Current Balance: $%d", 10, 0
    invalid_bet    db 10, "Invalid bet selection.", 10, 0
    invalid_number db 10, "Invalid number.", 10, 0
    invalid_wager  db 10, "Invalid wager. Use multiples of $10, minimum $10.", 10, 0
    insufficient   db 10, "You do not have enough money for that wager.", 10, 0

    ; Format for displaying the roulette result and its color
    result_format  db 10, "The wheel landed on %d (%s).", 10, 0
    red_text       db "Red", 0
    black_text     db "Black", 0
    green_text     db "Green", 0

    ; Lookup table for converting color codes into their display strings
    ; 0 = Black, 1 = Red, 2 = Green
    color_names    dq black_text, red_text, green_text

    ; Messages displayed depending on whether the player's bet wins
    win_text       db "Your selection matched!", 10, 0
    loss_text      db "Your selection did not match.", 10, 0

    ; Format for displaying the player's payout
    payout_format  db "You receive $%d!", 10, 0

section .data
    ; Color assigned to each roulette number (0-36)
    ; 0 = Black, 1 = Red, 2 = Green
    colors db 2
           db 1, 0, 1, 0, 1, 0, 1, 0, 1, 0
           db 0, 1, 0, 1, 0, 1, 0, 1, 1, 0
           db 1, 0, 1, 0, 1, 0, 1, 0, 0, 1
           db 0, 1, 0, 1, 0, 1

section .bss
    ; Variables used to store the player's selection and game results
    bet             resd 1  ; Selected betting option (1-10)
    wager           resd 1  ; Amount of money wagered
    selected_number resd 1  ; Number selected for a straight-number bet
    result          resd 1  ; Number selected by the roulette wheel (0-36)

section .text
global roulette
extern printf
extern scanf
extern getchar
extern balance

; ---------------------------------------------------------
; roulette
; Runs the roulette game.
; Allows the player to select a betting option, place a
; wager, and receive a payout if their selection matches.
; ---------------------------------------------------------
roulette:
    sub rsp, 40             ; Reserve stack space and maintain alignment for function calls

    ; Display the roulette game title
    lea rcx, [title]
    xor eax, eax
    call printf

    ; -----------------------------------------
    ; Get player's betting selection
    ; -----------------------------------------
.select_bet:
    lea rcx, [menu]
    xor eax, eax
    call printf

    ; Read the selected betting option
    lea rcx, [scan_format]
    lea rdx, [bet]
    xor eax, eax
    call scanf

    cmp eax, 1
    jne .bad_bet_input      ; Handle input that could not be read as an integer

    ; Validate that the selection is between 1 and 10
    mov eax, [bet]
    cmp eax, 1
    jl .invalid_bet_err
    cmp eax, 10
    jg .invalid_bet_err

    ; Only a straight-number bet requires an additional number selection
    cmp eax, 10
    jne .get_wager

    ; -----------------------------------------
    ; Get player's selected number
    ; -----------------------------------------
.select_number:
    lea rcx, [number_prompt]
    xor eax, eax
    call printf

    ; Read the number the player wants to bet on
    lea rcx, [scan_format]
    lea rdx, [selected_number]
    xor eax, eax
    call scanf

    cmp eax, 1
    jne .bad_number_input   ; Handle input that could not be read as an integer

    ; Make sure the selected number is between 0 and 36
    mov eax, [selected_number]
    cmp eax, 0
    jl .invalid_number_err
    cmp eax, 36
    jg .invalid_number_err

    ; -----------------------------------------
    ; Get player's wager
    ; -----------------------------------------
.get_wager:
    ; Display the player's current balance
    lea rcx, [balance_format]
    mov edx, [balance]
    xor eax, eax
    call printf

    ; Ask the player to enter their wager
    lea rcx, [wager_prompt]
    xor eax, eax
    call printf

    ; Read the wager amount
    lea rcx, [scan_format]
    lea rdx, [wager]
    xor eax, eax
    call scanf

    cmp eax, 1
    jne .bad_wager_input   ; Handle input that could not be read as an integer

    ; -----------------------------------------
    ; Validate wager amount
    ; -----------------------------------------
    mov eax, [wager]

    cmp eax, 10
    jl .invalid_wager_err  ; Wager must be at least $10

    ; Check that the wager is a multiple of $10
    xor edx, edx
    mov ecx, 10
    div ecx

    test edx, edx
    jnz .invalid_wager_err ; Reject the wager if there is a remainder

    ; -----------------------------------------
    ; Check balance and deduct wager
    ; -----------------------------------------
    mov eax, [wager]
    cmp eax, [balance]
    jg .insufficient_err   ; Reject the wager if the player cannot afford it

    sub [balance], eax     ; Deduct the wager from the player's balance

    ; -----------------------------------------
    ; Generate roulette result (0-36)
    ; -----------------------------------------
.retry:
    rdrand eax              ; Generate a random number
    jnc .retry              ; Retry if random number generation fails

    ; Convert the random number into a value from 0 to 36
    xor edx, edx
    mov ecx, 37
    div ecx

    mov [result], edx       ; Store the remainder as the roulette result

    ; -----------------------------------------
    ; Look up the result's color
    ; -----------------------------------------
    ; Use the roulette result as an index into the color array.
    ; The resulting color code is then used to find its display string.
    lea r10, [colors]
    movzx eax, byte [r10 + rdx]

    lea r11, [color_names]
    mov r8, [r11 + rax * 8]

    ; Display the winning number and its color
    lea rcx, [result_format]
    mov edx, [result]
    xor eax, eax
    call printf

    ; -----------------------------------------
    ; Evaluate player's bet
    ; -----------------------------------------
    ; Compare the selected betting option with the roulette result.
    mov eax, [bet]
    mov edx, [result]

    cmp eax, 1
    je .check_red

    cmp eax, 2
    je .check_black

    cmp eax, 3
    je .check_odd

    cmp eax, 4
    je .check_even

    cmp eax, 5
    je .range_1_18

    cmp eax, 6
    je .range_19_36

    cmp eax, 7
    je .range_1_12

    cmp eax, 8
    je .range_13_24

    cmp eax, 9
    je .range_25_36

    ; Bet 10: Straight number
    ; The player wins only if the roulette result matches
    ; the exact number they selected.
    cmp edx, [selected_number]
    je .win
    jmp .loss

    ; -----------------------------------------
    ; Color bets
    ; -----------------------------------------
.check_red:
    test edx, edx
    jz .loss               ; Zero is green, so it cannot win a red bet

    lea r10, [colors]
    cmp byte [r10 + rdx], 1 ; Check whether the result is red
    je .win
    jmp .loss

.check_black:
    test edx, edx
    jz .loss               ; Zero is green, so it cannot win a black bet

    lea r10, [colors]
    cmp byte [r10 + rdx], 0 ; Check whether the result is black
    je .win
    jmp .loss

    ; -----------------------------------------
    ; Odd and even bets
    ; -----------------------------------------
.check_odd:
    test edx, edx
    jz .loss               ; Zero is neither odd nor even

    test edx, 1            ; Check the lowest bit to determine odd/even
    jnz .win               ; A set lowest bit means the number is odd
    jmp .loss

.check_even:
    test edx, edx
    jz .loss               ; Zero does not count as an even-number win

    test edx, 1
    jz .win                ; A clear lowest bit means the number is even
    jmp .loss

    ; -----------------------------------------
    ; Set number ranges for range and dozen bets
    ; -----------------------------------------
    ; Each option assigns a lower and upper boundary
    ; before jumping to the shared range-checking code.
.range_1_18:
    mov r8d, 1
    mov r9d, 18
    jmp .check_range

.range_19_36:
    mov r8d, 19
    mov r9d, 36
    jmp .check_range

.range_1_12:
    mov r8d, 1
    mov r9d, 12
    jmp .check_range

.range_13_24:
    mov r8d, 13
    mov r9d, 24
    jmp .check_range

.range_25_36:
    mov r8d, 25
    mov r9d, 36

    ; -----------------------------------------
    ; Check whether result is within selected range
    ; -----------------------------------------
.check_range:
    cmp edx, r8d
    jl .loss               ; Result is below the lower boundary

    cmp edx, r9d
    jle .win               ; Result is within the range
    jmp .loss              ; Result is above the upper boundary

    ; -----------------------------------------
    ; Winning bet and payout
    ; -----------------------------------------
.win:
    lea rcx, [win_text]
    xor eax, eax
    call printf

    ; Determine the payout multiplier based on the betting option
    mov eax, [bet]
    mov ecx, 2             ; Default: even-money bets pay 2x

    cmp eax, 10
    je .straight_mult      ; Straight-number bets pay 36x

    cmp eax, 7
    jl .calc_payout        ; Options 1-6 use the default 2x multiplier

    mov ecx, 3             ; Dozen bets (7-9) pay 3x
    jmp .calc_payout

.straight_mult:
    mov ecx, 36            ; Straight-number bet pays 36x

.calc_payout:
    ; Calculate the gross payout and add it to the player's balance
    mov eax, [wager]
    imul eax, ecx          ; Multiply the wager by the payout multiplier
    add [balance], eax     ; Add the payout to the player's balance

    ; Display the payout amount
    lea rcx, [payout_format]
    mov edx, eax
    xor eax, eax
    call printf
    jmp .finished

    ; -----------------------------------------
    ; Losing bet
    ; -----------------------------------------
.loss:
    lea rcx, [loss_text]
    xor eax, eax
    call printf
    jmp .finished

    ; -----------------------------------------
    ; Input flushing and error handling
    ; -----------------------------------------
    ; Clear invalid input from the input buffer before
    ; displaying an error and asking the player again.

.bad_bet_input:
    call getchar
    cmp eax, -1
    je .finished           ; Exit if end-of-file is reached

    cmp eax, 10
    jne .bad_bet_input     ; Continue until the newline is consumed
    jmp .invalid_bet_err

.bad_number_input:
    call getchar
    cmp eax, -1
    je .finished

    cmp eax, 10
    jne .bad_number_input  ; Continue until the newline is consumed
    jmp .invalid_number_err

.bad_wager_input:
    call getchar
    cmp eax, -1
    je .finished

    cmp eax, 10
    jne .bad_wager_input   ; Continue until the newline is consumed
    jmp .invalid_wager_err

    ; -----------------------------------------
    ; Display errors and return to appropriate prompts
    ; -----------------------------------------
.invalid_bet_err:
    lea rcx, [invalid_bet]
    xor eax, eax
    call printf
    jmp .select_bet

.invalid_number_err:
    lea rcx, [invalid_number]
    xor eax, eax
    call printf
    jmp .select_number

.insufficient_err:
    lea rcx, [insufficient]
    xor eax, eax
    call printf
    jmp .get_wager

.invalid_wager_err:
    lea rcx, [invalid_wager]
    xor eax, eax
    call printf
    jmp .get_wager

.finished:
    ; Restore the stack before returning to the caller
    add rsp, 40
    ret
