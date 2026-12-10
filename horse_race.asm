
default rel

section .rdata
    ; Horse race title
    title db 10, "========================", 10
          db "        HORSE RACE", 10
          db "========================", 10, 0

    ; Formats used to display each horse and its assigned odds
    air_format    db "1. Air Shakur       - %d%%", 10, 0
    teio_format   db "2. Tokai Teio       - %d%%", 10, 0
    nature_format db "3. Nice Nature      - %d%%", 10, 0
    suzuka_format db "4. Silence Suzuka   - %d%%", 10, 0
    cafe_format   db "5. Manhattan Cafe   - %d%%", 10, 0

    ; Lookup table containing the display format for each horse
    horse_formats dq air_format, teio_format, nature_format, suzuka_format, cafe_format

    ; Formats and prompts for displaying the balance and collecting input
    balance_format db 10, "Current Balance: $%d", 10, 0
    prompt         db 10, "Choose your horse (1-5): ", 0
    bet_prompt     db "Enter your bet ($10-$5000, multiple of $10): ", 0
    scan_format    db "%d", 0

    ; Messages displayed when the player enters invalid input or lacks funds
    invalid_text   db 10, "Invalid selection.", 10, 0
    invalid_bet    db "Invalid bet. Enter a multiple of 10 between 10 and 5000.", 10, 0
    insufficient  db "Insufficient funds. Try a smaller bet.", 10, 0
    no_funds       db "Not enough money to place the minimum bet.", 10, 0

    ; Messages identifying the winning horse
    winner_air    db 10, "Winner: Air Shakur!", 10, 0
    winner_teio   db 10, "Winner: Tokai Teio!", 10, 0
    winner_nature db 10, "Winner: Nice Nature!", 10, 0
    winner_suzuka db 10, "Winner: Silence Suzuka!", 10, 0
    winner_cafe   db 10, "Winner: Manhattan Cafe!", 10, 0

    ; Lookup table containing each horse's winner message
    winner_msgs dq winner_air, winner_teio, winner_nature, winner_suzuka, winner_cafe

    ; Messages and format used to display the result of the player's prediction
    correct_text   db "Your prediction was correct!", 10, 0
    incorrect_text db "Your prediction was incorrect.", 10, 0
    payout_format  db "Payout: $%d", 10, 0

section .text
global horse_race
extern printf
extern scanf
extern getchar
extern balance

; ---------------------------------------------------------
; horse_race
; Runs the horse racing game.
; Allows the player to choose a horse, place a wager,
; and receive a payout if their selected horse wins.
; ---------------------------------------------------------
horse_race:
    push rbx
    sub rsp, 80             ; Reserve stack space for local variables and maintain alignment

    ; -----------------------------------------
    ; Initialize odds pool
    ; -----------------------------------------
    ; Store the five possible winning probabilities.
    ; These values are shuffled so each horse receives
    ; a randomly assigned probability.
    mov dword [rsp + 32], 45
    mov dword [rsp + 36], 25
    mov dword [rsp + 40], 15
    mov dword [rsp + 44], 10
    mov dword [rsp + 48], 5

    ; -----------------------------------------
    ; Shuffle odds using Fisher-Yates
    ; -----------------------------------------
    ; Shuffle the five odds values so that each horse
    ; receives a different randomly assigned probability.
    mov ebx, 4              ; Start at the last index

.shuffle:
.retry_shuffle:
    rdrand eax              ; Generate a random number
    jnc .retry_shuffle      ; Retry if the random number was not generated successfully

    mov ecx, ebx
    inc ecx                 ; Set the divisor to the current index + 1

    xor edx, edx
    div ecx                 ; Divide random number by divisor; remainder gives random index

    lea r10, [rsp + 32]     ; Address of the odds array

    ; Swap the odds at the current index and random index
    mov r11d, [r10 + rbx * 4]
    mov eax, [r10 + rdx * 4]

    mov [r10 + rbx * 4], eax
    mov [r10 + rdx * 4], r11d

    dec ebx                 ; Move to the previous index
    jnz .shuffle            ; Continue until the array has been shuffled

    ; -----------------------------------------
    ; Display horses and assigned odds
    ; -----------------------------------------
    ; Print the game title followed by each horse
    ; and its randomly assigned winning probability.
    lea rcx, [title]
    xor eax, eax
    call printf

    xor ebx, ebx            ; Start at the first horse
