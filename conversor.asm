; --------- CONVERSOR DECIMAL->BINÁRIO ----------
; DISCIPLINA: Linguagem de Máquina
; DOCENTE: Laura Beatriz Alves
; PROCESSADOR: Intel 8085
; ----------------------------------------------
; O que o programa faz:
;   Le 3 caracteres ASCII (000 a 255) em 2000H, valida, converte
;   para numero, depois gera os 8 bits (um por byte, 00H ou 01H)
;   em 2300H-2307H. No final confere se o binario bate com o numero.
;
; Uso dos registradores:
;   B, C, D = digitos (centena, dezena, unidade)
;   E       = acumulador do valor numerico
;   HL      = ponteiro de memoria
;   A       = acumulador / auxiliar

; MAPA DE MEMÓRIA
IN_DECIMAL  EQU 2000H ; Decimal ASCII (3 caracteres)
OUT_BIN     EQU 2300H ; Binário (8 bits)
VALOR_BIN   EQU 2400H ; Valor numérico intermediário (1 byte)
ERRO_FLAG   EQU 2501H ; Indicador de erro (1 byte): 00H ok, 01H entrada invalida, 02H falha na verificacao

ORG 0000H

INICIO:
    ; ----- Inicializar pilha (necessaria para CALL e RET)
    LXI SP, 27FFH

    ; ----- Limpar registradores e variáveis
    MVI A, 00H
    MVI B, 00H
    MVI C, 00H
    MVI D, 00H
    MVI E, 00H
    MVI H, 00H
    MVI L, 00H

    STA VALOR_BIN       ; zera o valor intermediario
    STA ERRO_FLAG       ; zera a flag de erro

    ; ----- Carregar número decimal de entrada
    LXI H, IN_DECIMAL   ; HL aponta para o inicio da entrada
    MOV A, M            ; le a centena
    MOV B, A            ; B = centena (ASCII)
    INX H
    MOV A, M            ; le a dezena
    MOV C, A            ; C = dezena (ASCII)
    INX H
    MOV A, M            ; le a unidade
    MOV D, A            ; D = unidade (ASCII)

    ; ----- Verificar validade da entrada

    ; primeiro digito (so pode ser '0', '1' ou '2')
    MOV A, B
    CPI 30H             ; menor que '0'?
    JC ERRO_ENTRADA
    CPI 33H             ; maior ou igual a '3'?
    JNC ERRO_ENTRADA
    ; B = [0, 1, 2]

    ; segundo digito (so pode ser '0' a '9')
    MOV A, C
    CPI 30H             ; menor que '0'?
    JC ERRO_ENTRADA
    CPI 3AH             ; maior que '9'? (3AH vem depois de '9')
    JNC ERRO_ENTRADA

    ; terceiro digito (so pode ser '0' a '9')
    MOV A, D
    CPI 30H
    JC ERRO_ENTRADA
    CPI 3AH
    JNC ERRO_ENTRADA

    ; limite de 255 (compara digito por digito)
    MOV A, B
    CPI 32H             ; centena menor que 2? entao ja e valido
    JC ENTRADA_VALIDA
    JNZ ERRO_ENTRADA    ; centena maior que 2? passou de 255

    MOV A, C            ; centena = 2, olha a dezena
    CPI 35H             ; dezena menor que 5? valido
    JC ENTRADA_VALIDA
    JNZ ERRO_ENTRADA    ; dezena maior que 5? passou de 255

    MOV A, D            ; centena = 2 e dezena = 5, olha a unidade
    CPI 36H             ; unidade tem que ser no maximo 5
    JNC ERRO_ENTRADA

ENTRADA_VALIDA:
    CALL DEC_PARA_BIN   ; converte e grava os 8 bits em OUT_BIN

    CALL VERIFICA_BIN   ; confere se o binario gerado esta certo

    ; ----- Fim programa
    HLT

