default rel
global start
extern WriteFile, ReadFile, GetStdHandle, ExitProcess

section .data

list db 8, 3, 5, 2, 6, 1, 9, 0, 7, 4 ; creates 10 bytes, each holding one number
listLen equ $ - list

separator db ", "
separatorLen equ $ - separator

section .bss

sortedlist resq 2 ; reserves 16 bytes for the sorted list. why so much more than 10? idk.

written resq 1 ; i never use this for debugging but whatever

byteTemp resb 1 ; WriteFile wont let me pass a register as a pointer :(

section .text

start:

    sub rsp, 40 ; align stack
    mov rcx, -11
    call GetStdHandle
    mov rbx, rax ; now we have the output handle. yay!

    printList: 
        mov r12, listLen ; the loop wil run for every character in the list
        lea r13, list ; indexing purposes, so i can keep track of the byte im on in the list
        listLoop:
            mov dl, [r13] ; move a byte of the list to store temporarily
            mov [byteTemp], dl
            add byte [byteTemp], 0x30 ; turn the character in the list into a readable ASCII
            
            mov rcx, rbx
            lea rdx, byteTemp
            mov r8, 1 ; we are writing one byte at a time to the terminal to separate them with commas and spaces.
            lea r9, written
            mov qword [rsp+32], 0 ; still dont know what this does but my programs dont work without it
            call WriteFile

            dec r12
            cmp r12b, 0
            je exitProc ; stop the loop if nothing left to read in list. 
                        ; its in the middle so the comma doesnt print after the last item
            inc r13 ; next instance of loop will now read the next byte in the list

            mov rcx, rbx
            lea rdx, separator
            mov r8, separatorLen
            lea r9, written
            mov qword [rsp+32], 0
            call WriteFile
            jmp listLoop
            

    
    exitProc:
        xor ecx, ecx
        call ExitProcess


