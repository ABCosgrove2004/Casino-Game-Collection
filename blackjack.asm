default rel

section .data
    ; ----------------------------
    ; Game messages and prompts
    ; ----------------------------

    ; Main blackjack title
    title db 10, "========================", 10
          db "       BLACKJACK", 10
          db "========================", 10, 0

    ; Prompts for player decisions
    prompt db "Hit or Stand? (H/S): ", 0
    split_prompt db 10, "You have a pair! Split? (Y/N): ", 0

    ; Messages displayed for invalid choices
    invalid_choice db "Please enter H or S.", 10, 0
    invalid_split_choice db "Please enter Y or N.", 10, 0

    ; Messages for blackjack and game outcomes
    player_blackjack_msg db 10, "Blackjack! You win!", 10, 0
    dealer_blackjack_msg db 10, "Dealer has Blackjack! You lose.", 10, 0
    push_blackjack_msg   db 10, "Both have Blackjack! Push!", 10, 0
    dealer_bust_message  db "Dealer busts!", 10, 0
    bust_message         db "You bust!", 10, 0
    player_wins_msg      db "You win!", 10, 0
    dealer_wins_msg      db "Dealer wins!", 10, 0
    push_msg             db "Push! It's a tie!", 10, 0

    ; Wager prompts and error messages
    wager_prompt       db 10, "Enter your wager ($10-$5,000, increments of $10): $", 0
    invalid_bet        db "Invalid wager. Enter a multiple of $10 between $10 and $5,000.", 10, 0
    insufficient_funds db "You don't have enough money for that wager.", 10, 0
    split_funds_msg    db "You don't have enough money to split. Continuing with one hand.", 10, 0

    ; Formatting strings used with printf and scanf
    fmt_balance        db "Remaining balance: $%d", 10, 0
    fmt_int            db "%d", 0
    fmt_payout         db "Total payout: $%d", 10, 0
    fmt_final_balance  db "New balance: $%d", 10, 0

    ; Labels and formatting for displaying cards and totals
    dealer_label db 10, "Dealer:", 10, 0
    player_label db 10, "Player:", 10, 0
    hidden_card  db "[Hidden]", 10, 0
    total_format db "Total: %d", 10, 0
    newline      db 10, 0

    ; Labels used when the player splits their hand
    hand_one_active_label db 10, ">>> Hand 1 (PLAYING):", 10, 0
    hand_two_active_label db 10, ">>> Hand 2 (PLAYING):", 10, 0
    hand_one_label        db 10, "Player - Hand 1:", 10, 0
    hand_two_label        db 10, "Player - Hand 2:", 10, 0
    hand_one_result       db "Hand 1: ", 0
    hand_two_result       db "Hand 2: ", 0

    ; Individual card rank strings
    card_2  db "2", 0
    card_3  db "3", 0
    card_4  db "4", 0
    card_5  db "5", 0
    card_6  db "6", 0
    card_7  db "7", 0
    card_8  db "8", 0
    card_9  db "9", 0
    card_10 db "10", 0
    card_j  db "J", 0
    card_q  db "Q", 0
    card_k  db "K", 0
    card_a  db "A", 0

    ; Individual card suit strings
    suit_s db "S", 0
    suit_h db "H", 0
    suit_d db "D", 0
    suit_c db "C", 0

    ; Tables containing pointers to the card rank and suit strings
    ; Used to convert a numerical card ID into its displayed name
    bj_ranks_table dq card_2, card_3, card_4, card_5, card_6, card_7, card_8, card_9, card_10, card_j, card_q, card_k, card_a
    bj_suits_table dq suit_s, suit_h, suit_d, suit_c

    ; Formatting strings for displaying cards and reading characters
    fmt_card    db "%s%s ", 0
    scan_format db " %c", 0


