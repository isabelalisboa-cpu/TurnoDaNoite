bits 32

%define KEY_LEFT_DOOR    'a'
%define KEY_RIGHT_DOOR   'b'
%define KEY_RIGHT_DOOR_2 'd'
%define KEY_CAMERA       ' '
%define KEY_OFFICE       '2'

START_AI          equ 5
START_AI_2        equ 3
START_ROOM        equ 7
START_ROOM_2      equ 8
NUM_ENEMIES       equ 2
MAX_REROLLS       equ 200
MOVE_INTERVAL     equ 5
SECONDS_PER_HOUR  equ 60
NIGHT_SECONDS     equ 360
BATTERY_FULL      equ 1000
POWER_OUT_SECONDS equ 5
RETREAT_VERTEX    equ 5
RETREAT_VERTEX_2  equ 3
KEY_START         equ 13


%define MIN_VALUE   1
%define MAX_VALUE   20

%if MIN_VALUE < 0
    %error "MIN_VALUE must be 0 or greater"
%endif
%if MAX_VALUE > 4294967294
    %error "MAX_VALUE must be 4294967294 or less"
%endif
%if MIN_VALUE > MAX_VALUE
    %error "MIN_VALUE must be less than or equal to MAX_VALUE"
%endif

%define RANGE_SIZE  (MAX_VALUE - MIN_VALUE + 1)

SAMPLES             equ 8

WM_DESTROY      equ 0x0002
WM_PAINT        equ 0x000F
WM_CHAR         equ 0x0102
WM_TIMER        equ 0x0113
VK_ESCAPE       equ 0x1B
WS_GAMEWINDOW   equ 0x00CA0000

WS_VISIBLE      equ 0x10000000
CW_USEDEFAULT   equ 0x80000000
IMAGE_BITMAP    equ 0
LR_LOADFROMFILE equ 0x0010
SRCCOPY         equ 0x00CC0020
IDC_ARROW       equ 32512
COLOR_WINDOW    equ 5
MB_ICONERROR    equ 0x10
MB_ICONINFO     equ 0x40
MAX_PATH        equ 260
TIMER_ID        equ 1
TIMER_MS        equ 100
IMAGE_W         equ 800
IMAGE_H         equ 600


extern _GetModuleHandleA@4, _GetModuleFileNameA@12, _ExitProcess@4
extern _lstrcatA@8
extern _RegisterClassExA@4, _CreateWindowExA@48, _GetMessageA@16
extern _TranslateMessage@4, _DispatchMessageA@4, _DefWindowProcA@16
extern _PostQuitMessage@4, _LoadCursorA@8, _LoadImageA@24
extern _InvalidateRect@12, _BeginPaint@8, _EndPaint@8
extern _SetWindowTextA@8, _MessageBoxA@16, _DestroyWindow@4
extern _CreateCompatibleDC@4, _SelectObject@8, _BitBlt@36
extern _DeleteDC@4, _DeleteObject@4, _GetObjectA@12
extern _Sleep@4
extern _SetTimer@16, _KillTimer@8, _GetTickCount@0
extern _AdjustWindowRect@12
extern _lstrcmpA@8, _lstrcpyA@8
extern _wsprintfA


section .data

    matriz_adj db    0, 0, 0, 0, 0, 0, 0, 0, 0, 0
               db    0, 0, 1, 0, 1, 1, 0, 0, 0, 0
               db    0, 1, 0, 1, 0, 0, 0, 0, 0, 0
               db    0, 0, 1, 0, 0, 0, 1, 0, 0, 0
               db    0, 1, 0, 0, 0, 1, 0, 1, 0, 0
               db    0, 1, 0, 0, 1, 0, 0, 0, 0, 0
               db    0, 0, 0, 1, 0, 0, 0, 0, 0, 1
               db    0, 0, 0, 0, 1, 0, 0, 0, 0, 0
               db    0, 0, 0, 0, 0, 0, 0, 0, 0, 1
               db    0, 0, 0, 0, 0, 0, 1, 0, 1, 0

    num_vertices db 10
    player_pos   db 2

    enemy_pos     db START_ROOM, START_ROOM_2
    enemy_retreat db RETREAT_VERTEX, RETREAT_VERTEX_2
    enemy_forward db 0, 1
    enemy_prev    db 0, 0
    cur_enemy     dd 0

    estado_portas db 0, 0

