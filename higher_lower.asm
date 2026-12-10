default rel

section .data
    ; ----------------------------
    ; Game title and instructions
    ; ----------------------------

    ; Main game title
    title db 10, "========================", 10
          db "    HIGHER OR LOWER", 10
          db "========================", 10, 0

    ; Instructions displayed before the game starts
    instructions db "Guess whether the next card is Higher (H), Lower (L), or Equal (E).", 10, 0

    ; ----------------------------
    ; Wager prompts and messages
    ; ----------------------------

    ; Prompts the player to enter a wager between $10 and $1,000
    wager_prompt   db 10, "Enter your wager ($10-$1,000, increments of $10): $", 0
    fmt_int        db "%d", 0

    ; Messages displayed when the wager is invalid or unaffordable
    fmt_invalid_bet db "Invalid wager. Enter a multiple of $10 between $10 and $1,000.", 10, 0
    fmt_insufficient db "You don't have enough balance for that wager.", 10, 0

    ; ----------------------------
    ; Player input and card display
    ; ----------------------------

    ; Prompts the player to guess the next card's rank
    prompt    db 10, "Your guess (H/L/E): ", 0

    ; scanf format for reading a single character
    fmt_char  db " %c", 0

    ; Format for displaying a card's rank and suit
    fmt_card  db "Card: %s of %s", 10, 0

    ; ----------------------------
    ; Game result messages
    ; ----------------------------

    fmt_reveal   db "The next card was: ", 0
    fmt_correct  db "Correct!", 10, 0
    fmt_wrong    db "Incorrect! The correct answer was %s.", 10, 0
    fmt_score    db 10, "Correct guesses: %d", 10, 0
    fmt_complete db 10, "You completed the deck!", 10, 0
    fmt_invalid  db "Please enter H, L, or E.", 10, 0

    ; ----------------------------
    ; Cash-out messages
    ; ----------------------------

    ; Displays the current payout, using a 64-bit integer
    cashout_value       db "Current cash-out value: $%lld", 10, 0

    ; Asks whether the player wants to cash out or continue
    cashout_prompt      db "Cash out (C) or continue (P)? ", 0

    ; Message displayed for an invalid cash-out choice
    fmt_cashout_invalid db "Please enter C or P.", 10, 0

    ; Displays the payout and the player's updated balance
    fmt_award           db 10, "You receive $%lld. Your new balance is $%d.", 10, 0

    ; Strings used to describe the actual direction of the next card
    fmt_higher db "Higher", 0
    fmt_lower  db "Lower", 0
    fmt_equal  db "Equal", 0

    ; ----------------------------
    ; Card lookup tables
    ; ----------------------------

    ; Array of pointers to each card rank string
    ; Card rank indices range from 0 to 12
    ranks_table:
        dq rank_2, rank_3, rank_4, rank_5
        dq rank_6, rank_7, rank_8, rank_9
        dq rank_10, rank_j, rank_q, rank_k, rank_a

    ; Array of pointers to each card suit string
    ; Suit indices range from 0 to 3
    suits_table:
        dq suit_spades, suit_hearts
        dq suit_diamonds, suit_clubs

    ; Individual card rank strings
    rank_2  db "2", 0
    rank_3  db "3", 0
    rank_4  db "4", 0
    rank_5  db "5", 0
    rank_6  db "6", 0
    rank_7  db "7", 0
    rank_8  db "8", 0
    rank_9  db "9", 0
    rank_10 db "10", 0
    rank_j  db "Jack", 0
    rank_q  db "Queen", 0
    rank_k  db "King", 0
    rank_a  db "Ace", 0

    ; Individual card suit strings
    suit_spades   db "Spades", 0
    suit_hearts   db "Hearts", 0
    suit_diamonds db "Diamonds", 0
    suit_clubs    db "Clubs", 0


section .bss

    ; Stores the card currently displayed and the next card to guess
    current_card    resd 1
    next_card       resd 1

    ; Stores the player's character input
    guess           resb 1

    ; Tracks the number of correctly guessed cards
    correct_guesses resd 1


