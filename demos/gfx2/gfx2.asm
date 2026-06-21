*  GRAPHICS I MODE - 8X6 RED TILES AT (1,1)

       IDT  'GFX2'

       AORG >6000

       DATA >AA01
       DATA 0,0
       DATA MENU
       DATA 0,0,0,0
MENU   DATA 0
       DATA MAIN
       BYTE 10
       TEXT 'GRAPHICS 2'
       EVEN

VDPWD  EQU  >8C00
VDPWA  EQU  >8C02
WRKSP  EQU  >8300

NAME   EQU  >1400
COLOR  EQU  >2000
PAT    EQU  >0800

ORIGX  EQU  1
ORIGY  EQU  1
WIDTH  EQU  8
HEIGHT EQU  6
ROWOFF EQU  ORIGY*32+ORIGX

* MOVB @VDPWD USES THE HIGH BYTE OF THE SOURCE REGISTER
* GM1 COLOR INDEX = CHARACTER CODE / 8 (NOT SCREEN ROW)
RED    EQU  >6600
BLUE   EQU  >4400
CHR0   EQU  0
CHR1   EQU  >2000

MAIN   LIMI 0
       LWPI WRKSP

* SET VDP REGISTERS R0-R7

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

* NAME TABLE: FILL WITH CHAR 32, THEN STAMP 8X6 CHAR 0 AT (1,1)

       LI   R0,NAME
       BL   @VWA
       LI   R2,768
       LI   R3,CHR1
NFIL   MOVB R3,@VDPWD
       DEC  R2
       JNE  NFIL

       LI   R7,NAME
       AI   R7,ROWOFF
       LI   R4,HEIGHT
ROWLP  MOV  R7,R0
       BL   @VWA
       LI   R6,WIDTH
       LI   R3,CHR0
COLP   MOVB R3,@VDPWD
       DEC  R6
       JNE  COLP
       AI   R7,32
       DEC  R4
       JNE  ROWLP

       LIMI 2
IDLE   JMP  IDLE

VWTR   ORI  R0,>8000
       SWPB R0
       MOVB R0,@VDPWA
       SWPB R0
       MOVB R0,@VDPWA
       RT

VWA    SWPB R0
       MOVB R0,@VDPWA
       SWPB R0
       ORI  R0,>4000
       MOVB R0,@VDPWA
       RT

       END  MAIN