battery:         dd BATTERY_FULL
s0:              dd 1

seconds_elapsed: dd 0
no_systems:      dd 0
start_tick:      dd 0

cam_up          dd 0
cur_cam         dd 8
ai_level        dd START_AI, START_AI_2
game_over       dd 0
in_tick         dd 0
in_menu         dd 1

IMAGE_FOLDER    db "images\", 0
cam_name        db "cam0_0.bmp", 0
office_name     db "office_00.bmp", 0
menu_name       db "menu.bmp", 0

CLASS_NAME      db "AsmFnafGame", 0
WINDOW_TITLE    db "Five Nights at Freddy's (asm)", 0
ERR_CAPTION     db "Imagem n", 0xE3, "o encontrada", 0
TITLE_FMT       db "%02d:00   |   Energia: %d%%   |   Uso: %d   |   "
                db "a / d portas   espa", 0xE7, "o c", 0xE2, "mera   1-9 c", 0xE2, "meras   Esc sair", 0
MENU_TITLE      db "Five Nights at Freddy's (asm)   |   MENU   |   Enter iniciar   Esc sair", 0
GAME_CAPTION    db "Five Nights at Freddy's", 0
MSG_WIN         db "06:00! Voc", 0xEA, " sobreviveu ", 0xE0, " noite.", 0
MSG_EATEN       db "Um animatr", 0xF4, "nico entrou no escrit", 0xF3, "rio!", 13, 10, 13, 10
                db "FIM DE JOGO", 0
MSG_POWER       db "A energia acabou... tem algo no escuro.", 13, 10, 13, 10
                db "FIM DE JOGO", 0

hInstance       dd 0
hWindow         dd 0
hBitmap         dd 0


section .bss

fullPath        resb MAX_PATH + 64
wc              resb 48
msg             resb 28
ps              resb 64
bm              resb 24
winRect         resd 4
last_image      resb 32
titleBuf        resb 256


section .text
global _start, start


_start:
start:
    push    0
    call    _GetModuleHandleA@4
    mov     [hInstance], eax

    mov     dword [wc + 0],  48
    mov     dword [wc + 4],  3
    mov     dword [wc + 8],  WindowProc
    mov     dword [wc + 12], 0
    mov     dword [wc + 16], 0
    mov     [wc + 20], eax
    mov     dword [wc + 24], 0
    push    IDC_ARROW
    push    0
    call    _LoadCursorA@8
    mov     [wc + 28], eax
    mov     dword [wc + 32], COLOR_WINDOW + 1
    mov     dword [wc + 36], 0
    mov     dword [wc + 40], CLASS_NAME
    mov     dword [wc + 44], 0
    push    wc
    call    _RegisterClassExA@4

    mov     dword [winRect + 0], 0
    mov     dword [winRect + 4], 0
    mov     dword [winRect + 8], IMAGE_W
    mov     dword [winRect + 12], IMAGE_H
    push    0
    push    WS_GAMEWINDOW
    push    winRect
    call    _AdjustWindowRect@12

    push    0
    push    dword [hInstance]
    push    0
    push    0
    mov     eax, [winRect + 12]
    sub     eax, [winRect + 4]
    push    eax
    mov     eax, [winRect + 8]
    sub     eax, [winRect + 0]
    push    eax
    push    CW_USEDEFAULT
    push    CW_USEDEFAULT
    push    WS_GAMEWINDOW | WS_VISIBLE
    push    WINDOW_TITLE
    push    CLASS_NAME
    push    0
    call    _CreateWindowExA@48
    mov     [hWindow], eax

    call    ShowMenu

