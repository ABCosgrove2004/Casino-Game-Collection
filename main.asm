
default rel

; --------------------------------------------------
; External functions and game modules
; --------------------------------------------------

extern printf
extern scanf
extern higher_lower
extern blackjack
extern slots
extern roulette
extern horse_race
extern getchar
extern fopen
extern fscanf
extern fprintf
extern fclose

section .data

    ; ----------------------------
    ; Main menu and balance display
    ; ----------------------------

    ; Title displayed at the top of the main menu
    menu_title db 10, "========================", 10
               db "    GAME  COLLECTION    ", 10
               db "========================", 10, 0

    ; Formats for displaying the player's balance and debt
    balance_format db 10, "Current Balance: $%d", 10, 0
    debt_format    db "Outstanding Debt: $%d", 10, 0

    ; Message displayed when the player cannot afford to play
    insufficient_balance_msg db 10, "You need at least $10 to play!", 10, 0

    ; Messages displayed when taking out a loan
    loan_message             db 10, "You received a $5,000 loan!", 10, 0
    loan_unavailable         db 10, "You can only borrow when your balance is under $10.", 10, 0

    ; ----------------------------
    ; Debt repayment messages
    ; ----------------------------

    ; Prompts for a repayment amount and displays the maximum allowed payment
    repayment_prompt         db 10, "Enter amount to pay (Max available: $%d, 0 to cancel): ", 0

    ; Messages displayed after a successful repayment
    repayment_success        db 10, "You paid $%d toward your debt!", 10, 0
    repayment_cleared        db "Your debt is now completely paid off!", 10, 0

    ; Messages for invalid or unavailable repayment attempts
    repayment_unavailable    db 10, "You need $20 or more in your balance to make a debt payment.", 10, 0
    repayment_too_high       db 10, "You can only pay up to $%d while keeping $10.", 10, 0
    repayment_invalid_amount db 10, "Please enter a positive amount.", 10, 0
    no_debt_message          db 10, "You currently have no outstanding debt.", 10, 0
    repayment_cancelled      db 10, "Repayment cancelled.", 10, 0

    ; ----------------------------
    ; Replay and menu input
    ; ----------------------------

    ; Prompts the player to decide whether to replay a game
    replay_prompt      db 10, "Play again? (Y/N): ", 0

    ; Error message for an invalid Y/N response
    yn_invalid         db 10, "Please enter Y or N.", 10, 0

    ; scanf format for reading a single character
    replay_scan_format db " %c", 0

    ; ----------------------------
    ; Main menu options
    ; ----------------------------

    ; Displays the available games and other menu actions
    menu_options db 10
                 db "1. Blackjack", 10
                 db "2. Higher or Lower", 10
                 db "3. Horse Race", 10
                 db "4. Roulette", 10
                 db "5. Slots", 10
                 db "6. Take out a loan.", 10
                 db "7. Pay off debt.", 10
                 db "8. New Game", 10
                 db "9. Exit", 10
                 db 10, "Choose a game: ", 0

    ; General menu input error and exit message
    invalid_choice db 10, "Invalid choice. Please try again.", 10, 0
    exit_message   db 10, "Thanks for playing!", 10, 0

    ; scanf format for reading an integer
    scan_format    db "%d", 0

    ; ----------------------------
    ; New game confirmation
    ; ----------------------------

    ; Asks whether the player wants to start a new game
    new_game_prompt  db 10, "Start a new game? (Y/N) ", 0

    ; Warns that starting a new game erases the current progress
    new_game_confirm db 10, "Are you sure? Your current progress will be erased. (Y/N): ", 0

    ; ----------------------------
    ; Save file configuration
    ; ----------------------------

    ; Name of the file used to store the player's progress
    save_filename     db "save.dat", 0

    ; File modes used when loading and saving
    read_mode         db "r", 0
    write_mode        db "w", 0

    ; Formats for reading and writing the balance and debt
    save_format       db "%d %d", 0
    save_write_format db "%d %d", 10, 0

    ; ----------------------------
    ; Game function lookup table
    ; ----------------------------

    ; Stores pointers to the game functions in menu order
    ; Menu choices 1-5 correspond to these entries
    game_table dq blackjack, higher_lower, horse_race, roulette, slots

