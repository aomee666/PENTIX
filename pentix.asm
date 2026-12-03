[org 0x7c00]
[bits 16]
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7c00
    mov [boot_drive], dl
    mov si, dap
    mov ah, 0x42
    mov dl, [boot_drive]
    int 0x13
    jc hang
    jmp 0:0x7e00
hang:
    mov si, errmsg
    call print_boot
    cli
    hlt
    jmp hang
print_boot:
    lodsb
    or al, al
    jz .d
    mov ah, 0x0e
    int 0x10
    jmp print_boot
.d: ret
boot_drive db 0
errmsg db 'YOUR DISK POOPY', 13, 10, 0
dap:
    db 0x10, 0
    dw 30
    dw 0x7e00, 0
    dq 1
times 510-($-$$) db 0
dw 0xAA55
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7c00
    mov ax, 3
    int 0x10
    mov si, boot
    call print
main:
    mov si, prompt
    call print
    call readline
    cmp word [buf], 'as'
    jne .n1
    cmp word [buf+2], 'mf'
    jne .n1
    cmp word [buf+4], 'et'
    jne .n1
    cmp word [buf+6], 'ch'
    jne .n1
    call do_asmfetch
    jmp main
.n1:
    cmp word [buf], 'ls'
    jne .n2
    call ls
    jmp main
.n2:
    cmp word [buf], 'ca'
    jne .n3
    cmp byte [buf+2], 't'
    jne .n3
    mov si, buf+4
    call cat
    jmp main
.n3:
    cmp word [buf], 'ec'
    jne .n4
    cmp word [buf+2], 'ho'
    jne .n4
    mov si, buf+5
    call echo
    jmp main
.n4:
    cmp word [buf], 'ed'
    jne .n4b
    cmp word [buf+2], 'it'
    jne .n4b
    mov si, buf+5
    call do_edit
    jmp main
.n4b:
    cmp word [buf], 'mk'
    jne .n4c
    mov si, buf+7
    call do_mkfile
    jmp main
.n4c:
    cmp word [buf], 'de'
    jne .n_asm
    cmp word [buf+2], 'll'
    jne .n4d
    call do_dell
    jmp main
.n4d:
    cmp byte [buf+2], 'l'
    jne .n_asm
    cmp byte [buf+3], 0
    je .del_go
    cmp byte [buf+3], ' '
    jne .n_asm
.del_go:
    mov si, buf+4
    call do_del
    jmp main
.n_asm:
    cmp word [buf], 'as'
    jne .n_run
    cmp byte [buf+2], 'm'
    jne .n_run
    mov si, buf+4
    call do_asm
    jmp main
.n_run:
    cmp word [buf], 'ru'
    jne .n5
    cmp byte [buf+2], 'n'
    jne .n5
    mov si, buf+4
    call do_run
    jmp main
.n5:
    cmp word [buf], 'he'
    jne bad
    cmp word [buf+2], 'lp'
    jne bad
    mov si, helpmsg
    call print
    jmp main
bad:
    mov si, badmsg
    call print
    jmp main
print:
    lodsb
    or al, al
    jz .d
    mov ah, 0x0e
    int 0x10
    jmp print
.d: ret
nl:
    mov si, crlf
    call print
    ret
readline:
    xor cx, cx
    mov di, buf
.l: mov ah, 0
    int 0x16
    cmp al, 13
    je .d
    cmp al, 8
    je .b
    cmp cx, 60
    jae .l
    stosb
    inc cx
    mov ah, 0x0e
    int 0x10
    jmp .l
.b: cmp cx, 0
    je .l
    dec di
    dec cx
    mov ah, 0x0e
    mov al, 8
    int 0x10
    mov al, ' '
    int 0x10
    mov al, 8
    int 0x10
    jmp .l
.d: mov byte [di], 0
    call nl
    ret
readsec:
    push ax
    push si
    mov [dap2_lba], ax
    mov [dap2_buf], bx
    mov si, dap2
    mov ah, 0x42
    mov dl, [boot_drive]
    int 0x13
    pop si
    pop ax
    ret
writesec:
    push ax
    push si
    mov [dap2_lba], ax
    mov [dap2_buf], bx
    mov si, dap2
    mov ah, 0x43
    mov al, 0
    mov dl, [boot_drive]
    int 0x13
    pop si
    pop ax
    ret
dap2:
    db 0x10, 0
    dw 1
