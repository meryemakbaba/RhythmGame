ORG 100h

.DATA
    HARF_Y      DB 5 DUP(25)
    HARF_X      DB 5 DUP(0)
    HARF_TIP    DB 5 DUP(' ')
    ESKI_Y      DB 5 DUP(25)
    PATLAMA     DB 5 DUP(0) 

    SCORE       DW 0
    COMBO       DW 0
    LEVEL       DB 1
    ADIM        DB 1
    HIZ         DW 09000h
    ADIM_SAY    DB 0
    CAN         DB 3

    MSG_SCORE   DB "SCORE: $"
    MSG_COMBO   DB "  COMBO: $"
    MSG_CAN     DB "LIFE: $"
    MSG_LEVEL   DB "LEVEL: $"
    MSG_GAME    DB "GAME OVER$"
    MSG_PAUSE   DB "SPACE: PAUSE / RESUME$"

.CODE
BASLAT:
    ; Ekraný hazýrla
    MOV AX, 0600h
    MOV BH, 4Fh                 
    MOV CX, 0000h
    MOV DX, 184Fh
    INT 10h

    ; Ýmleci gizle
    MOV AH, 01h
    MOV CX, 2000h
    INT 10h

ANA_DONGU:
    CALL SEVIYE_KONTROL
    CALL ARAYUZ_CIZ

    INC ADIM_SAY
    CMP ADIM_SAY, 2 
    JNE HARFLER
    MOV ADIM_SAY, 0
    CALL YENI_HARF_EKLE

HARFLER:
    MOV SI, 0
DONGU:
    CMP HARF_Y[SI], 25
    JE NEXT

    CMP PATLAMA[SI], 1
    JE SIL_VE_GEC

    ; Eski pozisyonu temizle
    MOV DH, ESKI_Y[SI]
    MOV DL, HARF_X[SI]
    CALL KURSOR
    MOV AH, 09h
    MOV AL, ' '
    MOV BL, 4Fh
    MOV CX, 1
    INT 10h

    ; Harfi yeni yerine çiz
    MOV DH, HARF_Y[SI]
    MOV DL, HARF_X[SI]
    CALL KURSOR
    MOV AH, 09h
    MOV AL, HARF_TIP[SI]
    MOV BL, 4Fh 
    MOV CX, 1
    INT 10h

    MOV AL, HARF_Y[SI]
    MOV ESKI_Y[SI], AL
    
    ; Hareket
    MOV AL, ADIM
    ADD HARF_Y[SI], AL

    ; ALT SINIR KONTROLÜ (Çizgiyi geçti mi?)
    CMP HARF_Y[SI], 21          
    JBE NEXT                    ; Henüz 21'e ulaþmadýysa devam et

    ; Çizgiyi geçti: Can gitmeli
    CALL HARF_TEMIZLE_SI
    MOV COMBO, 0
    DEC CAN
    CMP CAN, 0
    JE OYUN_BITTI_ETIKET
    JMP NEXT

SIL_VE_GEC:
    MOV DH, ESKI_Y[SI]
    MOV DL, HARF_X[SI]
    CALL KURSOR
    MOV AH, 09h
    MOV AL, ' '
    MOV BL, 4Fh
    MOV CX, 1
    INT 10h
    CALL HARF_TEMIZLE_SI
    MOV PATLAMA[SI], 0

NEXT:
    INC SI
    CMP SI, 5
    JL DONGU

    ; Tuþ kontrolü
    MOV AH, 01h
    INT 16h
    JZ WAIT

    MOV AH, 00h
    INT 16h
    CMP AL, 20h 
    JE DURAKLAT
    CALL VURUS_DENETLE
    JMP WAIT

DURAKLAT:
    MOV AH, 00h
    INT 16h 
    JMP WAIT

WAIT:
    CALL BEKLE
    JMP ANA_DONGU

OYUN_BITTI_ETIKET:
    CALL GAME_OVER_PROC
    RET

; =========================
SEVIYE_KONTROL PROC
    CMP SCORE, 50
    JB LVL1
    CMP SCORE, 100
    JB LVL2
    MOV LEVEL, 3
    MOV ADIM, 5
    RET
LVL2:
    MOV LEVEL, 2
    MOV ADIM, 2
    RET
LVL1:
    MOV LEVEL, 1
    MOV ADIM, 1
    RET
SEVIYE_KONTROL ENDP

; =========================
VURUS_DENETLE PROC
    MOV DI, -1
    MOV BL, 0                   
    MOV SI, 0
ARA_ALTTAN:
    CMP HARF_Y[SI], 25
    JE S_LOOP
    MOV AH, HARF_Y[SI]
    CMP AH, BL
    JB S_LOOP
    MOV BL, AH
    MOV DI, SI                  
S_LOOP:
    INC SI
    CMP SI, 5
    JL ARA_ALTTAN

    CMP DI, -1
    JE V_RET_X                                      

    MOV CL, AL                  
    AND CL, 0DFh                
    CMP CL, HARF_TIP[DI]
    JNE YANLIS_TUS

    ; Patlama efekti (*)
    MOV DH, HARF_Y[DI]
    SUB DH, ADIM
    MOV DL, HARF_X[DI]
    CALL KURSOR
    MOV AH, 09h
    MOV AL, '*'                 
    MOV BL, 4Dh 
    MOV CX, 1
    INT 10h

    ADD SCORE, 10
    INC COMBO
    MOV PATLAMA[DI], 1
    RET