.message_loop:
    push    0
    push    0
    push    0
    push    msg
    call    _GetMessageA@16
    test    eax, eax
    jle     .quit
    push    msg
    call    _TranslateMessage@4
    push    msg
    call    _DispatchMessageA@4
    jmp     .message_loop

.quit:
    mov     eax, [hBitmap]
    test    eax, eax
    jz      .exit
    push    eax
    call    _DeleteObject@4
.exit:
    push    0
    call    _ExitProcess@4

WindowProc:
    push    ebp
    mov     ebp, esp
    push    ebx
    push    esi
    push    edi

    mov     eax, [ebp + 12]
    cmp     eax, WM_CHAR
    je      .on_char
    cmp     eax, WM_TIMER
    je      .on_timer
    cmp     eax, WM_PAINT
    je      .on_paint
    cmp     eax, WM_DESTROY
    je      .on_destroy


    push    dword [ebp + 20]
    push    dword [ebp + 16]
    push    dword [ebp + 12]
    push    dword [ebp + 8]
    call    _DefWindowProcA@16
    jmp     .return


.on_timer:
    call    GameTick
    jmp     .done_zero


.on_char:
    mov     eax, [ebp + 16]
    cmp     eax, 'A'
    jb      .keys
    cmp     eax, 'Z'
    ja      .keys
    or      eax, 0x20

.keys:

    cmp     eax, VK_ESCAPE
    jne     .not_esc
    push    dword [ebp + 8]
    call    _DestroyWindow@4
    jmp     .done_zero
.not_esc:

    cmp     dword [in_menu], 0
    je      .not_menu
    cmp     eax, KEY_START
    jne     .done_zero
    call    StartNight
    jmp     .done_zero
.not_menu:

    cmp     dword [game_over], 0
    jne     .done_zero
    cmp     dword [battery], 0
    je      .done_zero

    cmp     eax, KEY_LEFT_DOOR
    jne     .not_left
    cmp     dword [cam_up], 0
    jne     .done_zero
    xor     byte [estado_portas + 0], 1
    jmp     .changed
.not_left:

    cmp     eax, KEY_RIGHT_DOOR
    je      .right_door
    cmp     eax, KEY_RIGHT_DOOR_2
    jne     .not_right
.right_door:
    cmp     dword [cam_up], 0
    jne     .done_zero
    xor     byte [estado_portas + 1], 1
    jmp     .changed
.not_right:

    cmp     eax, KEY_CAMERA
    jne     .not_camera
    xor     dword [cam_up], 1
    jmp     .changed
.not_camera:

    cmp     eax, KEY_OFFICE
    jne     .not_office
    mov     dword [cam_up], 0
    jmp     .changed
.not_office:

    cmp     eax, '1'
    jb      .done_zero
    cmp     eax, '9'
    ja      .done_zero
    sub     eax, '0'
    mov     [cur_cam], eax

.changed:
    call    UpdateUsage
    call    RefreshView
    call    UpdateTitle
    jmp     .done_zero

.on_paint:
    push    ps
    push    dword [ebp + 8]
    call    _BeginPaint@8
    mov     ebx, eax

    mov     eax, [hBitmap]
    test    eax, eax
    jz      .end_paint

    push    ebx
    call    _CreateCompatibleDC@4
    mov     edi, eax

    push    dword [hBitmap]
    push    edi
    call    _SelectObject@8
    mov     esi, eax

    push    bm
    push    24
    push    dword [hBitmap]
    call    _GetObjectA@12

    push    SRCCOPY
    push    0
    push    0
    push    edi
    push    dword [bm + 8]
    push    dword [bm + 4]
    push    0
    push    0
    push    ebx
    call    _BitBlt@36

    push    esi
    push    edi
    call    _SelectObject@8
    push    edi
    call    _DeleteDC@4

.end_paint:
    push    ps
    push    dword [ebp + 8]
    call    _EndPaint@8
    jmp     .done_zero