dap2_buf: dw 0, 0
dap2_lba: dq 0
find:
    mov ax, 20
    mov bx, 0xC000
    call readsec
    xor bx, bx
.l: cmp bx, 512
    jae .nf
    mov di, 0xC000
    add di, bx
    cmp byte [di], 0
    je .nf
    push si
    push di
    mov cx, 11
.c: mov al, [si]
    or al, al
    jz .p
    cmp al, 'a'
    jb .k
    cmp al, 'z'
    ja .k
    sub al, 32
.k: cmp al, [di]
    jne .n
    inc si
    inc di
    loop .c
    jmp .y
.p: cmp byte [di], ' '
    jne .n
    inc di
    loop .p
    jmp .y
.n: pop di
    pop si
    add bx, 32
    jmp .l
.y: pop di
    pop si
    stc
    ret
.nf: clc
    ret
ls:
    mov ax, 20
    mov bx, 0xC000
    call readsec
    xor bx, bx
.l: cmp bx, 512
    jae .d
    mov si, 0xC000
    add si, bx
    cmp byte [si], 0
    je .d
    mov cx, 11
.p: lodsb
    cmp al, ' '
    je .s
    mov ah, 0x0e
    int 0x10
.s: loop .p
    call nl
    add bx, 32
    jmp .l
.d: ret
cat:
    call find
    jnc .nf
    mov di, 0xC000
    add di, bx
    mov ax, [di+11]
    mov cx, [di+13]
    mov bx, 0xD000
    call readsec
    xor bx, bx
.p: cmp bx, cx
    jae .d
    mov di, 0xD000
    add di, bx
    mov al, [di]
    mov ah, 0x0e
    int 0x10
    inc bx
    jmp .p
.d: call nl
    ret
.nf: mov si, nomsg
    call print
    ret
echo:
    call find
    jnc .nf
    mov si, buf+5
.l: lodsb
    cmp al, ' '
    je .g
    or al, al
    jz .bad
    jmp .l
.g: mov di, 0xD000
    xor cx, cx
.c: lodsb
    or al, al
    jz .w
    stosb
    inc cx
    jmp .c
.w: pop bx
    mov di, 0xC000
    add di, bx
    mov [di+13], cx
    mov ax, [di+11]
    mov bx, 0xD000
    call writesec
    mov ax, 20
    mov bx, 0xC000
    call writesec
    mov si, savmsg
    call print
    ret
.nf: mov si, nomsg
    call print
    ret
.bad: mov si, badmsg
    call print
    ret
do_asmfetch:
    mov si, fetch_art
    call print
    ret
do_mkfile:
    call mk_skip
    mov [edit_name], si
    call find
    jc .exists
    mov ax, 20
    mov bx, 0xC000
    call readsec
    xor bx, bx
.findslot:
    cmp bx, 512
    jae .full
    mov di, 0xC000
    add di, bx
    cmp byte [di], 0
    je .makeslot
    add bx, 32
    jmp .findslot
.makeslot:
    mov [edit_entry], bx
    mov di, 0xC000
    add di, bx
    mov cx, 32
    xor al, al
.clr: mov [di], al
    inc di
    loop .clr
    mov di, 0xC000
    add di, bx
    mov si, [edit_name]
    mov cx, 11
.nm: lodsb
    or al, al
    jz .pad
    cmp al, 'a'
    jb .put
    cmp al, 'z'
    ja .put
    sub al, 32
.put: mov [di], al
    inc di
    loop .nm
    jmp .setlba
.pad: mov al, ' '
    mov [di], al
    inc di
    loop .pad
.setlba:
    mov ax, bx
    shr ax, 5
    add ax, 30
    mov [edit_lba], ax
    mov di, 0xC000
    add di, bx
    mov [di+11], ax
    mov word [di+13], 0
    mov bx, 0xD000
    mov cx, 256
    xor ax, ax
    mov di, bx
    rep stosw
    mov ax, [edit_lba]
    mov bx, 0xD000
    call writesec
    mov ax, 20
    mov bx, 0xC000
    call writesec
    mov si, mk_ok
    call print
    ret
.exists:
    mov si, mk_exists
    call print
    ret
.full:
    mov si, nomsg
    call print
    ret
mk_skip:
    lodsb
    cmp al, ' '
    je mk_skip
    dec si
    ret
