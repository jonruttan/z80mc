PROG_NAME=cd
PROG_ORIG=100
DATA_ORIG=2000

LDFLAGS=/N/Y/E

CPM = @[ -x ./bin/cpm ] && ./bin/cpm || cpm

FILES = Makefile \
	cd.mac

OBJS =	cd.rel

COMMA := ,
EMPTY :=
SPACE := $(EMPTY) $(EMPTY)

NAMES = $(subst $(SPACE),$(COMMA),$(OBJS:.rel=))

all: $(PROG_NAME).com

$(PROG_NAME).com: $(OBJS)
	$(CPM) bin/l80 /P:$(PROG_ORIG),/D:$(DATA_ORIG),$(NAMES),$(PROG_NAME)$(LDFLAGS)

$(OBJS): %.rel : %.mac
	$(CPM) bin/m80 =$<

cd.rel:		cd.mac

clean:
	rm -f $(PROG_NAME).com *.rel *.prn *.sym *~

tar:
	tar -zcf $(PROG_NAME).tgz $(FILES)

files:
	@echo $(FILES)

difflist:
	@for f in $(FILES); do git diff --quiet $$f >/dev/null || echo $$f; done

run: $(PROG_NAME).com
	$(CPM) $(PROG_NAME)