.on_destroy:
    push    TIMER_ID
    push    dword [ebp + 8]
    call    _KillTimer@8
    push    0
    call    _PostQuitMessage@4

.done_zero:
    xor     eax, eax
.return:
    pop     edi
    pop     esi
    pop     ebx
    pop     ebp
    ret     16

GameTick:
    cmp     dword [in_tick], 0
    jne     .ret
    mov     dword [in_tick], 1
    push    ebx

    call    _GetTickCount@0
    sub     eax, [start_tick]
    xor     edx, edx
    mov     ecx, 1000
    div     ecx
    mov     ebx, eax

.catch_up:
    cmp     dword [game_over], 0
    jne     .done
    cmp     [seconds_elapsed], ebx
    jae     .done

    inc     dword [seconds_elapsed]
    call    check_game_state
    jmp     .catch_up

.done:
    pop     ebx
    mov     dword [in_tick], 0
.ret:
    ret

check_game_state:

    cmp     dword [seconds_elapsed], NIGHT_SECONDS
    jb      .not_6am
    mov     eax, MSG_WIN
    call    EndGame
    ret
.not_6am:

    call    BatteryTick

    mov     eax, [s0]
    test    eax, eax
    jnz     .has_systems

    inc     dword [no_systems]
    cmp     dword [no_systems], POWER_OUT_SECONDS
    jl      .ret

    mov     eax, MSG_POWER
    call    EndGame
    ret

.has_systems:
    mov     dword [no_systems], 0

    mov     eax, [seconds_elapsed]
    xor     edx, edx
    mov     ecx, SECONDS_PER_HOUR
    div     ecx
    test    edx, edx
    jnz     .no_ramp
    cmp     eax, 2
    jb      .no_ramp
    cmp     eax, 4
    ja      .no_ramp
    cmp     dword [ai_level], 20
    jae     .ramp_2
    inc     dword [ai_level]
.ramp_2:
    cmp     dword [ai_level + 4], 20
    jae     .no_ramp
    inc     dword [ai_level + 4]
.no_ramp:

    mov     eax, [seconds_elapsed]
    xor     edx, edx
    mov     ecx, MOVE_INTERVAL
    div     ecx
    test    edx, edx
    jnz     .ret
    mov     dword [cur_enemy], 0
.enemy_loop:

    cmp     dword [cur_enemy], 1
    jne     .roll
    cmp     dword [cam_up], 0
    je      .roll
    movzx   eax, byte [enemy_pos + 1]
    cmp     eax, [cur_cam]
    je      .next_enemy
.roll:
    call    Random
    mov     ecx, [cur_enemy]
    cmp     eax, [ai_level + ecx*4]
    ja      .next_enemy
    call    ChecarMapa
    cmp     dword [game_over], 0
    jne     .end
.next_enemy:
    inc     dword [cur_enemy]
    cmp     dword [cur_enemy], NUM_ENEMIES
    jb      .enemy_loop

.ret:
    call    RefreshView
    call    UpdateTitle
.end:
    ret

BatteryTick:
    mov     eax, [battery]
    test    eax, eax
    jle     .fim

    mov     ecx, [s0]
    shl     ecx, 1

    sub     eax, ecx
    jg      .mostra
    xor     eax, eax
.mostra:
    mov     [battery], eax
    test    eax, eax
    jnz     .fim


    mov     word [estado_portas], 0
    mov     dword [cam_up], 0
    call    UpdateUsage
.fim:
    ret

UpdateUsage:
    xor     eax, eax
    cmp     dword [battery], 0
    je      .store
    mov     eax, 1
    movzx   ecx, byte [estado_portas + 0]
    add     eax, ecx
    movzx   ecx, byte [estado_portas + 1]
    add     eax, ecx
    add     eax, [cam_up]
.store:
    mov     [s0], eax
    ret