section .bss

    ; Export hand information so other assembly files can access it
    global player_hand
    global player_count
    global dealer_hand
    global dealer_count

    ; Stores the player's original wager and additional split wager
    wager       resd 1
    split_wager resd 1

    ; Player's original hand and the number of cards in it
    player_hand  resd 12
    player_count resd 1

    ; Dealer's hand and the number of cards in it
    dealer_hand  resd 12
    dealer_count resd 1

    ; Pointers to the currently active hand and its card count
    active_hand  resq 1
    active_count resq 1

    ; Stores the player's second hand when splitting
    split_hand  resd 12
    split_count resd 1
    split_total resd 1

    ; Highest non-busted player total the dealer needs to beat
    dealer_target_score resd 1

    ; Stores the result of each hand for calculating payouts
    hand_one_result_code resd 1
    hand_two_result_code resd 1

    ; Tracks which hand is currently being played
    active_hand_number resd 1

    ; Stores the player's keyboard input
    player_choice resb 1

    ; Indicates whether the player chose to split
    is_split resd 1


section .text

    global blackjack

    ; External functions and variables provided by other files or libraries
    extern printf
    extern init_shuffled_deck
    extern deal_card
    extern scanf
    extern balance
    extern getchar


; --------------------------------------------------
; blackjack
; Main game function
; --------------------------------------------------

blackjack:
    ; Preserve RBX and reserve space for Windows x64 shadow space
    push rbx
    sub rsp, 32

    ; Display the blackjack title
    lea rcx, [title]
    xor eax, eax
    call printf

    ; Get the player's wager and deal the initial cards
    call get_blackjack_wager
    call blackjack_initial_deal

    ; Check whether either player or dealer has an initial blackjack
    call check_blackjack

    ; EAX = 0 means neither side has blackjack
    test eax, eax
    jz .normal_game

    ; Display and handle an immediate blackjack result
    mov ecx, eax
    call display_blackjack_result
    jmp .finished

.normal_game:
    ; Get the blackjack values of the player's first two cards
    mov ecx, [player_hand]
    call card_bj_value
    mov ebx, eax

    mov ecx, [player_hand + 4]
    call card_bj_value

    ; Offer the player a split if both cards have the same value
    cmp ebx, eax
    jne .no_split

.split_prompt_loop:
    ; Ask whether the player wants to split
    lea rcx, [split_prompt]
    xor eax, eax
    call printf

    ; Read the player's response
    lea rcx, [scan_format]
    lea rdx, [player_choice]
    xor eax, eax
    call scanf

    ; Accept either uppercase or lowercase Y/N
    movzx eax, byte [player_choice]
    cmp al, 'Y'
    je .split_selected
    cmp al, 'y'
    je .split_selected
    cmp al, 'N'
    je .no_split
    cmp al, 'n'
    je .no_split

    ; Display an error if the response was invalid
    lea rcx, [invalid_split_choice]
    xor eax, eax
    call printf

    ; Clear the remaining input from the keyboard buffer
.clear_split_input:
    call getchar
    cmp eax, -1
    je .finished
    cmp eax, 10
    jne .clear_split_input
    jmp .split_prompt_loop

.split_selected:
    ; Make sure the player can afford the additional wager
    mov eax, [balance]
    cmp eax, [wager]
    jl .split_unavailable

    ; Deduct the second wager from the player's balance
    mov eax, [wager]
    sub dword [balance], eax
    mov [split_wager], eax

    ; Mark the game as split
    mov dword [is_split], 1

    ; Move the second original card into the new hand
    mov eax, [player_hand + 4]
    mov [split_hand], eax

    ; Each hand now starts with one card
    mov dword [player_count], 1
    mov dword [split_count], 1

    ; Deal one new card to the first hand
    call deal_card
    mov [player_hand + 4], eax
    mov dword [player_count], 2

    ; Deal one new card to the second hand
    call deal_card
    mov [split_hand + 4], eax
    mov dword [split_count], 2
    jmp .split_ready

.split_unavailable:
    ; Inform the player that they cannot afford to split
    lea rcx, [split_funds_msg]
    xor eax, eax
    call printf

.no_split:
    ; Continue the game with only one hand
    mov dword [is_split], 0

