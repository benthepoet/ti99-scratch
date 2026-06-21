*  GRAPHICS I MODE - TOP 4 ROWS RED

       IDT  'GFX1'

       AORG >6000

       DATA >AA01
       DATA 0,0
       DATA MENU
       DATA 0,0,0,0
MENU   DATA 0
       DATA MAIN
       BYTE 10
       TEXT 'GRAPHICS 1'
       EVEN

VDPWD  EQU  >8C00
VDPWA  EQU  >8C02
WRKSP  EQU  >8300
R0LB   EQU  WRKSP+1

* VDP table bases from register values R2-R4
NAME   EQU  >1400             * R2 = 05 -> >05 << 10 = >1400
COLOR  EQU  >2000             * R3 = 80 -> >2000
PAT    EQU  >0800             * R4 = 01 -> >0800

* MOVB @VDPWD USES THE HIGH BYTE OF THE SOURCE REGISTER
* GM1 COLOR INDEX = CHARACTER CODE / 8 (NOT SCREEN ROW)
RED    EQU  >6600              * color table[0] for char codes 0-7
BLUE   EQU  >4400              * color table[4] for char codes 32-39
CHR0   EQU  0                  * top 4 rows
CHR1   EQU  >2000              * bottom 20 rows (character code 32)

MAIN   LIMI 0
       LWPI WRKSP

* SET VDP REGISTERS R0-R7
* WORD FORMAT >0RVV (R = REGISTER, VV = VALUE); SEE VWTR BELOW

       LI   R0,>0000
       BL   @VWTR
       LI   R0,>01C0
       BL   @VWTR
       LI   R0,>0205
       BL   @VWTR
       LI   R0,>0380
       BL   @VWTR
       LI   R0,>0401
       BL   @VWTR
       LI   R0,>0520
       BL   @VWTR
       LI   R0,>0600
       BL   @VWTR
       LI   R0,>0701
       BL   @VWTR

* SOLID 8X8 PATTERN FOR CHARACTERS 0 AND 32

       LI   R0,PAT
       BL   @VWA
       LI   R1,>FF00
       LI   R2,8
PTN0   MOVB R1,@VDPWD
       DEC  R2
       JNE  PTN0

       LI   R0,PAT+>100
       BL   @VWA
       LI   R2,8
PTN1   MOVB R1,@VDPWD
       DEC  R2
       JNE  PTN1

* COLOR TABLE: [0] = RED (CHAR 0), [4] = BLUE (CHAR 32)

       LI   R0,COLOR
       BL   @VWA
       LI   R1,32
       LI   R2,BLUE
CFIL   MOVB R2,@VDPWD
       DEC  R1
       JNE  CFIL

       LI   R0,COLOR
       BL   @VWA
       LI   R2,RED
       MOVB R2,@VDPWD

       LI   R0,COLOR+4
       BL   @VWA
       LI   R2,BLUE
       MOVB R2,@VDPWD

* NAME TABLE: TOP 4 ROWS = CHAR 0, REST = CHAR 32

       LI   R0,NAME
       BL   @VWA
       LI   R1,128
       LI   R2,CHR0
TOP    MOVB R2,@VDPWD
       DEC  R1
       JNE  TOP
       LI   R1,640
       LI   R2,CHR1
BOT    MOVB R2,@VDPWD
       DEC  R1
       JNE  BOT

       LIMI 2
IDLE   JMP  IDLE

* WRITE VDP REGISTER: R0 = >0RVV, THEN ORI >8000 + BYTE SWAP
* (MOVB USES THE HIGH BYTE; MATCHES XDT99 LIB/VWTR.ASM)

VWTR   ORI  R0,>8000
       SWPB R0
       MOVB R0,@VDPWA
       SWPB R0
       MOVB R0,@VDPWA
       RT

* SET VDP WRITE ADDRESS: R0 = ADDRESS

VWA    MOVB @R0LB,@VDPWA
       ORI  R0,>4000
       MOVB R0,@VDPWA
       RT

       END  MAIN