.print_horses_loop:
    lea r10, [horse_formats]
    mov rcx, [r10 + rbx * 8] ; Get the format string for the current horse

    lea r11, [rsp + 32]
    mov edx, [r11 + rbx * 4] ; Get the horse's assigned odds

    xor eax, eax
    call printf

    inc ebx
    cmp ebx, 5
    jl .print_horses_loop   ; Repeat for all five horses

    ; -----------------------------------------
    ; Get player's horse selection
    ; -----------------------------------------
.select_horse:
    lea rcx, [prompt]
    xor eax, eax
    call printf

    ; Read the player's selected horse number
    lea rcx, [scan_format]
    lea rdx, [rsp + 52]
    xor eax, eax
    call scanf

    cmp eax, 1
    jne .bad_selection_input ; Handle input that could not be read as an integer

    ; Make sure the selected horse is between 1 and 5
    mov eax, [rsp + 52]
    cmp eax, 1
    jl .invalid

    cmp eax, 5
    jg .invalid

    ; Ensure player can afford minimum bet before wagering
    cmp dword [balance], 10
    jl .no_money

    ; -----------------------------------------
    ; Get player's bet
    ; -----------------------------------------
.bet_prompt:
    ; Display the player's current balance
    lea rcx, [balance_format]
    mov edx, [balance]
    xor eax, eax
    call printf

    ; Ask the player to enter their wager
    lea rcx, [bet_prompt]
    xor eax, eax
    call printf

    ; Read the wager amount
    lea rcx, [scan_format]
    lea rdx, [rsp + 64]
    xor eax, eax
    call scanf

    cmp eax, 1
    jne .bad_bet_input      ; Handle input that could not be read as an integer

    ; -----------------------------------------
    ; Validate bet amount
    ; -----------------------------------------
    mov eax, [rsp + 64]

    cmp eax, 10
    jl .invalid_wager       ; Bet must be at least $10

    cmp eax, 5000
    jg .invalid_wager       ; Bet cannot exceed $5000

    ; Check that the wager is a multiple of $10
    xor edx, edx
    mov ecx, 10
    div ecx

    test edx, edx
    jnz .invalid_wager      ; Reject the wager if there is a remainder

    ; -----------------------------------------
    ; Check available balance and deduct bet
    ; -----------------------------------------
    mov eax, [rsp + 64]     ; Load the wager amount
    cmp eax, [balance]
    jg .insufficient_funds  ; Reject the wager if the player cannot afford it

    sub [balance], eax      ; Deduct the wager from the player's balance

    ; -----------------------------------------
    ; Generate winning number (1-100)
    ; -----------------------------------------
.retry_roll:
    rdrand eax              ; Generate a random number
    jnc .retry_roll         ; Retry if random number generation fails

    ; Convert the random number into a value from 1 to 100
    xor edx, edx
    mov ecx, 100
    div ecx

    inc edx                 ; Remainder is 0-99, so add 1
    mov [rsp + 56], edx     ; Store the winning number

    ; -----------------------------------------
    ; Determine which odds range won
    ; -----------------------------------------
    ; Each range corresponds to one of the five odds:
    ; 1-45 = 45%, 46-70 = 25%, 71-85 = 15%,
    ; 86-95 = 10%, and 96-100 = 5%.
    mov eax, [rsp + 56]
    mov r8d, 5              ; Default winning odds: 5%

    cmp eax, 45
    jle .target_45

    cmp eax, 70
    jle .target_25

    cmp eax, 85
    jle .target_15

    cmp eax, 95
    jle .target_10

    jmp .find_horse

.target_45:
    mov r8d, 45
    jmp .find_horse

.target_25:
    mov r8d, 25
    jmp .find_horse

.target_15:
    mov r8d, 15
    jmp .find_horse

.target_10:
    mov r8d, 10

    ; -----------------------------------------
    ; Find horse assigned winning odds
    ; -----------------------------------------
    ; Search the shuffled odds array for the probability
    ; selected by the winning number.