do_edit:
    call mk_skip
    mov [edit_name], si
    call find
    jc .found
    mov ax, 20
    mov bx, 0xC000
    call readsec
    xor bx, bx
.findslot:
    cmp bx, 512
    jae .full
    mov di, 0xC000
    add di, bx
    cmp byte [di], 0
    je .makeslot
    add bx, 32
    jmp .findslot
.makeslot:
    mov [edit_entry], bx
    mov di, 0xC000
    add di, bx
    mov cx, 32
    xor al, al
.clr: mov [di], al
    inc di
    loop .clr
    mov di, 0xC000
    add di, bx
    mov si, [edit_name]
    mov cx, 11
.nm: lodsb
    or al, al
    jz .pad
    cmp al, 'a'
    jb .put
    cmp al, 'z'
    ja .put
    sub al, 32
.put: mov [di], al
    inc di
    loop .nm
    jmp .setlba
.pad: mov al, ' '
    mov [di], al
    inc di
    loop .pad
.setlba:
    mov ax, bx
    shr ax, 5
    add ax, 30
    mov di, 0xC000
    add di, bx
    mov [di+11], ax
    mov word [di+13], 0
    mov [edit_lba], ax
    mov word [edit_len], 0
    mov di, 0xD000
    mov cx, 512
    xor al, al
    rep stosb
    jmp .start
.found:
    mov [edit_entry], bx
    mov di, 0xC000
    add di, bx
    mov ax, [di+11]
    mov [edit_lba], ax
    mov cx, [di+13]
    mov [edit_len], cx
    mov bx, 0xD000
    call readsec
    mov di, 0xD000
    add di, cx
    mov byte [di], 0
.start:
    mov ax, 3
    int 0x10
    call edit_draw
.edit_loop:
    mov ah, 0
    int 0x16
    cmp al, 27
    je .quit
    cmp al, 19
    je .save
    cmp al, 8
    je .back
    cmp al, 13
    je .enter
    cmp word [edit_len], 500
    jae .edit_loop
    mov di, 0xD000
    add di, [edit_len]
    mov [di], al
    inc word [edit_len]
    mov byte [di+1], 0
    call edit_draw
    jmp .edit_loop
.back:
    cmp word [edit_len], 0
    je .edit_loop
    dec word [edit_len]
    mov di, 0xD000
    add di, [edit_len]
    mov byte [di], 0
    call edit_draw
    jmp .edit_loop
.enter:
    cmp word [edit_len], 498
    jae .edit_loop
    mov di, 0xD000
    add di, [edit_len]
    mov byte [di], 13
    mov byte [di+1], 10
    add word [edit_len], 2
    mov byte [di+2], 0
    call edit_draw
    jmp .edit_loop
.save:
    mov ax, [edit_lba]
    mov bx, 0xD000
    call writesec
    mov ax, 20
    mov bx, 0xC000
    call readsec
    mov bx, [edit_entry]
    mov di, 0xC000
    add di, bx
    mov ax, [edit_len]
    mov [di+13], ax
    mov ax, 20
    mov bx, 0xC000
    call writesec
    mov ax, 3
    int 0x10
    mov si, edit_saved
    call print
    mov ah, 0
    int 0x16
    mov ax, 3
    int 0x10
    ret
.quit:
    mov ax, 3
    int 0x10
    mov si, edit_nosave
    call print
    ret
.full:
    mov si, nomsg
    call print
    ret
edit_draw:
    mov ax, 3
    int 0x10
    mov si, edit_help
    call print
    mov si, edit_line
    call print
    mov cx, [edit_len]
    xor bx, bx
.p: cmp bx, cx
    jae .d
    mov di, 0xD000
    add di, bx
    mov al, [di]
    mov ah, 0x0e
    int 0x10
    inc bx
    jmp .p
