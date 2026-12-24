default rel
global start
extern WriteFile, ReadFile, ExitProcess, GetStdHandle, GetConsoleMode, SetConsoleMode


section .data

clearScreen db 27, "[2J", 27, "[H"
clearScreenLen equ $ - clearScreen

intro db "Welcome to blackjack! enter 1 to begin.", 13, 10
introLen equ $ - intro

choicePrompt db 13, 10, 27, "[1;36m", "any to hit,", 13, 10, "0 to stand", 27, "[0m", 13, 10
choicePromptLen equ $ - choicePrompt

splitPrompt db 27, "[1;36m", "3 to split", 27, "[0m", 13, 10
splitPromptLen equ $ - splitPrompt

dealerHandString db 27, "[35m", "Dealer's hand:", 27, "[0m", 13, 10
dealerHandStringLen equ $ - dealerHandString

dealerValueString db 13, 10, 27, "[35m", "Dealer's card value:", 27, "[0m", 13, 10
dealerValueStringLen equ $ - dealerValueString

dealerVictoryMsg: db 13, 10, 27, "[35m", "Dealer Wins!", 27, "[0m", 13, 10
dealerVictoryMsgLen equ $ - dealerVictoryMsg

playerVictoryMsg: db 13, 10, 27, "[33m", "Player Wins!", 27, "[0m", 13, 10
playerVictoryMsgLen equ $ - playerVictoryMsg

playerHandString db 13, 10, 27, "[33m", "Player's hand:", 27, "[0m", 13, 10
playerHandStringLen equ $ - playerHandString

playerValueString db 13, 10, 27, "[33m", "Player's card value:", 27, "[0m", 13, 10
playerValueStringLen equ $ - playerValueString

againPrompt db "Would you like to play again? 1 for yes, 0 for no", 13, 10
againPromptLen equ $ - againPrompt


loopFlag dq 2

finaleStop dq 1

isFirstPass dq 1


section .bss

rngState resq 1

resetStart:

gameEnded resb 8

consoleMode resd 1

winner resq 1

roundNum resb 8

dealerHand resq 8
dealerCardValue resb 8
dealerPublicHandValue resb 8
dealerPublicCardValue resb 8
dealerCardCount resb 8
dealerAces resb 8
dealerHandAvA resb 8

written resb 8
userInput resb 8
numOut resb 8

playerCardValue resb 8
playerHand resq 8
playerCardCount resb 8
playerHandAvA resb 8
playerAces resb 8


resetEnd:

section .text