; Make the player's balance accessible to the individual game modules
global balance


section .bss

    ; Stores the player's selected menu option or repayment amount
    choice        resd 1

    ; Stores the player's current money and outstanding debt
    balance       resd 1
    debt          resd 1

    ; Remembers which game the player selected for replay
    last_game     resd 1

    ; Stores the player's Y/N response
    replay_choice resb 1

    ; Stores the file pointer returned by fopen
    save_file     resq 1


section .text

    global main

; --------------------------------------------------
; Main program
; --------------------------------------------------

main:
    ; Preserve RBX and reserve Windows x64 shadow space
    push rbx
    sub rsp, 32

    ; Set the default starting balance and debt
    ; These values are replaced if a valid save file is loaded
    mov dword [balance], 10000
    mov dword [debt], 0

    ; Attempt to open an existing save file for reading
    lea rcx, [save_filename]
    lea rdx, [read_mode]
    call fopen

    ; If the file could not be opened, continue with default values
    test rax, rax
    jz .menu_loop

    ; Save the file pointer for later use
    mov [save_file], rax

    ; Read the saved balance and debt from the file
    ; fscanf returns the number of successfully read values in EAX
    mov rcx, rax
    lea rdx, [save_format]
    lea r8, [balance]
    lea r9, [debt]
    xor eax, eax
    call fscanf

    ; Check whether both saved values were successfully loaded
    cmp eax, 2
    je .close_load

    ; If the save data is incomplete, restore the default values
    mov dword [balance], 10000
    mov dword [debt], 0

.close_load:
    ; Close the save file after loading is complete
    mov rcx, [save_file]
    call fclose

; --------------------------------------------------
; Main Menu
; --------------------------------------------------

.menu_loop:
    ; Display the main menu title
    lea rcx, [menu_title]
    xor eax, eax
    call printf

    ; Display the player's current balance
    lea rcx, [balance_format]
    mov edx, [balance]
    xor eax, eax
    call printf

    ; Display the player's outstanding debt
    lea rcx, [debt_format]
    mov edx, [debt]
    xor eax, eax
    call printf

    ; Display the available games and menu actions
    lea rcx, [menu_options]
    xor eax, eax
    call printf

    ; Read the player's menu selection
    lea rcx, [scan_format]
    lea rdx, [choice]
    xor eax, eax
    call scanf

    ; Ensure scanf successfully read an integer
    cmp eax, 1
    jne .invalid

    ; Save the selected menu option in EBX
    mov ebx, [choice]

    ; Choices 1-5 launch the corresponding game
    cmp ebx, 1
    jl .invalid
    cmp ebx, 5
    jle .launch_game

    ; Check the remaining menu options
    cmp ebx, 6
    je .take_loan
    cmp ebx, 7
    je .repay_debt
    cmp ebx, 8
    je .new_game
    cmp ebx, 9
    je .exit

.invalid:
    ; Display an error for an invalid menu selection
    lea rcx, [invalid_choice]
    xor eax, eax
    call printf

    ; Clear the rest of the input line before displaying the menu again
.clear_input:
    call getchar
    cmp eax, 10
    je .menu_loop

    ; Exit the program if the end of input is reached
    cmp eax, -1
    je .exit_message

    ; Continue discarding characters until the newline is found
    jmp .clear_input

; --------------------------------------------------
; Launch and replay games
; --------------------------------------------------

.launch_game:
    ; Remember the selected game so it can be replayed
    mov [last_game], ebx

.run_selected_game:
    ; Require at least $10 in the balance before launching a game
    cmp dword [balance], 10
    jl .insufficient_balance

    ; Display the player's balance before starting the game
    lea rcx, [balance_format]
    mov edx, [balance]
    xor eax, eax
    call printf

    ; Convert the menu choice into a zero-based game table index
    mov eax, [last_game]
    dec eax

    ; Retrieve the corresponding game function address
    lea r10, [game_table]
    mov rax, [r10 + rax*8]

    ; Call the selected game function
    call rax

