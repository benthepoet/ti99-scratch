XAS99 := /home/benh/Applications/xdt99-3.6.5/xas99.py

.PHONY: all clean

all: gfx1.bin

gfx1.bin: gfx1.asm
	$(XAS99) -R -b -L gfx1.lst -o gfx1.bin gfx1.asm

clean:
	rm -f gfx1.bin gfx1.lst gfx1.rpk