start:
	sub rsp, 72
	call seedRng
	
	; gets addresses for input and output handles,
	; then stores them to non-volatile registers
	mov ecx, -11
	call GetStdHandle
	mov rbx, rax
	
	mov ecx, -10
	call GetStdHandle
	mov rbp, rax

	mov rcx, rbx
	lea rdx, consoleMode
	call GetConsoleMode ; gets current console consoleMode

	mov edx, [consoleMode]
	mov rcx, rbx
	or edx, 0x0004
	call SetConsoleMode ; Enable ENABLE_VIRTUAL_TERMINAL_PROCESSING (for escape characters)

	call clearTerminal
	
	; prompts the user whether they want to begin the game
	lea rdx, intro
	mov r8d, introLen
	call print

	mov rcx, rbp
	lea rdx, userInput
	mov r8d, 8
	lea r9, written
	mov qword [rsp+32], 0
	call ReadFile

	; checks if the user wants to start the game
	movzx rcx, byte [userInput]
	cmp rcx, '1'
	je beginGame
	jne exitProc

	beginGame:
		lea rcx, dealerHand ; loads address of hands into a separate variable for manipulation
		lea rdx, playerHand
		mov [dealerHandAvA], rcx
		mov [playerHandAvA], rdx

		mov byte [loopFlag], 2
		call dealerHandGen
		mov byte [loopFlag], 2 ; generates 2 cards for each player at the beginning
		call playerHandGen
		jmp playerChoice

	playerStand:
		mov [finaleStop], 0
		mov [gameEnded], 1
		standCheck:
			cmp byte [dealerCardValue], 17 ; if the player chooses to stand, dealer will keep drawing
			jl dealerFinale			  ; until he hits 17 or over
			mov [finaleStop], 1
			jge endGame

	dealerFinale:
		inc byte [loopFlag]
		call dealerHandGen
		jmp standCheck
	
	playerHit:
		inc byte [loopFlag] ; if player did not bust, continue normally
		call playerHandGen

	playerChoice:
		call clearTerminal
		inc [roundNum]
		 
		call displayDealerHiddenHand ; displays one of the dealer's cards and their own hand before

		lea rdx, playerHandString
		mov r8d, playerHandStringLen
		call print

		lea rsi, playerValueString
		mov r14, playerValueStringLen
		mov r12, [playerCardValue]
		lea r13, playerHand
		call displayHand
		
		prompt:			  ; asking whether they want to hit or stand
			lea rdx, choicePrompt
			mov r8d, choicePromptLen
			call print

			mov rcx, rbp
			lea rdx, userInput
			mov r8d, 8
			lea r9, written
			mov qword [rsp+32], 0
			call ReadFile

			; checks user choice
			movzx rcx, byte [userInput]
			cmp rcx, '0'
			jne playerHit
			je playerStand	
	endGame:
		call clearTerminal

		mov byte [gameEnded], 1 ; sets gameEnded to 1 so that the dealer's entire deck is displayed

		lea rcx, playerCardValue ; checks whether the player busted
		lea rdx, playerAces
		lea r8, dealerWin
		call bustAndAceCheck
		
		lea rcx, dealerCardValue ; checks whether dealer busted
		lea rdx, dealerAces
		lea r8, playerWin
		call bustAndAceCheck

		mov rcx, 21
		mov rdx, 21
				
		sub rcx, [dealerCardValue] ; find how close each player is to 21
		sub rdx, [playerCardValue]

		cmp rcx, rdx ; compares each player's proximity to 21
		jle dealerWin ; if dealer is closer to 21 or there is a tie, dealer wins. house rules lolz!
		jg playerWin ; if dealer is farther from 21 than player, player wins.

	playerWin:
		mov byte [gameEnded], 1
		mov byte [winner], 1	

		call clearTerminal

		lea rdx, dealerHandString
		mov r8d, dealerHandStringLen
		call print

		lea rsi, dealerValueString
		mov r14, dealerValueStringLen
		mov r12, [dealerCardValue]
		lea r13, dealerHand
		call displayHand

		lea rdx, playerHandString
		mov r8d, playerHandStringLen
		call print

		lea rsi, playerValueString
		mov r14, playerValueStringLen
		mov r12, [playerCardValue]
		lea r13, playerHand
		call displayHand
		jmp playerWinPrint
	
	dealerWin:
		mov byte [gameEnded], 1
		mov byte [winner], 0

		call clearTerminal

		lea rdx, dealerHandString
		mov r8d, dealerHandStringLen
		call print

		lea rsi, dealerValueString
		mov r14, dealerValueStringLen
		mov r12, [dealerCardValue]
		lea r13, dealerHand
		call displayHand

		lea rdx, playerHandString
		mov r8d, playerHandStringLen
		call print

		lea rsi, playerValueString
		mov r14, playerValueStringLen
		mov r12, [playerCardValue]
		lea r13, playerHand
		call displayHand

		jmp dealerWinPrint

	displayHand:
		; USAGE:
		; rsi: valueString (addr)
		; r12: cardValue (value)
		; r13: userHand (addr)
		; r14: valueStringLen (value)
		
		sub rsp, 40

		mov rdx, r13
		mov r8d, 33
		call print
		
		mov rdx, rsi
		mov r8d, r14d
		call print

		call outputHandler ; loads the value I want to turn into ASCII and sends it to the outputHandler
		valueOutput:
			lea rdx, numOut
			mov r8, 2
			call print
			add rsp, 40
			ret
		
	displayDealerHiddenHand:
		sub rsp, 40
		lea rdx, [dealerHandString] 
		mov r8, dealerHandStringLen
		call print ; this is just a string announcing what's below is the dealer's hand

		mov rcx, [dealerHand]
		bswap rcx
		shr rcx, 24 ; shifts the register left 4 bytes for aligning
		mov ch, 0x3F ; clears all of the cards I want hidden 
						; and replaces the second card with question marks
		mov cl, 0x3F
		bswap rcx ; move bytes into previous order because I want
					; the question marks to be after the revealed card

		mov [dealerPublicHandValue], rcx ; move swapped bytes back into dealerHand to output

		lea rdx, [dealerPublicHandValue+3]
		mov r8, 5	; a card is 2 bytes: 1 byte for the suit and
					; 1 for the rank, but we also want a space between
					; which takes a byte
					; so we read 3 bytes for one card.
					; the two ASCII question marks take another 2 bytes.
		call print
		
		dealerValueHidden:
			lea rdx, dealerValueString
			mov r8, dealerValueStringLen
			call print

			movzx r12, word [dealerPublicCardValue]
			call outputHandler ; loads the value I want to turn into ASCII and sends it to the outputHandler
			dealerHiddenValueOutput:
				lea rdx, numOut
				mov r8, 2
				call print
				add rsp, 40
				ret

	winnerCheck:
		cmp byte [winner], 1
		je playerWinPrint
		jne dealerWinPrint
	
	dealerWinPrint:
		lea rdx, dealerVictoryMsg
		mov r8, dealerVictoryMsgLen 
		call print
		jmp playAgainPrompt

	playerWinPrint:
		lea rdx, playerVictoryMsg
		mov r8, playerVictoryMsgLen 
		call print
		jmp playAgainPrompt

	exitProc:
		xor ecx, ecx
		call ExitProcess
	
	print:
		sub rsp, 40
		mov rcx, rbx
		lea r9, written
		mov qword [rsp+32], 0
		call WriteFile
		add rsp, 40
		ret

	outputHandler: ; turns machine numbers back to ASCII
		mov r15, 10 ; our divisor
		again1: ; yes I am the king of naming conventions
			mov rcx, 0
			mov rdx, 0
			mov rax, r12
			div r15 ; userInput (handled) / 10, quotient is stored in rdx and remainder is stored in rax
			add dl, 0x30 ; add the ASCII offset to the quotient and remainder so its human-readable
			add al, 0x30
			mov rcx, rax
			mov ch, dl ; handled remainder goes in the first byte of rcx and quotient goes in the second byte
			mov [numOut], rcx
			ret

	loadPubDealerVal:
		mov r8, [r11]
		mov [dealerPublicCardValue], r8
		dec [isFirstPass]
		jmp afterThat

	playAgainPrompt:
		; prompts the user whether they want to begin the game
		lea rdx, againPrompt
		mov r8d, againPromptLen
		call print

		mov rcx, rbp
		lea rdx, userInput
		mov r8d, 8
		lea r9, written
		mov qword [rsp+32], 0
		call ReadFile

		; checks if the user wants to start the game
		movzx rcx, byte [userInput]
		cmp rcx, '1'
		je gameRestart
		jne exitProc

		gameRestart:
			mov [isFirstPass], 1
			mov byte [loopFlag], 2
			mov qword [winner], 0 ; resets all variables
			lea rdi, resetStart
			mov rcx, resetEnd - resetStart
			mov al, 0
			rep stosb ; clears entirety of .bss so that its ready for a new game
			jmp beginGame	
	
	clearTerminal:
		sub rsp, 40
		lea rdx, clearScreen ; clears the screen on finale to clean up UI
		mov r8, clearScreenLen
		call print
		add rsp, 40
		ret

	; initially both loop flags are set to 2 because 2 cards are generated per entity at the start of the game.

	cardGenerator:
		add [rcx], 1 ; increment caller's cardCount by 1
		dec byte [loopFlag]

		call rand13
		lea r15d, [rax+2]

		cmp r15, 10 ; if the random number is between 11-14, it generates a high card
		jge spawnHighCard
		jl spawnNormalCard

		spawnHighCard: ; equal chance of spawning one of the four high cards

			cmp r15, 10
			je ten

			cmp r15, 11
			je king

			cmp r15, 12
			je queen

			cmp r15, 13
			je jack

			cmp r15, 14
			je ace
			
			ten:
				mov byte [rdi], 0x54
				add byte [r11], 10
				jmp spawnShape

			king:
				mov byte [rdi], 0x4B ; king ; moves cards into the address of either user or dealer.
				add byte [r11], 10
				jmp spawnShape

			queen:
				mov byte [rdi], 0x51 ; queen
				add byte [r11], 10
				jmp spawnShape

			jack:
				mov byte [rdi], 0x4A ; jack
				add byte [r11], 10
				jmp spawnShape

			ace:
				mov byte [rdi], 0x41 ; ace
				cmp byte [r11], 10 ; check whether player's hand is greater than 10.
				jg aceLowRoll
				add byte [r11], 11 			   ; if player's hand is below 11, 
											   ; ace spawns with a value of 11.
				inc byte [r12] ; update user ace count (so the game knows how many 11 aces each player has)
				jmp spawnShape				   
				
				aceLowRoll:					   ; the ace will spawn as a 1 to 
					add byte [r11], 1  		   ; prevent the player from busting.
					jmp spawnShape

		spawnNormalCard:
			add byte [r11], r15b ; makes a card valued 2-9 if no high card spawns
			mov r9, r15
			add r9, 0x30 ; converts the numbers into ASCII characters ready to be outputted
			mov byte [rdi], r9b
		
		spawnShape:
			call rand13
			lea r15d, [rax+2]
			
			mov rax, [rdi]
			add rdi, 1 ; writes the suits into a separate byte so that the suits and numbers stay separate

			cmp r15, 4
			jle hearts

			cmp r15, 7
			jle diamonds

			cmp r15, 10
			jle clubs

			cmp r15, 14
			jle spades
		
			hearts:
			mov byte [rdi], 0x68
			jmp next

			diamonds:
			mov byte [rdi], 0x64
			jmp next

			clubs:
			mov byte [rdi], 0x63
			jmp next

			spades:
			mov byte [rdi], 0x73
		
		next:
			cmp [isFirstPass], 1 ; if it is the first time this function runs, load the dealer's
			je loadPubDealerVal ; first card value into dealerPublicCardValue
			afterThat:
				add rdi, 1 ; moves pointer to the next empty space, preparing to write
				mov [rdi], 0x20 ; adds an ASCII space between each card for readability
				add rdi, 1 ; moves pointer to next space available
				mov [r10], rdi ; writes the new, shifted pointer address into handAvA so it doesnt reset and overwrite the shifts

				cmp byte [loopFlag], 0 ; if the loop isn't at 0, it will generate as many cards as the value of the variable
				jg cardGenerator	   ; this lets me send a number into the variable and get as many cards as I need for each entity

				lea rcx, playerCardValue
				lea rdx, playerAces
				lea r8, dealerWin
				call bustAndAceCheck

				ret

	bustAndAceCheck: ; this function is called to determine whether the player busts
					 ; It checks whether they have '11' aces and turns them into low roll aces
		cmp byte [rcx], 21 ; if player did not bust, return.
			jle end
		cmp byte [rdx], 0 ; keep turning available aces into 1s if the user would still bust.
		jg aceDec
		jle bustDecision
		bustDecision:
			add rsp, 8
			jmp r8
		aceDec:
			dec byte [rdx]
			sub byte [rcx], 10
			jg bustAndAceCheck 
		end:
			ret

	seedRng:
		rdtsc
		shl rdx, 32
		or rax, rdx
		or rax, 1
		mov [rngState], rax
		ret

	rand13:                      ; returns eax = 0..12, clobbers rax, rdx, r8
		mov rax, [rngState] ; dont ask me how this works i have no clue
		mov rdx, rax		; but its called xorshift64
		shl rdx, 13
		xor rax, rdx
		mov rdx, rax
		shr rdx, 7
		xor rax, rdx
		mov rdx, rax
		shl rdx, 17
		xor rax, rdx
		mov [rngState], rax
		shr rax, 32
		xor edx, edx
		mov r8d, 13
		div r8d
		mov eax, edx
		ret

	dealerHandGen:
		sub rsp, 40
		mov rdi, [dealerHandAvA]
		lea r12, dealerAces
		lea r11, dealerCardValue ; instructs the generator to put output into dealer hand and card value
		lea r10, dealerHandAvA
		lea rcx, dealerCardCount
		call cardGenerator
		add rsp, 40
		ret

	playerHandGen:
		sub rsp, 40
		mov rdi, [playerHandAvA] ; move playerHand's address into rdi
		lea r12, playerAces
		lea r11, playerCardValue
		lea r10, playerHandAvA ; move playerHandAvA's address into rdi
		lea rcx, playerCardCount
		call cardGenerator
		add rsp, 40
		ret