.split_ready:
    ; Display the dealer's initial cards and the player's hand(s)
    call display_initial_hands

    ; Set the first hand as the active hand
    lea rax, [player_hand]
    mov [active_hand], rax
    lea rax, [player_count]
    mov [active_count], rax
    mov dword [active_hand_number], 1

    ; Play the first hand and save whether it busted
    call player_turn
    mov ebx, eax

    ; If the player did not split, skip the second hand
    cmp dword [is_split], 1
    jne .check_single_bust

    ; Set the second hand as the active hand
    lea rax, [split_hand]
    mov [active_hand], rax
    lea rax, [split_count]
    mov [active_count], rax
    mov dword [active_hand_number], 2

    ; Play the second hand
    call player_turn

    ; If both hands busted, skip the dealer's turn
    test ebx, ebx
    jz .run_dealer
    test eax, eax
    jz .run_dealer
    jmp .determine_result

.check_single_bust:
    ; Skip the dealer's turn if the player's only hand busted
    test ebx, ebx
    jnz .determine_result

.run_dealer:
    ; Play the dealer's turn if at least one player hand remains active
    call dealer_turn

.determine_result:
    ; Compare the dealer's hand against the player's hand(s)
    call determine_winner

    ; Calculate and award the player's winnings
    call pay_blackjack_winnings

.finished:
    ; Print a newline before returning to the main menu
    lea rcx, [newline]
    xor eax, eax
    call printf

    ; Restore the stack and return to the caller
    add rsp, 32
    pop rbx
    ret


; --------------------------------------------------
; Shared helpers: card BJ value & printing a hand
; --------------------------------------------------

; Input: ECX = card ID (0..51) -> Output: EAX = Blackjack value (2..11)
card_bj_value:
    ; Divide the card ID by 13 to get its rank
    ; EDX contains the remainder (rank index)
    mov eax, ecx
    xor edx, edx
    mov ecx, 13
    div ecx

    ; Ranks 0-6 represent cards 2-8
    cmp edx, 8
    jl .bj_num

    ; Ranks 8-11 represent 10, J, Q, and K
    cmp edx, 11
    jle .bj_ten

    ; Rank 12 represents an Ace, initially valued at 11
    mov eax, 11
    ret

.bj_num:
    ; Convert rank index into its blackjack value
    lea eax, [rdx + 2]
    ret

.bj_ten:
    ; All face cards and 10s are worth 10
    mov eax, 10
    ret


; Input: RCX = hand array ptr, EDX = card count
print_hand:
    ; Preserve registers used by this function
    push rbx
    push r12
    sub rsp, 40

    ; Save the hand address and number of cards
    mov r12, rcx
    mov ebx, edx
    xor esi, esi

.loop_cards:
    ; Stop when every card in the hand has been printed
    cmp esi, ebx
    jge .done_hand

    ; Get the current card ID and display it
    mov ecx, [r12 + rsi*4]
    call print_blackjack_card

    ; Move to the next card
    inc esi
    jmp .loop_cards

.done_hand:
    ; Restore registers and return
    add rsp, 40
    pop r12
    pop rbx
    ret


calculate_hand_value:
    ; Preserve registers used to track the hand and its total
    push rbx
    push r12
    push r13
    sub rsp, 32

    ; Save the hand address and card count
    mov rbx, rcx
    mov r12d, edx

    ; Initialize the running total, Ace count, and card index
    xor r13d, r13d      ; Running total
    xor r8d, r8d        ; Number of Aces
    xor esi, esi        ; Current card index

.card_loop:
    ; Stop when all cards have been processed
    cmp esi, r12d
    jge .finished

    ; Calculate the blackjack value of the current card
    mov ecx, [rbx + rsi*4]
    call card_bj_value

    ; Count Aces and initially treat them as 1 instead of 11
    cmp eax, 11
    jne .add_val
    inc r8d
    mov eax, 1

.add_val:
    ; Add the card's value to the running total
    add r13d, eax
    inc esi
    jmp .card_loop

.finished:
    ; If at least one Ace exists, upgrade one Ace from 1 to 11
    ; This is only done if the resulting total does not exceed 21
    test r8d, r8d
    jz .return_value
    cmp r13d, 11
    jg .return_value
    add r13d, 10