ChecarMapa:
    push    ebx
    push    esi
    push    edi

    mov ebx, [cur_enemy]
    mov al, [player_pos]
    mov bl, [enemy_pos + ebx]
    mov cl, [num_vertices]

    movzx eax, al
    movzx ecx, cl
    imul eax, ecx

    movzx ebx, bl
    add eax, ebx

    mov esi, matriz_adj
    mov dl, byte [esi + eax]

    cmp dl, 1
    je  disparar_alerta

    call MoveEnemy
    jmp fim_checagem

disparar_alerta:

    mov ebx, [cur_enemy]
    movzx ebx, byte [enemy_pos + ebx]
    mov edi, estado_portas

    cmp bl, 1
    je  checar_porta_esquerda

    cmp bl, 3
    je  checar_porta_direita

    jmp inimigo_entrou

checar_porta_esquerda:
    mov al, byte [edi + 0]
    cmp al, 1
    je  inimigo_bloqueado
    jmp inimigo_entrou

checar_porta_direita:
    mov al, byte [edi + 1]
    cmp al, 1
    je  inimigo_bloqueado
    jmp inimigo_entrou

inimigo_bloqueado:

    mov ebx, [cur_enemy]
    mov al, [enemy_retreat + ebx]
    mov [enemy_pos + ebx], al
    mov byte [enemy_prev + ebx], 0
    jmp fim_checagem

inimigo_entrou:

    mov eax, MSG_EATEN
    call EndGame
    jmp fim_checagem

fim_checagem:

    pop     edi
    pop     esi
    pop     ebx
    ret

MoveEnemy:
    push    ebx
    push    esi
    push    edi

    mov     edi, [cur_enemy]
    movzx   eax, byte [enemy_pos + edi]
    movzx   ecx, byte [num_vertices]
    imul    eax, ecx
    lea     esi, [matriz_adj + eax]

    mov     ebx, MAX_REROLLS
.reroll:
    movzx   ecx, byte [num_vertices]
    call    RandomRange
    cmp     al, [player_pos]
    je      .invalid
    cmp     byte [esi + eax], 1
    jne     .invalid
    cmp     byte [enemy_forward + edi], 0
    je      .valid
    cmp     al, [enemy_prev + edi]
    je      .invalid
.valid:
    mov     cl, [enemy_pos + edi]
    mov     [enemy_prev + edi], cl
    mov     [enemy_pos + edi], al
    jmp     .done
.invalid:
    dec     ebx
    jnz     .reroll
.done:
    pop     edi
    pop     esi
    pop     ebx
    ret

Random:
    mov     ecx, RANGE_SIZE
    call    RandomRange
    add     eax, MIN_VALUE
    ret

RandomRange:
    push    ebx
    push    esi
    push    edi
    push    ecx

    xor     ebx, ebx
    mov     edi, SAMPLES

.harvest:
    rdtsc
    mov     esi, eax
    xor     ebx, eax
    xor     ebx, edx

    push    0
    call    _Sleep@4

    rdtsc
    sub     eax, esi
    rol     ebx, 7
    xor     ebx, eax
    dec     edi
    jnz     .harvest


    pop     ecx
    mov     eax, ebx
    xor     edx, edx
    div     ecx
    mov     eax, edx

    pop     edi
    pop     esi
    pop     ebx
    ret

;selecionar imagens:
RefreshView:
    push    esi

    mov     esi, menu_name
    cmp     dword [in_menu], 0
    jne     .load

    cmp     dword [cam_up], 0
    je      .office

    mov     eax, [cur_cam]
    add     al, '0'
    mov     [cam_name + 3], al
    mov     byte [cam_name + 5], '0'
    movzx   ecx, byte [enemy_pos]
    cmp     ecx, [cur_cam]
    je      .present
    movzx   ecx, byte [enemy_pos + 1]
    cmp     ecx, [cur_cam]
    jne     .cam_ok
.present:
    mov     byte [cam_name + 5], '1'
.cam_ok:
    mov     esi, cam_name
    jmp     .load

