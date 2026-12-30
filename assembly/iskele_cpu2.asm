; =====================================================================
;  VAPUR ISKELESI TURNIKE SISTEMI  -  CPU2 : ISKELE / VAPUR KONTROLCUSU
;  DMC8 Assembly (DEEDS)
; ---------------------------------------------------------------------
;  Gorevi:
;   - Vapurdaki bos koltuk sayisini tutar (B registeri) ve
;     7-segment gostergede gosterir.
;   - CPU1'den gelen koltuk istegini (1 ya da 2) BIDIRECTIONAL
;     HANDSHAKE (STB / ACK) ile alir, sayactan duser.
;   - Bos koltuk 0 ise DOLU, 2'den az ise BISIKLET_YOK hattini
;     CPU1'e bildirir (turnike kilidi).
;   - "Kalkis" butonuna basilinca vapur kalkmis sayilir,
;     sayac kapasiteye geri doner.
;   - STB ve kalkis butonu POLLING ile okunur.
; =====================================================================

; ---------- Port adresleri (Basic System) ----------
IN_DATA    EQU 00h      ; IA : CPU1'den gelen veri (koltuk sayisi)
IN_CTRL    EQU 01h      ; IB : STB (CPU1 -> CPU2)
IN_KALK    EQU 03h      ; ID : KALKIS butonu
OUT_CTRL   EQU 01h      ; OB : ACK, DOLU, BISIKLET_YOK
OUT_DISP   EQU 02h      ; OC : 7-segment gosterge (0-9)

; ---------- Giris bitleri ----------
I_STB      EQU 01h      ; IB bit0 : STB (CPU1 -> CPU2)
I_KALKIS   EQU 01h      ; ID bit0 : vapur KALKIS butonu

; ---------- OUT_CTRL bitleri ----------
O_ACK      EQU 01h      ; bit0 : ACK  (CPU2 -> CPU1)
O_DOLU     EQU 02h      ; bit1 : DOLU (bos koltuk = 0)
O_BYOK     EQU 04h      ; bit2 : BISIKLET_YOK (bos koltuk < 2)

KAPASITE   EQU 09h      ; vapur kapasitesi (tek haneli gosterge icin 9)

; ---------- Register kullanimi ----------
;   B : bos koltuk sayisi
;   C : OUT_CTRL icin hesaplanan durum bitleri (ACK haric)
;   D : gelen koltuk istegi (gecici)
;   E : ACK biti (0 ya da O_ACK)

           ORG 0000h

; ---------- Baslangic ----------
BASLA:     LD   B,KAPASITE
           LD   E,00h
           JP   GUNCELLE

; ---------- Ana dongu: POLLING ----------
DONGU:     IN   A,(IN_CTRL)
           AND  I_STB
           JP   NZ,AL               ; CPU1 veri gonderiyor
           IN   A,(IN_KALK)
           AND  I_KALKIS
           JP   NZ,KALKIS           ; vapur kalkti
           JP   DONGU

; ---------- Vapur kalkti: sayaci sifirla ----------
KALKIS:    LD   B,KAPASITE
K_BIRAK:   IN   A,(IN_KALK)         ; buton birakilana kadar bekle
           AND  I_KALKIS
           JP   NZ,K_BIRAK
           LD   E,00h
           JP   GUNCELLE

; ---------- Handshake: veriyi al ----------
AL:        IN   A,(IN_DATA)         ; istenen koltuk sayisi (1 ya da 2)
           AND  03h                 ; sadece bagli olan bit0-bit1 kullanilir
           LD   D,A
           LD   A,B
           SUB  D                   ; bos = bos - istenen
           JP   C,AL_SON            ; guvenlik: yetersiz yer, sayaci bozma
           LD   B,A
AL_SON:    LD   E,O_ACK             ; guncellemeden sonra ACK=1 verilecek

; ---------- Gostergeyi ve durum hatlarini guncelle ----------
GUNCELLE:  LD   A,B
           OUT  (OUT_DISP),A        ; bos koltuk sayisini goster
           LD   C,00h
           LD   A,B
           CP   02h
           JP   NC,G_DOLU           ; B >= 2 ise bisiklet icin yer var
           LD   C,O_BYOK            ; B < 2  -> BISIKLET_YOK
G_DOLU:    LD   A,B
           CP   00h
           JP   NZ,G_CIKIS
           LD   A,C
           OR   O_DOLU              ; B = 0  -> DOLU
           LD   C,A
G_CIKIS:   LD   A,C
           OR   E                   ; gerekiyorsa ACK bitini ekle
           OUT  (OUT_CTRL),A
           LD   A,E
           CP   00h
           JP   Z,DONGU             ; handshake yoksa ana donguye don

; ---------- Handshake: CPU1'in STB'yi birakmasini bekle ----------
STB_0:     IN   A,(IN_CTRL)
           AND  I_STB
           JP   NZ,STB_0
           LD   A,C
           OUT  (OUT_CTRL),A        ; ACK=0, durum bitleri korunur
           LD   E,00h
           JP   DONGU
