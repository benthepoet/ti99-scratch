XAS99 := /home/benh/Applications/xdt99-3.6.5/xas99.py

.PHONY: all clean

all: gfx2.bin

gfx2.bin: gfx2.asm
	$(XAS99) -R -b -L gfx2.lst -o gfx2.bin gfx2.asm

clean:
	rm -f gfx2.bin gfx2.lst gfx2.rpk