.return_value:
    ; Return the final hand total in EAX
    mov eax, r13d

    ; Restore registers and return
    add rsp, 32
    pop r13
    pop r12
    pop rbx
    ret


print_blackjack_card:
    ; Preserve registers and reserve stack space for printf
    push rbx
    push r12
    sub rsp, 40

    ; Save the card ID
    mov ebx, ecx

    ; Divide the card ID by 13 to determine its rank and suit
    mov eax, ebx
    xor edx, edx
    mov r8d, 13
    div r8d

    ; Look up the rank string using the remainder
    lea r10, [bj_ranks_table]
    mov rdx, [r10 + rdx*8]

    ; Look up the suit string using the quotient
    lea r11, [bj_suits_table]
    mov r8, [r11 + rax*8]

    ; Print the rank and suit together
    lea rcx, [fmt_card]
    xor eax, eax
    call printf

    ; Restore registers and return
    add rsp, 40
    pop r12
    pop rbx
    ret


blackjack_initial_deal:
    ; Preserve RBX and reserve Windows x64 shadow space
    push rbx
    sub rsp, 32

    ; Reset all hand counts and split-related variables
    mov dword [player_count], 0
    mov dword [dealer_count], 0
    mov dword [split_count], 0
    mov dword [split_wager], 0
    mov dword [is_split], 0

    ; Initialize and shuffle a new deck
    call init_shuffled_deck

    ; Deal the first card to the player
    call deal_card
    mov [player_hand], eax
    inc dword [player_count]

    ; Deal the first card to the dealer
    call deal_card
    mov [dealer_hand], eax
    inc dword [dealer_count]

    ; Deal the player's second card
    call deal_card
    mov [player_hand + 4], eax
    inc dword [player_count]

    ; Deal the dealer's second card
    call deal_card
    mov [dealer_hand + 4], eax
    inc dword [dealer_count]

    ; Restore registers and return
    add rsp, 32
    pop rbx
    ret


get_blackjack_wager:
    ; Preserve RBX and reserve stack space
    push rbx
    sub rsp, 32

.wager_loop:
    ; Prompt the player to enter a wager
    lea rcx, [wager_prompt]
    xor eax, eax
    call printf

    ; Read the wager as an integer
    lea rcx, [fmt_int]
    lea rdx, [wager]
    xor eax, eax
    call scanf

    ; Ensure scanf successfully read an integer
    cmp eax, 1
    jne .invalid_input

    ; Check the minimum wager
    mov eax, [wager]
    cmp eax, 10
    jl .invalid

    ; Check the maximum wager
    cmp eax, 5000
    jg .invalid

    ; Ensure the wager is a multiple of 10
    xor edx, edx
    mov ecx, 10
    div ecx
    test edx, edx
    jnz .invalid

    ; Make sure the player has enough money
    mov eax, [wager]
    cmp eax, [balance]
    jg .insufficient

    ; Deduct the wager from the player's balance
    sub dword [balance], eax

    ; Display the remaining balance
    lea rcx, [fmt_balance]
    mov edx, [balance]
    xor eax, eax
    call printf

    ; Restore registers and return
    add rsp, 32
    pop rbx
    ret

.invalid_input:
    ; Display an error if the input was not an integer
    lea rcx, [invalid_bet]
    xor eax, eax
    call printf

    ; Clear the remaining input from the keyboard buffer
.clear_bet_input:
    call getchar
    cmp eax, -1
    je .done_flush          ; Stop clearing input if end-of-file is reached
    cmp eax, 10
    jne .clear_bet_input   ; Continue until the newline is consumed

.done_flush:
    ; Return to the wager prompt after clearing the invalid input
    jmp .wager_loop

.invalid:
    ; Display an error for an out-of-range or invalid wager
    lea rcx, [invalid_bet]
    xor eax, eax
    call printf
    jmp .wager_loop