.replay_prompt:
    ; Return to the menu if the player no longer has enough money to play
    cmp dword [balance], 10
    jl .menu_loop

    ; Ask whether the player wants to play the same game again
    lea rcx, [replay_prompt]
    call prompt_yn

    ; A return value of 1 means Yes, so launch the game again
    test eax, eax
    jnz .run_selected_game

    ; Otherwise, return to the main menu
    jmp .menu_loop

.insufficient_balance:
    ; Inform the player that they need at least $10 to play
    lea rcx, [insufficient_balance_msg]
    xor eax, eax
    call printf
    jmp .menu_loop

; --------------------------------------------------
; Start a new game
; --------------------------------------------------

.new_game:
    ; Ask whether the player wants to start a new game
    lea rcx, [new_game_prompt]
    call prompt_yn

    ; Return to the menu if the player answers No
    test eax, eax
    jz .menu_loop

    ; Ask for a second confirmation before erasing progress
    lea rcx, [new_game_confirm]
    call prompt_yn

    ; Return to the menu if the player cancels
    test eax, eax
    jz .menu_loop

    ; Reset the balance and debt to their starting values
    mov dword [balance], 10000
    mov dword [debt], 0

    ; Save the reset values to the save file
    call save_game_state
    jmp .menu_loop

; --------------------------------------------------
; Take out a loan
; --------------------------------------------------

.take_loan:
    ; Loans are only available when the balance is below $10
    cmp dword [balance], 10
    jge .loan_unavailable

    ; Add $5,000 to the player's balance and outstanding debt
    add dword [balance], 5000
    add dword [debt], 5000

    ; Inform the player that the loan was added
    lea rcx, [loan_message]
    xor eax, eax
    call printf
    jmp .menu_loop

.loan_unavailable:
    ; Display an error if the player's balance is $10 or higher
    lea rcx, [loan_unavailable]
    xor eax, eax
    call printf
    jmp .menu_loop

; --------------------------------------------------
; Repay outstanding debt
; --------------------------------------------------

.repay_debt:
    ; Check whether the player has any debt to repay
    cmp dword [debt], 0
    je .no_debt

    ; Require the player to have more than $10 before making a payment
    cmp dword [balance], 10
    jle .cannot_repay

    ; Calculate the maximum payment while keeping at least $10
    ; The maximum is the smaller of the debt and balance minus $10
    mov eax, [balance]
    sub eax, 10
    cmp eax, [debt]
    jle .max_ready
    mov eax, [debt]

.max_ready:
    ; Store the maximum permitted repayment in EBX
    mov ebx, eax

    ; Display the repayment prompt and maximum payment amount
    lea rcx, [repayment_prompt]
    mov edx, ebx
    xor eax, eax
    call printf

    ; Read the requested repayment amount
    lea rcx, [scan_format]
    lea rdx, [choice]
    xor eax, eax
    call scanf

    ; Ensure the repayment amount was successfully read as an integer
    cmp eax, 1
    jne .invalid

    ; Check whether the player entered zero to cancel
    mov ecx, [choice]
    cmp ecx, 0
    je .cancel_repayment

    ; Reject negative repayment amounts
    jl .invalid_repayment_amount

    ; Reject payments greater than the permitted maximum
    cmp ecx, ebx
    jg .repayment_over_max

    ; Save the payment amount in EBX before calling printf
    mov ebx, ecx

    ; Subtract the payment from both the player's balance and debt
    sub [balance], ebx
    sub [debt], ebx

    ; Display the amount that was paid
    lea rcx, [repayment_success]
    mov edx, ebx
    xor eax, eax
    call printf

    ; Check whether the remaining debt has been fully paid
    cmp dword [debt], 0
    jne .menu_loop

    ; Inform the player that all debt has been cleared
    lea rcx, [repayment_cleared]
    xor eax, eax
    call printf
    jmp .menu_loop

.repayment_over_max:
    ; Display the maximum amount the player is allowed to pay
    lea rcx, [repayment_too_high]
    mov edx, ebx
    xor eax, eax
    call printf
    jmp .menu_loop