YANLIS_TUS:
    DEC CAN
    MOV COMBO, 0
    CMP CAN, 0
    JE OYUN_BITTI_ETIKET
V_RET_X:
    RET
VURUS_DENETLE ENDP

; =========================
ARAYUZ_CIZ PROC
    ; Skor
    MOV DH, 1
    MOV DL, 2
    CALL KURSOR
    LEA DX, MSG_SCORE
    MOV AH, 09h
    INT 21h
    MOV AX, SCORE
    CALL YAZ

    ; Combo
    LEA DX, MSG_COMBO
    MOV AH, 09h
    INT 21h
    MOV AX, COMBO
    CALL YAZ

    ; CANLAR (Dinamik + Çizimi)
    MOV DH, 1
    MOV DL, 60
    CALL KURSOR
    LEA DX, MSG_CAN
    MOV AH, 09h
    INT 21h

    ; 3 canlýk yer ayýr ve can kadar + bas
    MOV CX, 3
    MOV BL, CAN
CAN_YAZ_DONGU:
    CMP BL, 0
    JLE CAN_BOSLUK
    MOV AL, '+'
    DEC BL
    JMP CAN_BAS
CAN_BOSLUK:
    MOV AL, ' '
CAN_BAS:
    MOV AH, 0Eh
    INT 10h
    MOV AL, ' ' ; Aralara boþluk
    INT 10h
    LOOP CAN_YAZ_DONGU

    ; Level
    MOV DH, 23
    MOV DL, 65
    CALL KURSOR
    LEA DX, MSG_LEVEL
    MOV AH, 09h
    INT 21h
    MOV AL, LEVEL
    ADD AL, 48
    MOV AH, 0Eh
    INT 10h

    ; Sýnýr Çizgileri
    MOV DH, 3
    MOV DL, 5
    CALL KURSOR
    MOV CX, 70
    MOV AL, '*'
    MOV AH, 0Ah
    INT 10h

    MOV DH, 21
    MOV DL, 5
    CALL KURSOR
    MOV CX, 70
    MOV AL, '*'
    MOV AH, 0Ah
    INT 10h
    RET
ARAYUZ_CIZ ENDP

; =========================
YENI_HARF_EKLE PROC
    MOV SI, 0
YA_LOOP:
    CMP HARF_Y[SI], 25
    JE YB_FOUND
    INC SI
    CMP SI, 5
    JL YA_LOOP
    RET 
YB_FOUND:
    MOV HARF_Y[SI], 4
    MOV AH, 00h
    INT 1Ah
    MOV AX, DX
    AND AX, 3Fh
    ADD AL, 10
    MOV HARF_X[SI], AL

    MOV AX, DX
    AND AX, 03h
    CMP AL, 0
    JE Y_A
    CMP AL, 1
    JE Y_S
    CMP AL, 2
    JE Y_D
    MOV AL, 'F'
    JMP Y_SAVE
Y_A: MOV AL, 'A' 
    JMP Y_SAVE
Y_S: MOV AL, 'S' 
    JMP Y_SAVE
Y_D: MOV AL, 'D'
Y_SAVE:
    MOV HARF_TIP[SI], AL
    MOV ESKI_Y[SI], 4
    MOV PATLAMA[SI], 0
    RET
YENI_HARF_EKLE ENDP

HARF_TEMIZLE_SI PROC
    ; Mevcut harfi ekrandan tamamen sil
    MOV DH, HARF_Y[SI]
    MOV DL, HARF_X[SI]
    CALL KURSOR
    MOV AH, 09h
    MOV AL, ' '
    MOV BL, 4Fh
    MOV CX, 1
    INT 10h
    
    MOV DH, ESKI_Y[SI]
    MOV DL, HARF_X[SI]
    CALL KURSOR
    MOV AH, 09h
    MOV AL, ' '
    MOV BL, 4Fh
    MOV CX, 1
    INT 10h

    MOV HARF_Y[SI], 25
    RET
HARF_TEMIZLE_SI ENDP

BEKLE PROC
    MOV CX, 0000h
    MOV DX, HIZ
    MOV AH, 86h
    INT 15h
    RET
BEKLE ENDP

KURSOR PROC
    MOV AH, 02h
    MOV BH, 0
    INT 10h
    RET
KURSOR ENDP

YAZ PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    MOV CX, 0
    MOV BX, 10
B_W1: 
    MOV DX, 0
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNE B_W1
B_W2: 
    POP DX
    ADD DL, 48
    MOV AH, 02h
    INT 21h
    LOOP B_W2
    POP DX
    POP CX
    POP BX
    POP AX
    RET
YAZ ENDP

GAME_OVER_PROC PROC
    MOV AX, 0600h
    MOV BH, 0Fh 
    MOV CX, 0000h
    MOV DX, 184Fh
    INT 10h
    MOV DH, 12
    MOV DL, 35
    CALL KURSOR
    LEA DX, MSG_GAME
    MOV AH, 09h
    INT 21h
    MOV AH, 00h
    INT 16h       
    MOV AH, 4Ch
    INT 21h
GAME_OVER_PROC ENDP

END BASLAT