.insufficient:
    ; Display an error if the player cannot afford the wager
    lea rcx, [insufficient_funds]
    xor eax, eax
    call printf
    jmp .wager_loop


display_initial_hands:
    ; Preserve RBX and reserve stack space
    push rbx
    sub rsp, 32

    ; Display the dealer's first card and hide the second
    lea rcx, [dealer_label]
    xor eax, eax
    call printf

    mov ecx, [dealer_hand]
    call print_blackjack_card

    lea rcx, [hidden_card]
    xor eax, eax
    call printf

    ; Display the appropriate player hand label
    cmp dword [is_split], 1
    je .init_split_hand_one
    lea rcx, [player_label]
    jmp .init_print_h1_label

.init_split_hand_one:
    lea rcx, [hand_one_label]

.init_print_h1_label:
    xor eax, eax
    call printf

    ; Display the first hand's cards and total
    lea rcx, [player_hand]
    mov edx, [player_count]
    call print_hand

    lea rcx, [player_hand]
    mov edx, [player_count]
    call calculate_hand_value

    mov edx, eax
    lea rcx, [total_format]
    xor eax, eax
    call printf

    ; If the player did not split, there is no second hand to display
    cmp dword [is_split], 1
    jne .done

    ; Display the second hand's cards and total
    lea rcx, [hand_two_label]
    xor eax, eax
    call printf

    lea rcx, [split_hand]
    mov edx, [split_count]
    call print_hand

    lea rcx, [split_hand]
    mov edx, [split_count]
    call calculate_hand_value

    mov edx, eax
    lea rcx, [total_format]
    xor eax, eax
    call printf

.done:
    ; Restore registers and return
    add rsp, 32
    pop rbx
    ret


check_blackjack:
    ; Preserve registers and reserve stack space
    push rbx
    push r12
    sub rsp, 32

    ; R8D tracks whether the player has blackjack
    xor r8d, r8d

    ; Only check for blackjack if the player has two cards
    cmp dword [player_count], 2
    jne .check_dealer

    ; Determine the ranks of the player's two cards
    mov eax, [player_hand]
    xor edx, edx
    mov ecx, 13
    div ecx
    mov ebx, edx

    mov eax, [player_hand + 4]
    xor edx, edx
    div ecx
    mov r12d, edx

    ; Check whether the first card is an Ace
    cmp ebx, 12
    je .player_first_ace

    ; Otherwise, check whether the second card is an Ace
    cmp r12d, 12
    jne .check_dealer

    ; The other card must be a 10 or face card
    cmp ebx, 8
    jl .check_dealer
    jmp .player_blackjack

.player_first_ace:
    ; Check whether the second card is a 10 or face card
    cmp r12d, 8
    jl .check_dealer

.player_blackjack:
    ; Mark that the player has blackjack
    mov r8d, 1

.check_dealer:
    ; R9D tracks whether the dealer has blackjack
    xor r9d, r9d

    ; Only check for blackjack if the dealer has two cards
    cmp dword [dealer_count], 2
    jne .determine_result

    ; Determine the ranks of the dealer's two cards
    mov eax, [dealer_hand]
    xor edx, edx
    mov ecx, 13
    div ecx
    mov ebx, edx

    mov eax, [dealer_hand + 4]
    xor edx, edx
    div ecx
    mov r12d, edx

    ; Check whether the dealer's first card is an Ace
    cmp ebx, 12
    je .dealer_first_ace

    ; Otherwise, check whether the second card is an Ace
    cmp r12d, 12
    jne .determine_result

    ; The other card must be a 10 or face card
    cmp ebx, 8
    jl .determine_result
    jmp .dealer_blackjack

.dealer_first_ace:
    ; Check whether the dealer's second card is a 10 or face card
    cmp r12d, 8
    jl .determine_result

.dealer_blackjack:
    ; Mark that the dealer has blackjack
    mov r9d, 1

.determine_result:
    ; Determine the overall result
    cmp r8d, 1
    jne .player_check

    ; If both have blackjack, the result is a push
    cmp r9d, 1
    je .both

    ; Player has blackjack and dealer does not
    mov eax, 1
    jmp .done

