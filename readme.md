Alex B. Cosgrove
UAF Fall 2026 CS 301 Project

This repository contains the files for a casino game collection written in NASM assembly. The game collection currently holds five games, four of which are standard casino games: blackjack, horse racing, roulette, slots. The final game is non-standard for casino and is the higher or lower card game. The executable file will run the game, but if you choose to compile the files for yourself, you will need a linker.

When you launch the game, you will be greeted with a main menu. Here it will show you all the options that the game has, as well as displaying your current balance and any outstanding debt that you may accumulate. When you first begin, your balance will be set to $10000. When wagering in all the games, it is required that you choose a multiple of $10 within the range each game provides. Thus you need at least $10 dollars in your balance to start a game. If you run out of money, see option 6 from the main menu.  After each of the main games are run, they will ask you if you wish to replay them. The options on the main menu are as follows:

1. Blackjack

    Runs a standard game of blackjack. Your objective is to get your total card value in the hand as close to 21 as possible without going over. Aces are treated as having the value of 11 when it will not bust, and 1 in other cases. Face cards have a value of 10, while the rest of the cards have the value shown on them. 
    
    When you begin, you will be asked for a wager before starting.
    If you have a pair, you will be prompted to split if you have enough money to place the same value bet on a second hand, which will then let you play two hands in the same run. There is no option to double down in this implementation. Once your hand is dealt, it will give you the option to hit (take a card) or stand (stick with current hand). The dealer, who at the beginning has only one visible card, will play once the player chooses to stand. The dealer must stand if their hand has a value of 17 or higher. 

    Payouts: 
        - Standard win will 2x the bet you put in.
        - A true blackjack (21 on initial deal) will return 2.5x your bet value.
        - A push (tie) will give your bet back.

2. Higher or Lower

    Runs a game of higher or lower. When you choose this option, you will first input your wager. It will then show you a card. You objective is to guess whether the next card dealt will have a higher, lower or equal value. Aces are considered the lowest card, followed by the number cards in order, Jack, Queen, and King. If correct, you will be given the option to either cash out, or continue playing. If you choose to continue playing and get an answer wrong, your winning from be before will be forfeit.

    Payouts:
        Runs on an exponential growth, meaning that for every card guessed correctly, the amount won per card will increasingly grow. In this case, for every card right, your value from the previous card (or bet amount if it was the first card) will be multiplied by 1.2.

3. Horse Race

    Runs a game of horse racing. When you choose this option, it will display five horses numbered 1-5, with the odds that they win on the right in a percentage. First you must input which horse you are choosing to bet on, and then input your wager. It will then tell you which horse won the race, and if your guess was correct or not, displaying your payout if you were correct.

    Payouts:
        The payouts for this game are dependent on the odds that were presented.
            - 45% will return 2x the bet amount.
            - 25% will return 3x the bet amount.
            - 15% will return 5x the bet amount.
            - 10% will return 8x the bet amount.
            - 5% will return 16x the bet amount.

4. Roulette
    
    Runs a standard game of roulette. When started, you will be presented with every type of bet option available. Once you choose your bet option, it will then get your wager, unless you choose straight bet which will ask for the number you are choosing first. In this implementation, you are not allowed to make multiple bets. Once you placed your bet, it will then display what the wheel landed on, whether your bet matched, and then your payout if applicable.

    Payouts:
        - For correct red, black, even, odd, high, and low bets, it will return 2x your bet amount.
        - For correct dozen bets, it will return 3x your bet amount.
        - For a straight number bet, it will return 36x your bet amount.

5. Slots

    Runs a standard game of slots. This slot machine has 3 reels. When started, it will immediately ask for your wager, then once it is input, the game will do the spin for the machine. For this game, getting two of anything other than two 7s is considered a push (will return the bet you placed). Any three of a kind, three 7s or two 7s is considered a win.

    Payouts:
        - Two 7's returns 2x the bet amount.
        - Three of a kind (excluding 7's) returns 3x the bet amount.
        - Three 7's will return 6x the bet amount.

6. Take out a loan.

    When you are below $10, you will be required to take out a loan by choosing this option. Doing so will give you $5000, as well as add $5000 to your outstanding debt total. See option 7 for how to pay off outstanding debt. You will not be able to take out another loan until your balance once again reaches below $10.

7. Pay off debt.

    When you have an outstanding debt, and have over 10, you will be able to pay off your debt. When you choose this option, it will tell you the max payment you can make while still keeping $10 to keep playing.

8. New Game

    If you are wanting to start the game over, this option will replace your save file with a new game. Since this will remove your previous saves progress, there is a two step prompt process to start a new game.

9. Exit

    This option will exit the game. When it exits this way, it will save the progress you made into the save.dat file, or create one if there it is the first time.