.d: ret
prompt db 'larp2> ', 0
crlf db 13, 10, 0
boot db 'PENTIX', 13, 10, 0
badmsg db 'try help', 13, 10, 0
helpmsg db 'ls cat echo edit mkfile del dell asm run V2', 13, 10, 0
nomsg db 'no file', 13, 10, 0
savmsg db 'saved.', 13, 10, 0
mk_ok db 'created.', 13, 10, 0
mk_exists db 'exists.', 13, 10, 0
buf times 64 db 0
edit_name dw 0
edit_entry dw 0
edit_lba dw 0
edit_len dw 0
edit_help db 'CTRL+S=SAVE ESC=QUIT', 13, 10, 0
edit_line db '----------------', 13, 10, 0
edit_saved db 'SAVED. Press key', 13, 10, 0
edit_nosave db 'NOT SAVED.', 13, 10, 0
fetch_art db '  _____  _____ _   _', 13, 10
 db ' |  __ \|  ___| \ | |', 13, 10
 db ' | |__) | |__ |  \| |', 13, 10
 db ' |  ___/|  __|| . ` |', 13, 10
 db ' | |    | |___| |\  |', 13, 10
 db ' |_|    |_____|_| \_|', 13, 10
 db ' ', 13, 10
 db ' OS: PENTIX 16-bit', 13, 10
 db ' SHELL: larp2>', 13, 10
 db ' CMDS: ls cat echo', 13, 10
 db ' edit mkfile asmfetch help asm run', 13, 10, 0


do_del:
    call find
    jnc .nf
    mov di, 0xC000
    add di, bx
    mov byte [di], 0
    mov ax, 20
    mov bx, 0xC000
    call writesec
    mov si, delokmsg
    call print
    jmp main
.nf:
    mov si, nomsg
    call print
    jmp main
delokmsg db 'deleted.', 13, 10, 0, 0
do_dell:
    mov si, dellmsg
    call print
    cli
.hang:
    hlt
    jmp .hang
dellmsg db 'DELL:throws', 13, 10, 0


do_asm:
    call mk_skip
    mov [edit_name], si
    call find
    jnc .nf
    mov di, 0xC000
    add di, bx
    mov [edit_entry], bx
    mov ax, [di+11]
    mov [edit_lba], ax
    mov ax, [edit_lba]
    mov bx, 0xD000
    call readsec
    mov si, 0xD000
    mov di, 0xE000
    xor cx, cx
.loop:
    mov al, [si]
    or al, al
    jz .done
    cmp al, 13
    je .next
    cmp al, 10
    je .next
    cmp al, ' '
    je .next
    cmp al, 'm'
    je .is_mov
    cmp al, 'i'
    je .is_int
    cmp al, 'r'
    je .is_ret
    jmp .next
.next:
    inc si
    jmp .loop
.is_mov:
    mov dh, 0xB0
    cmp byte [si+5], 'h'
    jne .is_mov_go
    mov dh, 0xB4
.is_mov_go:
    ; expect "mov al, "
    add si, 8
    mov al, [si]
    cmp al, 39
    je .mov_char
    ; hex like 0x41 - skip "0x"
    add si, 2
    call hex2
    mov [di], dh
    inc di
    mov [di], al
    inc di
    inc cx
    inc cx
    jmp .loop
.mov_char:
    inc si
    mov al, [si]
    mov [di], dh
    inc di
    mov [di], al
    inc di
    inc cx
    inc cx
    inc si
    jmp .loop
.is_int:
    mov [di], byte 0xCD
    inc di
    mov [di], byte 0x10
    inc di
    inc cx
    inc cx
    add si, 8
    jmp .loop
.is_ret:
    mov [di], byte 0xC3
    inc di
    inc cx
    add si, 3
    jmp .loop
.done:
    ; copy 0xE000 -> 0xD000 and save back to same LBA
    push cx
    mov si, 0xE000
    mov di, 0xD000
    mov bx, cx
    cmp bx, 0
    je .copy_done
.copy:
    mov al, [si]
    mov [di], al
    inc si
    inc di
    dec bx
    jnz .copy
.copy_done:
    pop cx
    mov si, asm_done_msg
    call print
    jmp main
.nf:
    mov si, nomsg
    call print
    jmp main
hex2:
    xor ax, ax
    mov al, [si]
    call hexval
    shl al, 4
    mov bl, al
    inc si
    mov al, [si]
    call hexval
    or al, bl
    inc si
    ret
hexval:
    cmp al, '9'
    jbe .num
    cmp al, 'a'
    jae .low
    sub al, 'A'
    add al, 10
    ret
.low:
    sub al, 'a'
    add al, 10
    ret
.num:
    sub al, '0'
    ret
do_run:
    call mk_skip
    mov [edit_name], si
    call find
    jnc .nf2
    mov di, 0xC000
    add di, bx
    mov ax, [di+11]
    mov bx, 0xD000
    call readsec
    call 0xE000
    jmp main
.nf2:
    mov si, nomsg
    call print
    jmp main
asm_done_msg db 'compiled.', 13, 10, 0
