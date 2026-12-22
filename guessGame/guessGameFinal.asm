default rel
global start
extern ReadFile, WriteFile, GetStdHandle, ExitProcess

section .data
prompt db "This is a number guessing game. I will choose a random number 0-9, and you have 4 attempts. input 1 to begin", 13, 10
promptLen equ $ - prompt

incorrect db "Incorrect!", 13, 10
incorrectLen equ $ - incorrect

correct db "Correct! Congratulations.", 13, 10
correctLen equ $ - correct

noTries db "You are out of attempts!", 13, 10
noTriesLen equ $ - noTries

try db "Input your guess here: ", 13, 10
tryLen equ $ - try

playAgain db "Would you like to play again? 1 to restart 0 to exit.", 13, 10
playAgainLen equ $ - playAgain

secret db 0, 13, 10
secretLen equ $ - secret

section .bss
written resd 1
inputValue resb 8

section .text
start:
    ; introduces user to game and rules
    sub rsp, 72
    mov ecx, -10
    call GetStdHandle
    mov rbx, rax
    mov ecx, -11
    call GetStdHandle
    mov rsi, rax

    ; initiates the game if the user enters '1'
    mov rcx, rsi
    lea rdx, prompt
    mov r8, promptLen
    lea r9, [written]
    mov qword [rsp+32], 0
    call WriteFile

    mov rcx, rbx
    lea rdx, inputValue
    mov r8d, 8
    lea r9, [written]
    mov qword [rsp+32], 0
    call ReadFile

    mov rcx, inputValue
    cmp byte [rcx], '1'
    je beginGame
    jne exitProc

    
    beginGame:
    ; initialization
        mov r12, 4
        rdtsc 
        ; rdtsc finds CPU clock time and writes to edx and eax, with ecx being the top 32 bits of the number and eax being the bottom 32.
        mov edx, 0 
        ; DIV takes both edx and eax and divides it by the divisor i give it, in this case 10. to prevent unnecessary crashes and lag,
        ; i have overwritten the edx that the CPU filled with its active time with zeroes because I only need the bottom bits. Normally, edx and eax would be combined into one big value.
        mov ecx, 10
        div ecx
        mov r15d, edx
        
        ; asks the user for their guess
        mov rcx, rsi
        lea rdx, try
        mov r8d, tryLen
        lea r9, [written]
        mov qword [rsp+32], 0
        call WriteFile


    tryIteration:
        ; takes the user's guess input
        mov rcx, rbx
        lea rdx, inputValue
        mov r8d, 8
        lea r9, [written]
        mov qword [rsp+32], 0
        call ReadFile


    answerComp: ; all of this stuff is in 32-bit registers, make sure both sides of every operand are equal-bit.
        ; converts ASCII to hex equivalent and compares the user's input value with the secret.
        mov ecx, 0x30
        movzx r8d, byte [inputValue]
        sub r8d, ecx
        cmp r15d, r8d
        ; if the guess matches computer's secret, moves to right answer function
        je rightA
        jne wrongA
        
        %if 0
; ###################TEMP CODE FOR DEBUG BEGIN####################################
            ; this converts the CPU's secret (in a different variable to preserve original secret) into readable ASCII output, 
            ; copies the CPU's secret into the variable secret (because registers have no address), then prints that secret with WriteFile.
            
            mov r13d, r15d
            add r13b, 0x30
            mov [secret], r13b

            mov rcx, rsi
            lea rdx, [secret]
            mov r8d, 8
            lea r9, [written]
            mov qword [rsp+32], 0
            call WriteFile
; #######################TEMP CODE FOR DEBUG END################################
        %endif

    
    anotherTry:
        ; this function accepts another input from the user
        mov rcx, rsi
        lea rdx, [noTries]
        mov r8d, noTriesLen
        lea r9, [written]
        mov qword [rsp+32], 0
        call WriteFile
        jmp again

    
    rightA:
        ; congratulates the user and asks if they want to play again
        mov rcx, rsi
        lea rdx, [correct]
        mov r8d, correctLen
        lea r9, [written]
        mov qword [rsp+32], 0
        call WriteFile
        jmp again


    wrongA:
            ; if guess is wrong, decrease available tries and reprompt
            mov rcx, rsi
            lea rdx, [incorrect]
            mov r8d, incorrectLen
            lea r9, [written]
            mov qword [rsp+32], 0
            call WriteFile
            dec r12
            jnz tryIteration
            jmp anotherTry

    
    again:    
        ; this code will query the user whether they want to play again or not.
        mov rcx, rsi 
        lea rdx, [playAgain]
        mov r8d, playAgainLen
        lea r9, [written]
        mov qword [rsp+32], 0
        call WriteFile

        mov rcx, rbx
        lea rdx, inputValue
        mov r8d, 8
        lea r9, [written]
        mov qword [rsp+32], 0
        call ReadFile

        mov rcx, inputValue
        cmp byte [rcx], '1'
        je beginGame
        jne exitProc
    
    exitProc:
        xor ecx, ecx
        call ExitProcess