.invalid_repayment_amount:
    ; Display an error for a zero or negative repayment amount
    lea rcx, [repayment_invalid_amount]
    xor eax, eax
    call printf
    jmp .menu_loop

.cannot_repay:
    ; Inform the player that at least $20 is required to make a payment
    lea rcx, [repayment_unavailable]
    xor eax, eax
    call printf
    jmp .menu_loop

.no_debt:
    ; Inform the player that there is no outstanding debt
    lea rcx, [no_debt_message]
    xor eax, eax
    call printf
    jmp .menu_loop

.cancel_repayment:
    ; Inform the player that the repayment was cancelled
    lea rcx, [repayment_cancelled]
    xor eax, eax
    call printf
    jmp .menu_loop

; --------------------------------------------------
; Exit program
; --------------------------------------------------

.exit:
    ; Save the player's current balance and debt before exiting
    call save_game_state

.exit_message:
    ; Display the exit message
    lea rcx, [exit_message]
    xor eax, eax
    call printf

    ; Return 0 to indicate successful program termination
    xor eax, eax

    ; Restore the stack and preserved register
    add rsp, 32
    pop rbx
    ret

; --------------------------------------------------
; Helpers: Y/N prompt and save state
; --------------------------------------------------

; --------------------------------------------------
; prompt_yn
; Displays a prompt and reads a Yes/No response
;
; Input:
;   RCX = Address of the prompt string
;
; Output:
;   EAX = 1 if Yes
;   EAX = 0 if No
; --------------------------------------------------

prompt_yn:
    ; Preserve RBX and reserve Windows x64 shadow space
    push rbx
    sub rsp, 32

    ; Save the prompt address because RCX is overwritten by function calls
    mov rbx, rcx

.ask:
    ; Display the prompt
    mov rcx, rbx
    xor eax, eax
    call printf

    ; Read a single character from the player
    lea rcx, [replay_scan_format]
    lea rdx, [replay_choice]
    xor eax, eax
    call scanf

    ; Repeat the prompt if scanf did not successfully read a character
    cmp eax, 1
    jne .ask

    ; Check for uppercase or lowercase Y
    mov al, [replay_choice]
    cmp al, 'Y'
    je .yes
    cmp al, 'y'
    je .yes

    ; Check for uppercase or lowercase N
    cmp al, 'N'
    je .no
    cmp al, 'n'
    je .no

    ; Display an error if the response was not Y or N
    lea rcx, [yn_invalid]
    xor eax, eax
    call printf

    ; Discard the rest of the invalid input line
.clear_yn_input:
    call getchar
    cmp eax, -1
    je .no

    ; Stop clearing when the newline is reached
    cmp eax, 10
    jne .clear_yn_input
    jmp .ask

.yes:
    ; Return 1 to indicate a Yes response
    mov eax, 1

    ; Restore the stack and preserved register
    add rsp, 32
    pop rbx
    ret

.no:
    ; Return 0 to indicate a No response
    xor eax, eax

    ; Restore the stack and preserved register
    add rsp, 32
    pop rbx
    ret

; --------------------------------------------------
; save_game_state
; Writes the player's balance and debt to save.dat
; --------------------------------------------------

save_game_state:
    ; Reserve Windows x64 shadow space and maintain stack alignment
    sub rsp, 40

    ; Open the save file in write mode
    ; This creates the file if it does not exist and overwrites its contents
    lea rcx, [save_filename]
    lea rdx, [write_mode]
    call fopen

    ; Skip saving if the file could not be opened
    test rax, rax
    jz .done_save

    ; Store the file pointer for use by fprintf and fclose
    mov [save_file], rax

    ; Write the current balance and debt to the file
    mov rcx, rax
    lea rdx, [save_write_format]
    mov r8d, [balance]
    mov r9d, [debt]
    xor eax, eax
    call fprintf

    ; Close the file after writing the save data
    mov rcx, [save_file]
    call fclose

.done_save:
    ; Restore the stack and return to the caller
    add rsp, 40
    ret