; ----------------------------------------------
; SUB-ROTINA VERIFICA_BIN
; Le os 8 bits de OUT_BIN, remonta o numero em B e compara
; com VALOR_BIN. Se for diferente, vai para FALHA.
; ----------------------------------------------
VERIFICA_BIN:
    MVI B, 00H          ; B vai guardar o numero remontado
    LXI H, OUT_BIN      ; HL aponta para o primeiro bit
    MVI C, 08H          ; contador: 8 bits

VERIFICA:
    MOV A, B
    RLC                 ; abre espaco: desloca o que ja foi montado para a esquerda
    MOV B, A

    MOV A, M            ; le o bit da memoria (00H ou 01H)
    CPI 01H             ; CORRIGIDO: antes comparava com 31H (ASCII)
    JNZ PROXIMO         ; se for 0, nao soma nada
    INR B               ; se for 1, liga o bit menos significativo

PROXIMO:
    INX H               ; proximo bit
    DCR C
    JNZ VERIFICA        ; repete ate acabar os 8 bits

    LDA VALOR_BIN       ; valor original
    CMP B               ; compara com o remontado
    JNZ FALHA           ; diferente = erro na conversao

    RET

; ----------------------------------------------
; SUB-ROTINA DEC_PARA_BIN
; 1) transforma os digitos ASCII em um numero (centena*100 + dezena*10 + unidade)
; 2) le os 8 bits desse numero com RLC e grava em OUT_BIN
; ----------------------------------------------
DEC_PARA_BIN:
    ; Converter ASCII para numero decimal (tira 30H)
    MOV A, B
    SUI 30H
    MOV B, A            ; B = centena (0 a 2)

    MOV A, C
    SUI 30H
    MOV C, A            ; C = dezena (0 a 9)

    ; Limpar acumulador
    MVI E, 00H          ; E vai guardar o valor total

    ; Somar centenas (soma 100 em E, B vezes)
CENTENAS:
    MOV A, B
    ORA A               ; B chegou em zero?
    JZ DEZENAS

    MOV A, E
    ADI 64H             ; +100
    MOV E, A
    DCR B
    JMP CENTENAS

    ; Somar dezenas (soma 10 em E, C vezes)
DEZENAS:
    MOV A, C
    ORA A               ; C chegou em zero?
    JZ UNIDADES

    MOV A, E
    ADI 0AH             ; +10
    MOV E, A
    DCR C
    JMP DEZENAS

    ; Somar unidades
UNIDADES:
    MOV A, D
    SUI 30H             ; unidade ASCII -> numero
    ADD E               ; soma com centenas e dezenas
    STA VALOR_BIN       ; guarda o numero final (referencia para a verificacao)

    ; Converter para binario
    MOV B, A            ; B = numero a converter
    LXI H, OUT_BIN      ; HL aponta para onde gravar os bits
    MVI C, 08H          ; contador: 8 bits

; Exemplo: 245 = 200 + 40 + 5

BINARIO:
    MOV A, B
    RLC                 ; gira para a esquerda: bit mais significativo vai para o carry
    MOV B, A            ; guarda o valor girado

    MVI A, 00H          ; assume bit 0 (MVI nao altera o carry)
    JNC GRAVA           ; carry = 0, grava 00H
    INR A               ; carry = 1, vira 01H

GRAVA:
    MOV M, A            ; grava o bit em OUT_BIN
    INX H               ; proxima posicao
    DCR C
    JNZ BINARIO         ; repete 8 vezes

    RET                 ; CORRIGIDO: faltava, sem ele o codigo caia em ERRO_ENTRADA

; TRATAMENTO DE ERRO
ERRO_ENTRADA:
    MVI A, 01H          ; 01H = entrada invalida
    STA ERRO_FLAG
    HLT

; FALHA NA VERIFICACAO
FALHA:
    MVI A, 02H          ; 02H = binario nao bateu com o valor
    STA ERRO_FLAG
    HLT