.player_check:
    ; If only the dealer has blackjack, the dealer wins
    cmp r9d, 1
    je .dealer

    ; Neither side has blackjack
    xor eax, eax
    jmp .done

.both:
    ; Result code 3 represents a push between two blackjacks
    mov eax, 3
    jmp .done

.dealer:
    ; Result code 2 represents a dealer blackjack
    mov eax, 2

.done:
    ; Restore registers and return the result in EAX
    add rsp, 32
    pop r12
    pop rbx
    ret


display_blackjack_result:
    ; Preserve RBX and reserve stack space
    push rbx
    sub rsp, 32

    ; Check the result code passed in ECX
    cmp ecx, 1
    je .player
    cmp ecx, 2
    je .dealer
    cmp ecx, 3
    je .push
    jmp .done

.player:
    ; Award a 3:2 payout for the player's natural blackjack
    ; Calculate 1.5 times the original wager
    mov eax, [wager]
    imul eax, 5
    xor edx, edx
    mov ecx, 2
    div ecx

    ; Return the original wager plus winnings to the balance
    add [balance], eax

    lea rcx, [player_blackjack_msg]
    jmp .print

.dealer:
    ; Dealer blackjack means the player loses the wager
    lea rcx, [dealer_blackjack_msg]
    jmp .print

.push:
    ; Return the original wager when both have blackjack
    mov eax, [wager]
    add [balance], eax
    lea rcx, [push_blackjack_msg]

.print:
    ; Display the appropriate result message
    xor eax, eax
    call printf

.done:
    ; Restore registers and return
    add rsp, 32
    pop rbx
    ret


player_turn:
    ; Preserve registers used during the player's turn
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 40

    ; Save pointers to the active hand and its card count
    mov r12, [active_hand]
    mov r13, [active_count]

.turn_loop:
    ; Choose the appropriate label based on the active hand
    cmp dword [is_split], 1
    jne .regular_label
    cmp dword [active_hand_number], 1
    je .hand_one_label
    lea rcx, [hand_two_active_label]
    jmp .print_hand_label

.hand_one_label:
    lea rcx, [hand_one_active_label]
    jmp .print_hand_label

.regular_label:
    lea rcx, [player_label]

.print_hand_label:
    ; Display the active hand
    xor eax, eax
    call printf

    mov rcx, r12
    mov edx, [r13]
    call print_hand

    ; Calculate and display the current hand total
    mov rcx, r12
    mov edx, [r13]
    call calculate_hand_value
    mov r14d, eax

    mov edx, eax
    lea rcx, [total_format]
    xor eax, eax
    call printf

    ; Automatically stop if the player has busted or reached 21
    cmp r14d, 21
    jg .bust
    je .stand

    ; Ask the player whether they want to hit or stand
    lea rcx, [prompt]
    xor eax, eax
    call printf

    ; Read the player's choice
    lea rcx, [scan_format]
    lea rdx, [player_choice]
    xor eax, eax
    call scanf

    ; Accept uppercase and lowercase H/S
    movzx eax, byte [player_choice]
    cmp al, 'H'
    je .hit
    cmp al, 'h'
    je .hit
    cmp al, 'S'
    je .stand
    cmp al, 's'
    je .stand

    ; Display an error once and discard the rest of the line
    lea rcx, [invalid_choice]
    xor eax, eax
    call printf

.clear_turn_input:
    call getchar
    cmp eax, -1
    je .stand
    cmp eax, 10
    jne .clear_turn_input
    jmp .turn_loop

.hit:
    ; Deal another card and add it to the active hand
    call deal_card
    mov ebx, [r13]
    mov [r12 + rbx*4], eax

    ; Increase the active hand's card count
    inc dword [r13]
    jmp .turn_loop

.stand:
    ; Return 0 to indicate that the hand did not bust
    xor eax, eax
    jmp .done

.bust:
    ; Display a bust message and return 1
    lea rcx, [bust_message]
    xor eax, eax
    call printf
    mov eax, 1