.office:
    mov     al, [estado_portas + 0]
    add     al, '0'
    mov     [office_name + 7], al
    mov     al, [estado_portas + 1]
    add     al, '0'
    mov     [office_name + 8], al
    mov     esi, office_name

.load:
    push    esi
    push    last_image
    call    _lstrcmpA@8
    test    eax, eax
    jz      .same
    push    esi
    push    last_image
    call    _lstrcpyA@8
    call    ShowImage
.same:
    pop     esi
    ret

UpdateTitle:
    push    dword [s0]
    mov     eax, [battery]
    add     eax, 9
    xor     edx, edx
    mov     ecx, 10
    div     ecx
    push    eax
    mov     eax, [seconds_elapsed]
    xor     edx, edx
    mov     ecx, SECONDS_PER_HOUR
    div     ecx

    push    eax
    push    TITLE_FMT
    push    titleBuf
    call    _wsprintfA
    add     esp, 20

    push    titleBuf
    push    dword [hWindow]
    call    _SetWindowTextA@8
    ret

EndGame:
    cmp     dword [game_over], 0
    jne     .ret
    mov     dword [game_over], 1
    push    eax
    push    TIMER_ID
    push    dword [hWindow]
    call    _KillTimer@8
    call    RefreshView
    call    UpdateTitle
    pop     eax

    push    MB_ICONINFO
    push    GAME_CAPTION
    push    eax
    push    dword [hWindow]
    call    _MessageBoxA@16

    call    ShowMenu
.ret:
    ret

ShowMenu:
    mov     dword [in_menu], 1
    call    RefreshView
    push    MENU_TITLE
    push    dword [hWindow]
    call    _SetWindowTextA@8
    ret

StartNight:
    mov     byte [enemy_pos + 0], START_ROOM
    mov     byte [enemy_pos + 1], START_ROOM_2
    mov     word [enemy_prev], 0
    mov     word [estado_portas], 0
    mov     dword [ai_level + 0], START_AI
    mov     dword [ai_level + 4], START_AI_2
    mov     dword [battery], BATTERY_FULL
    mov     dword [seconds_elapsed], 0
    mov     dword [no_systems], 0
    mov     dword [cam_up], 0
    mov     dword [cur_cam], 8
    mov     dword [game_over], 0
    mov     dword [in_menu], 0

    call    _GetTickCount@0
    mov     [start_tick], eax
    push    0
    push    TIMER_MS
    push    TIMER_ID
    push    dword [hWindow]
    call    _SetTimer@16
    call    UpdateUsage
    call    RefreshView
    call    UpdateTitle
    ret
;mostrar imagens (não é conteúdo de AOC):
ShowImage:
    push    ebx
    push    edi


    push    MAX_PATH
    push    fullPath
    push    0
    call    _GetModuleFileNameA@12


    mov     edi, fullPath
    mov     ebx, fullPath
.find_slash:
    mov     al, [edi]
    test    al, al
    jz      .cut
    cmp     al, '\'
    jne     .next_char
    lea     ebx, [edi + 1]
.next_char:
    inc     edi
    jmp     .find_slash
.cut:
    mov     byte [ebx], 0

    push    IMAGE_FOLDER
    push    fullPath
    call    _lstrcatA@8
    push    esi
    push    fullPath
    call    _lstrcatA@8

    push    LR_LOADFROMFILE
    push    0
    push    0
    push    IMAGE_BITMAP
    push    fullPath
    push    0
    call    _LoadImageA@24
    test    eax, eax
    jnz     .loaded

    push    MB_ICONERROR
    push    ERR_CAPTION
    push    fullPath
    push    dword [hWindow]
    call    _MessageBoxA@16
    jmp     .finish

.loaded:
    mov     ebx, eax
    mov     eax, [hBitmap]
    test    eax, eax
    jz      .store
    push    eax
    call    _DeleteObject@4
.store:
    mov     [hBitmap], ebx

    push    0
    push    0
    push    dword [hWindow]
    call    _InvalidateRect@12

.finish:
    pop     edi
    pop     ebx
    ret