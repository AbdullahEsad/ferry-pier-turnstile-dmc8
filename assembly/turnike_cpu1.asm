; =====================================================================
;  VAPUR ISKELESI TURNIKE SISTEMI  -  CPU1 : TURNIKE KONTROLCUSU
;  DMC8 Assembly (DEEDS)
; ---------------------------------------------------------------------
;  Gorevi:
;   - Turnike butonlarini POLLING ile surekli okur.
;       * YOLCU butonu    -> 1 koltuk ister
;       * BISIKLET butonu -> 2 koltuk ister
;   - CPU2'nin gonderdigi DOLU / BISIKLET_YOK hatlarina bakar.
;     Yer yoksa kirmizi LED yakar (turnike kilitli).
;   - Yer varsa koltuk sayisini CPU2'ye 4 fazli
;     BIDIRECTIONAL HANDSHAKE (STB / ACK) ile gonderir,
;     yesil LED yakar (turnike acik).
; =====================================================================

; ---------- Port adresleri (Basic System) ----------
IN_STAT    EQU 00h      ; IA : CPU2'den gelen hatlar (ACK, DOLU, BISIKLET_YOK)
IN_BTN     EQU 01h      ; IB : turnike butonlari
OUT_DATA   EQU 00h      ; OA : CPU2'ye giden veri (koltuk sayisi)
OUT_CTRL   EQU 01h      ; OB : STB + LED'ler

; ---------- IN_BTN (IB) bitleri ----------
B_YOLCU    EQU 01h      ; bit0 : YOLCU butonu
B_BISIK    EQU 10h      ; bit4 : BISIKLET butonu
B_BUTONLAR EQU 11h      ; iki buton birlikte

; ---------- IN_STAT (IA) bitleri ----------
B_ACK      EQU 04h      ; bit2 : ACK   (CPU2 -> CPU1)
B_DOLU     EQU 08h      ; bit3 : DOLU  (CPU2 -> CPU1, bos koltuk = 0)
B_BYOK     EQU 10h      ; bit4 : BISIKLET_YOK (CPU2 -> CPU1, bos koltuk < 2)

; ---------- OUT_CTRL (OB) bitleri ----------
C_STB      EQU 01h      ; bit0 : STB (CPU1 -> CPU2, "veri hazir")
C_YESIL    EQU 02h      ; bit1 : yesil LED (turnike acik)
C_KIRMIZI  EQU 04h      ; bit2 : kirmizi LED (turnike kilitli)
C_STB_YSL  EQU 03h      ; STB + yesil LED

           ORG 0000h

; ---------- Baslangic ----------
BASLA:     LD   A,00h
           OUT  (OUT_DATA),A
           OUT  (OUT_CTRL),A        ; STB=0, LED'ler sonuk

; ---------- Ana dongu: POLLING ----------
BEKLE:     IN   A,(IN_BTN)
           AND  B_YOLCU
           JP   NZ,YOLCU            ; YOLCU butonuna basildi
           IN   A,(IN_BTN)
           AND  B_BISIK
           JP   NZ,BISIKLET         ; BISIKLET butonuna basildi
           JP   BEKLE

; ---------- Normal yolcu: 1 koltuk ----------
YOLCU:     IN   A,(IN_STAT)
           AND  B_DOLU
           JP   NZ,KILITLI          ; vapur dolu -> gecis yok
           LD   D,01h               ; D = istenen koltuk sayisi
           JP   ACK_0

; ---------- Bisikletli yolcu: 2 koltuk ----------
BISIKLET:  IN   A,(IN_STAT)
           AND  B_BYOK
           JP   NZ,KILITLI          ; 2 koltuk yok -> gecis yok
           LD   D,02h

; ---------- 4 fazli handshake ile CPU2'ye gonder ----------
ACK_0:     IN   A,(IN_STAT)         ; Faz 0: ACK'in 0 olmasini bekle
           AND  B_ACK
           JP   NZ,ACK_0
           LD   A,D
           OUT  (OUT_DATA),A        ; veriyi porta koy
           LD   A,C_STB_YSL
           OUT  (OUT_CTRL),A        ; Faz 1: STB=1 (veri hazir) + yesil LED
ACK_1:     IN   A,(IN_STAT)         ; Faz 2: CPU2 "aldim" (ACK=1) diyene kadar bekle
           AND  B_ACK
           JP   Z,ACK_1
           LD   A,C_YESIL
           OUT  (OUT_CTRL),A        ; Faz 3: STB=0, yesil LED yanik kalir
           JP   BIRAK

; ---------- Yer yok: turnike kilitli ----------
KILITLI:   LD   A,C_KIRMIZI
           OUT  (OUT_CTRL),A

; ---------- Buton birakilana kadar bekle (tek basista tek sayim) ----
BIRAK:     IN   A,(IN_BTN)
           AND  B_BUTONLAR
           JP   NZ,BIRAK
           LD   A,00h
           OUT  (OUT_CTRL),A        ; LED'leri sondur
           JP   BEKLE