.done:
    ; Restore registers and return the bust status
    add rsp, 40
    pop r14
    pop r13
    pop r12
    pop rbx
    ret


dealer_turn:
    ; Preserve registers and reserve stack space
    push rbx
    push r12
    sub rsp, 40

    ; Find the highest player total that has not busted
    ; The dealer only needs to beat a hand that is still valid
    mov dword [dealer_target_score], 0

    ; Calculate the first hand's total
    lea rcx, [player_hand]
    mov edx, [player_count]
    call calculate_hand_value

    ; Save its total if it is not over 21
    cmp eax, 21
    jg .check_split_target
    mov [dealer_target_score], eax

.check_split_target:
    ; If the player split, also check the second hand
    cmp dword [is_split], 1
    jne .calculate_total

    lea rcx, [split_hand]
    mov edx, [split_count]
    call calculate_hand_value

    ; Ignore the second hand if it busted
    cmp eax, 21
    jg .calculate_total

    ; Keep whichever non-busted hand has the higher total
    cmp eax, [dealer_target_score]
    jle .calculate_total
    mov [dealer_target_score], eax

.dealer_loop:
    ; Display the dealer's current hand
    lea rcx, [dealer_label]
    xor eax, eax
    call printf

    lea rcx, [dealer_hand]
    mov edx, [dealer_count]
    call print_hand

.calculate_total:
    ; Calculate the dealer's current hand value
    lea rcx, [dealer_hand]
    mov edx, [dealer_count]
    call calculate_hand_value
    mov r12d, eax

    ; Stop if the dealer has beaten the highest active player total
    cmp r12d, [dealer_target_score]
    jg .finished

    ; The dealer must also stand on 17 or higher
    cmp r12d, 17
    jge .finished

    ; Otherwise, deal another card
    call deal_card
    mov ebx, [dealer_count]
    lea r10, [dealer_hand]
    mov [r10 + rbx*4], eax

    ; Update the dealer's card count and continue
    inc dword [dealer_count]
    jmp .dealer_loop

.finished:
    ; Display a message if the dealer's total exceeds 21
    cmp r12d, 21
    jle .done

    lea rcx, [dealer_bust_message]
    xor eax, eax
    call printf

.done:
    ; Return the dealer's final total in EAX
    mov eax, r12d

    ; Restore registers and return
    add rsp, 40
    pop r12
    pop rbx
    ret


determine_winner:
    ; Preserve registers and reserve stack space
    push rbx
    push r12
    push r13
    push r14
    sub rsp, 40

    ; Add a newline before displaying the final hands
    lea rcx, [newline]
    xor eax, eax
    call printf

    ; Display the dealer's final hand
    lea rcx, [dealer_label]
    xor eax, eax
    call printf

    lea rcx, [dealer_hand]
    mov edx, [dealer_count]
    call print_hand

    ; Calculate and display the dealer's final total
    lea rcx, [dealer_hand]
    mov edx, [dealer_count]
    call calculate_hand_value
    mov r13d, eax

    mov edx, eax
    lea rcx, [total_format]
    xor eax, eax
    call printf

    ; Display the correct label for the player's first hand
    cmp dword [is_split], 1
    je .winner_split_h1
    lea rcx, [player_label]
    jmp .winner_print_h1

.winner_split_h1:
    lea rcx, [hand_one_label]

