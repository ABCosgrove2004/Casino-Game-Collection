
default rel

section .bss

    ; Stores the 52 cards in the deck, with each card represented by one byte
    deck          resb 52

    ; Tracks the index of the next card to be dealt
    deck_position resd 1


section .text

    ; Make the deck initialization and card dealing functions accessible to other files
    global init_shuffled_deck
    global deal_card


; --------------------------------------------------
; init_shuffled_deck
; Initializes a standard 52-card deck and shuffles it
; using the Fisher-Yates algorithm
; --------------------------------------------------

init_shuffled_deck:
    ; Preserve R12 because it is used as the shuffle index
    push r12

    ; Load the address of the deck into R10
    lea r10, [deck]

    ; Initialize deck with card IDs from 0 through 51
    ; Each card ID represents a unique rank and suit combination
    xor ecx, ecx

.init_loop:
    ; Store the current card ID in the deck
    mov [r10 + rcx], cl

    ; Move to the next card ID
    inc ecx
    cmp ecx, 52
    jl .init_loop

    ; Reset the deck position so dealing starts at the first card
    mov dword [deck_position], 0

    ; Fisher-Yates shuffle:
    ; Start at the final card and swap it with a randomly selected
    ; card from the portion of the deck that has not yet been shuffled
    mov r12d, 51

.shuffle_loop:
    ; Stop when the shuffle reaches index zero
    test r12d, r12d
    jz .done

    ; Calculate the number of possible indices (i + 1)
    mov r8d, r12d
    inc r8d

    ; Calculate the rejection threshold to avoid modulo bias
    ; This ensures each possible shuffle index has an equal probability
    mov eax, r8d
    neg eax
    xor edx, edx
    div r8d
    mov r9d, edx

.retry_random:
    ; Generate a random 32-bit value using the RDRAND instruction
    ; Retry if the processor indicates that random data is unavailable
    rdrand eax
    jnc .retry_random

    ; Reject values below the threshold to prevent modulo bias
    cmp eax, r9d
    jb .retry_random

    ; Calculate a random index within the remaining shuffle range
    ; The remainder of the division is the selected index
    xor edx, edx
    div r8d
    mov r11d, edx

    ; Swap the card at the current index with the randomly selected card
    mov al, [r10 + r12]
    mov cl, [r10 + r11]
    mov [r10 + r12], cl
    mov [r10 + r11], al

    ; Move to the previous position in the deck
    dec r12d
    jmp .shuffle_loop

.done:
    ; Restore R12 and return to the calling function
    pop r12
    ret


; --------------------------------------------------
; deal_card
; Returns the next card from the shuffled deck
;
; Output:
;   EAX = Card ID (0-51)
;   EAX = -1 if the deck is empty
; --------------------------------------------------

deal_card:
    ; Load the current deck position
    mov eax, [deck_position]

    ; Check whether all 52 cards have already been dealt
    cmp eax, 52
    jae .deck_empty

    ; Load the address of the deck
    lea rdx, [deck]

    ; Retrieve the card at the current position
    ; MOVZX extends the byte-sized card ID into EAX
    movzx eax, byte [rdx + rax]

    ; Advance the deck position so the next call deals the following card
    inc dword [deck_position]
    ret

.deck_empty:
    ; Return -1 to indicate that no cards remain
    mov eax, -1
    ret