section .text

    global higher_lower
    global compare_cards

    ; External functions and variables provided by other files or libraries
    extern init_shuffled_deck
    extern deal_card
    extern printf
    extern scanf
    extern balance
    extern getchar


; --------------------------------------------------
; higher_lower
; Main game function
; --------------------------------------------------

higher_lower:
    ; Establish a stack frame and preserve registers
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    sub rsp, 104

    ; Local variables:
    ; [rbp-32] = wager (32-bit integer)
    ; [rbp-40] = current payout (64-bit integer)
    ; [rbp-48] = cash-out choice

    ; Display the game title
    lea rcx, [title]
    xor eax, eax
    call printf

    ; Reset the number of correct guesses
    mov dword [correct_guesses], 0

.bet_prompt:
    ; Ask the player to enter their wager
    lea rcx, [wager_prompt]
    xor eax, eax
    call printf

    ; Read the wager as an integer
    lea rcx, [fmt_int]
    lea rdx, [rbp-32]
    xor eax, eax
    call scanf

    ; Check whether scanf successfully read an integer
    cmp eax, 1
    jne .invalid_bet_input

    ; Check that the wager is at least $10
    mov eax, [rbp-32]
    cmp eax, 10
    jl .invalid_bet

    ; Check that the wager does not exceed $1,000
    cmp eax, 1000
    jg .invalid_bet

    ; Ensure the wager is a multiple of $10
    xor edx, edx
    mov ecx, 10
    div ecx
    test edx, edx
    jnz .invalid_bet

    ; Check whether the player has enough money
    mov eax, [rbp-32]
    cmp eax, [balance]
    ja .insufficient_balance

    ; Deduct the wager from the player's balance
    sub dword [balance], eax

    ; Initialize the payout to the original wager
    ; MOVSXD converts the 32-bit wager into a signed 64-bit value
    movsxd rax, dword [rbp-32]
    mov [rbp-40], rax
    jmp .start_game

.invalid_bet_input:
    ; Display an error if the input was not an integer
    lea rcx, [fmt_invalid_bet]
    xor eax, eax
    call printf

    ; Clear the remaining input from the keyboard buffer
.clear_bet_input:
    call getchar
    cmp eax, 10
    jne .clear_bet_input
    jmp .bet_prompt

.invalid_bet:
    ; Display an error for an invalid wager
    lea rcx, [fmt_invalid_bet]
    xor eax, eax
    call printf
    jmp .bet_prompt

.insufficient_balance:
    ; Inform the player that they cannot afford the wager
    lea rcx, [fmt_insufficient]
    xor eax, eax
    call printf
    jmp .bet_prompt

.start_game:
    ; Display the game instructions
    lea rcx, [instructions]
    xor eax, eax
    call printf

    ; Initialize and shuffle a new deck
    call init_shuffled_deck

    ; Deal the first card and save it as the current card
    call deal_card
    mov [current_card], eax

    ; Display the first card
    mov ecx, eax
    call print_card

.game_loop:
    ; Deal the next card from the deck
    call deal_card

    ; Check whether the deck is empty
    cmp eax, -1
    je .completed

    ; Save the newly dealt card
    mov [next_card], eax

.game_loop_prompt:
    ; Ask the player to guess the next card's rank
    lea rcx, [prompt]
    xor eax, eax
    call printf

    ; Read the player's guess
    lea rcx, [fmt_char]
    lea rdx, [guess]
    xor eax, eax
    call scanf

    ; Convert the player's input to uppercase
    mov al, [guess]
    call to_upper_al
    mov [guess], al

    ; Check that the guess is H, L, or E
    cmp al, 'H'
    je .compare
    cmp al, 'L'
    je .compare
    cmp al, 'E'
    je .compare

    ; Display an error once and discard the rest of the line
    lea rcx, [fmt_invalid]
    xor eax, eax
    call printf