.winner_print_h1:
    xor eax, eax
    call printf

    ; Display the first hand and calculate its total
    lea rcx, [player_hand]
    mov edx, [player_count]
    call print_hand

    lea rcx, [player_hand]
    mov edx, [player_count]
    call calculate_hand_value
    mov r12d, eax

    mov edx, eax
    lea rcx, [total_format]
    xor eax, eax
    call printf

    ; Display the first hand's result label
    lea rcx, [hand_one_result]
    xor eax, eax
    call printf

    ; Compare the first hand against the dealer
    mov dword [active_hand_number], 1
    mov ebx, r12d
    call .compare_hand

    ; If there was no split, the first hand is the only hand
    cmp dword [is_split], 1
    jne .done

    ; Display the second hand
    lea rcx, [newline]
    xor eax, eax
    call printf

    lea rcx, [hand_two_label]
    xor eax, eax
    call printf

    lea rcx, [split_hand]
    mov edx, [split_count]
    call print_hand

    ; Calculate and display the second hand's total
    lea rcx, [split_hand]
    mov edx, [split_count]
    call calculate_hand_value
    mov [split_total], eax

    mov edx, eax
    lea rcx, [total_format]
    xor eax, eax
    call printf

    ; Display the second hand's result label
    lea rcx, [hand_two_result]
    xor eax, eax
    call printf

    ; Compare the second hand against the dealer
    mov dword [active_hand_number], 2
    mov ebx, [split_total]
    call .compare_hand

.done:
    ; Restore registers and return
    add rsp, 40
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.compare_hand:
    ; Reserve stack space before calling printf
    sub rsp, 40

    ; Reset the result code for the hand being compared
    cmp dword [active_hand_number], 2
    je .initialize_hand_two
    mov dword [hand_one_result_code], 0
    jmp .compare_ready

.initialize_hand_two:
    mov dword [hand_two_result_code], 0

.compare_ready:
    ; A player total above 21 is an automatic loss
    cmp ebx, 21
    jg .dealer_wins

    ; If the dealer busted, the player wins
    cmp r13d, 21
    jg .player_wins

    ; Compare the two totals
    cmp ebx, r13d
    jg .player_wins
    jl .dealer_wins

    ; Equal totals result in a push
    cmp dword [active_hand_number], 2
    je .push_hand_two
    mov dword [hand_one_result_code], 2
    jmp .display_push

.push_hand_two:
    mov dword [hand_two_result_code], 2

.display_push:
    ; Display the push message
    lea rcx, [push_msg]
    jmp .print_result

.player_wins:
    ; Record a win for the appropriate hand
    cmp dword [active_hand_number], 2
    je .win_hand_two
    mov dword [hand_one_result_code], 1
    jmp .display_win

.win_hand_two:
    mov dword [hand_two_result_code], 1

.display_win:
    ; Display the player's win message
    lea rcx, [player_wins_msg]
    jmp .print_result

.dealer_wins:
    ; Display the dealer's win message
    lea rcx, [dealer_wins_msg]

.print_result:
    ; Print the result and a blank line
    xor eax, eax
    call printf

    lea rcx, [newline]
    xor eax, eax
    call printf

    ; Restore the stack and return
    add rsp, 40
    ret


; Input: ECX = wager, EDX = result code (0=loss, 1=win, 2=push) -> Output: EAX = payout
calc_hand_payout:
    ; Determine the payout based on the hand's result
    cmp edx, 1
    je .win_pay
    cmp edx, 2
    je .push_pay

    ; A loss returns nothing
    xor eax, eax
    ret

.win_pay:
    ; A regular win returns twice the original wager
    lea eax, [rcx + rcx]
    ret

.push_pay:
    ; A push returns the original wager
    mov eax, ecx
    ret


pay_blackjack_winnings:
    ; Preserve registers and reserve stack space
    push rbx
    push r12
    sub rsp, 40

    ; Calculate the payout for the first hand
    mov ecx, [wager]
    mov edx, [hand_one_result_code]
    call calc_hand_payout
    mov r12d, eax

    ; If the player split, calculate the second hand's payout too
    cmp dword [is_split], 1
    jne .award_payout

    mov ecx, [split_wager]
    mov edx, [hand_two_result_code]
    call calc_hand_payout

    ; Add both hand payouts together
    add r12d, eax

.award_payout:
    ; Add the total payout back to the player's balance
    add [balance], r12d

    ; Display the total payout
    lea rcx, [fmt_payout]
    mov edx, r12d
    xor eax, eax
    call printf

    ; Display the player's updated balance
    lea rcx, [fmt_final_balance]
    mov edx, [balance]
    xor eax, eax
    call printf

    ; Restore registers and return
    add rsp, 40
    pop r12
    pop rbx
    ret