.find_horse:
    lea r10, [rsp + 32]     ; Address of the odds array
    xor ebx, ebx            ; Start at the first horse

.search_loop:
    cmp [r10 + rbx * 4], r8d ; Compare current odds with winning odds
    je .winner_found

    inc ebx
    cmp ebx, 5
    jl .search_loop         ; Continue searching the remaining horses

.winner_found:
    ; Store winning horse number (1-5)
    inc ebx                 ; Convert array index (0-4) to horse number (1-5)
    mov [rsp + 60], ebx

    ; -----------------------------------------
    ; Display winner via lookup table
    ; -----------------------------------------
    ; Use the winning horse number to select its message.
    mov eax, [rsp + 60]
    dec eax                 ; Convert horse number back to array index
    lea r10, [winner_msgs]
    mov rcx, [r10 + rax * 8]

    xor eax, eax
    call printf

    ; -----------------------------------------
    ; Check player's prediction
    ; -----------------------------------------
    ; Compare the player's selection with the winning horse.
    mov eax, [rsp + 52]
    cmp eax, [rsp + 60]
    je .correct             ; Jump to payout if the player chose correctly

    ; Player selected the wrong horse
    lea rcx, [incorrect_text]
    xor eax, eax
    call printf
    jmp .finished

    ; -----------------------------------------
    ; Correct prediction & payout
    ; -----------------------------------------
.correct:
    lea rcx, [correct_text]
    xor eax, eax
    call printf

    ; Get the odds assigned to the player's selected horse
    mov eax, [rsp + 52]
    dec eax
    mov edx, [rsp + 32 + rax * 4]

    ; Select the payout multiplier based on the horse's odds
    mov r8d, 16             ; Default: 5% horse -> 16x

    cmp edx, 45
    je .mult_2x

    cmp edx, 25
    je .mult_3x

    cmp edx, 15
    je .mult_5x

    cmp edx, 10
    je .mult_8x

    jmp .award_payout

.mult_2x:
    mov r8d, 2              ; 45% horse pays 2x
    jmp .award_payout

.mult_3x:
    mov r8d, 3              ; 25% horse pays 3x
    jmp .award_payout

.mult_5x:
    mov r8d, 5              ; 15% horse pays 5x
    jmp .award_payout

.mult_8x:
    mov r8d, 8              ; 10% horse pays 8x

.award_payout:
    ; Calculate the gross payout and add it to the balance
    mov eax, [rsp + 64]     ; Load original wager
    imul eax, r8d           ; Multiply wager by payout multiplier
    add [balance], eax      ; Add payout to player's balance
    mov [rsp + 68], eax     ; Save payout for display

    ; Display the amount paid to the player
    lea rcx, [payout_format]
    mov edx, [rsp + 68]
    xor eax, eax
    call printf
    jmp .finished

    ; -----------------------------------------
    ; Invalid input and error handling
    ; -----------------------------------------
.invalid:
    ; Display an error for an invalid horse selection
    lea rcx, [invalid_text]
    xor eax, eax
    call printf
    jmp .select_horse

.invalid_wager:
    ; Display an error for an invalid wager
    lea rcx, [invalid_bet]
    xor eax, eax
    call printf
    jmp .bet_prompt

.insufficient_funds:
    ; Display an error if the wager exceeds the current balance
    lea rcx, [insufficient]
    xor eax, eax
    call printf
    jmp .bet_prompt

.no_money:
    ; Display a message if the player cannot afford the minimum wager
    lea rcx, [no_funds]
    xor eax, eax
    call printf
    jmp .finished

.bad_selection_input:
    ; Clear the remaining characters from invalid selection input
    call getchar
    cmp eax, -1
    je .finished            ; Exit if end-of-file is reached

    cmp eax, 10
    jne .bad_selection_input ; Continue until the newline is consumed
    jmp .invalid

.bad_bet_input:
    ; Clear the remaining characters from invalid wager input
    call getchar
    cmp eax, -1
    je .finished            ; Exit if end-of-file is reached

    cmp eax, 10
    jne .bad_bet_input      ; Continue until the newline is consumed
    jmp .invalid_wager

.finished:
    ; Restore the stack and saved register before returning
    add rsp, 80
    pop rbx
    ret