; Display an error once and discard the rest of the line
.clear_guess_input:
    call getchar
    cmp eax, -1
    je .finish                 ; Stop clearing input if end-of-file is reached
    cmp eax, 10
    jne .clear_guess_input    ; Continue until the newline is consumed
    jmp .game_loop_prompt

.compare:
    ; Compare the current card's rank against the next card's rank
    ; ECX = current card ID
    ; EDX = next card ID
    ; EAX = comparison result (1=higher, -1=lower, 0=equal)
    mov ecx, [current_card]
    mov edx, [next_card]
    call compare_cards

    ; Check the result against the player's guess
    cmp byte [guess], 'H'
    je .guess_higher
    cmp byte [guess], 'L'
    je .guess_lower

    ; If the guess was Equal, check for a comparison result of 0
    cmp eax, 0
    je .correct
    jmp .incorrect

.guess_higher:
    ; A result of 1 means the next card is higher
    cmp eax, 1
    je .correct
    jmp .incorrect

.guess_lower:
    ; A result of -1 means the next card is lower
    cmp eax, -1
    je .correct
    jmp .incorrect

.correct:
    ; Increase the player's correct guess count
    inc dword [correct_guesses]

    ; Increase the current payout by 1.2x
    ; The multiplication and division calculate 120% of the current payout
    ; The result is capped at the maximum signed 32-bit integer
    mov rax, [rbp-40]
    imul rax, 12
    xor edx, edx
    mov rcx, 10
    div rcx

    ; Prevent the payout from exceeding INT_MAX
    cmp rax, 2147483647
    jbe .store_payout
    mov rax, 2147483647

.store_payout:
    ; Save the updated payout
    mov [rbp-40], rax

    ; Display the correct guess message
    lea rcx, [fmt_correct]
    xor eax, eax
    call printf

    ; The revealed card becomes the new current card
    mov eax, [next_card]
    mov [current_card], eax

    ; Display the new current card
    mov ecx, eax
    call print_card

    ; Display the current cash-out value
    lea rcx, [cashout_value]
    mov rdx, [rbp-40]
    xor eax, eax
    call printf

.cashout_prompt:
    ; Ask whether the player wants to cash out or continue
    lea rcx, [cashout_prompt]
    xor eax, eax
    call printf

    ; Read the player's choice
    lea rcx, [fmt_char]
    lea rdx, [rbp-48]
    xor eax, eax
    call scanf

    ; Convert the choice to uppercase
    mov al, [rbp-48]
    call to_upper_al
    mov [rbp-48], al

    ; C means cash out and P means continue playing
    cmp al, 'C'
    je .award_payout
    cmp al, 'P'
    je .game_loop

    ; Display an error once and discard the rest of the line
    lea rcx, [fmt_cashout_invalid]
    xor eax, eax
    call printf

    ; Display an error once and discard the rest of the line
.clear_cashout_input:
    call getchar
    cmp eax, -1
    je .finish                 ; Stop clearing input if end-of-file is reached
    cmp eax, 10
    jne .clear_cashout_input  ; Continue until the newline is consumed
    jmp .cashout_prompt

.incorrect:
    ; Preserve the comparison result while displaying messages
    mov r12d, eax

    ; Reveal the next card
    lea rcx, [fmt_reveal]
    xor eax, eax
    call printf

    mov ecx, [next_card]
    call print_card

    ; Determine the actual direction of the next card
    mov eax, r12d
    lea rdx, [fmt_equal]
    cmp eax, 1
    je .actual_higher
    cmp eax, -1
    je .actual_lower
    jmp .show_result

.actual_higher:
    ; The next card had a higher rank
    lea rdx, [fmt_higher]
    jmp .show_result

.actual_lower:
    ; The next card had a lower rank
    lea rdx, [fmt_lower]

.show_result:
    ; Display the correct answer
    lea rcx, [fmt_wrong]
    xor eax, eax
    call printf

    ; Display the number of correct guesses
    call print_score
    jmp .finish

.completed:
    ; The player successfully reached the end of the deck
    lea rcx, [fmt_complete]
    xor eax, eax
    call printf

    ; Display the final number of correct guesses
    call print_score

    ; Award the current payout
    jmp .award_payout

.award_payout:
    ; Add the current payout to the player's remaining balance
    mov rax, [rbp-40]
    mov edx, [balance]
    add rax, rdx

.save_balance:
    ; Save the updated balance
    mov [balance], eax

    ; Display the payout and updated balance
    lea rcx, [fmt_award]
    mov rdx, [rbp-40]
    mov r8d, [balance]
    xor eax, eax
    call printf

.finish:
    ; Restore the stack and preserved registers
    add rsp, 104
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret


; --------------------------------------------------
; Helpers: lowercase-to-uppercase & score output
; --------------------------------------------------

to_upper_al:
    ; Check whether AL contains a lowercase letter
    cmp al, 'a'
    jb .done_upper
    cmp al, 'z'
    ja .done_upper

    ; Convert lowercase ASCII to uppercase by subtracting 32
    sub al, 32

.done_upper:
    ; Return the converted character in AL
    ret


print_score:
    ; Reserve Windows x64 shadow space before calling printf
    sub rsp, 40

    ; Pass the correct guess count as the second argument
    mov edx, [correct_guesses]
    lea rcx, [fmt_score]
    xor eax, eax
    call printf

    ; Restore the stack and return
    add rsp, 40
    ret


; --------------------------------------------------
; Function for printing card
; --------------------------------------------------

print_card:
    ; Preserve registers and reserve stack space
    push rbx
    push r12
    push r13
    sub rsp, 32

    ; Save the card ID
    mov ebx, ecx

    ; Divide the card ID by 13 to determine its rank and suit
    ; The remainder gives the rank index
    ; The quotient gives the suit index
    mov eax, ebx
    xor edx, edx
    mov r8d, 13
    div r8d

    ; Look up the rank string using the remainder
    lea r10, [ranks_table]
    mov r12, [r10 + rdx*8]

    ; Look up the suit string using the quotient
    lea r10, [suits_table]
    mov r13, [r10 + rax*8]

    ; Print the card's rank and suit
    lea rcx, [fmt_card]
    mov rdx, r12
    mov r8, r13
    xor eax, eax
    call printf

    ; Restore registers and return
    add rsp, 32
    pop r13
    pop r12
    pop rbx
    ret


; --------------------------------------------------
; Function for comparing cards
; --------------------------------------------------

compare_cards:
    ; Preserve RBX and reserve Windows x64 shadow space
    push rbx
    sub rsp, 32

    ; Save the next card ID because the function calls card_rank
    mov ebx, edx

    ; Get the current card's rank
    mov eax, ecx
    call card_rank
    mov r8d, eax

    ; Get the next card's rank
    mov eax, ebx
    call card_rank
    mov r9d, eax

    ; Restore the stack and RBX
    add rsp, 32
    pop rbx

    ; Compare the two card ranks
    cmp r9d, r8d
    jg .higher
    jl .lower

    ; Return 0 if both cards have the same rank
    xor eax, eax
    ret

.higher:
    ; Return 1 if the next card has a higher rank
    mov eax, 1
    ret

.lower:
    ; Return -1 if the next card has a lower rank
    mov eax, -1
    ret


card_rank:
    ; Convert a card ID into its rank
    ; Divide by 13 to obtain the rank index in EDX
    xor edx, edx
    mov ecx, 13
    div ecx

    ; Convert the rank index into its numerical value
    ; Cards 2-10 become 2-10, J/Q/K become 11-13
    ; Ace is assigned 1 so it ranks below a 2
    add edx, 2
    cmp edx, 14
    jne .rank_ok
    mov edx, 1

.rank_ok:
    ; Return the calculated rank in EAX
    mov eax, edx
    ret