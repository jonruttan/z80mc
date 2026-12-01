;======================================================================
; help.asm - the calculator's help text and its manual.  nohelp.asm
; stands in for this file where the text is not there.
;======================================================================

; How to use it all: each is text, read as help is.
M_HELP		DB	9
		ITM	K_HLP,HT_START,HT_START,"StArt "
		ITM	K_HLP,HT_KEYS,HT_KEYS,"hEYS  "
		ITM	K_HLP,HT_TYPE,HT_TYPE,"tYPinG"
		ITM	K_HLP,HT_BASE,HT_BASE,"bASES "
		ITM	K_HLP,HT_STAC,HT_STAC,"StACh "
		ITM	K_HLP,HT_TREE,HT_TREE,"trEE  "
		ITM	K_HLP,HT_REAL,HT_REAL,"rEALS "
		ITM	K_HLP,HT_FLAG,HT_FLAG,"FLAGS "
		ITM	K_HLP,HT_REC,HT_REC,"rECord"


HL_H		DB	"h  HEX",0,"tYPE 0-F",0,"F8 F2 bASE",0,"d MorE HELP",0,0
HL_U		DB	"u  unSiGnEd",0,"tYPE 0-9",0,"E tEnS 1E4",0,"F Point: rEAL",0,"A Add b Sub",0,"C Prod d div",0,"F8 F2 bASE",0,"d MorE HELP",0,0
HL_D		DB	"d  SiGnEd",0,"tYPE 0-9",0,"E SiGn",0,"EE tEnS 1EE4",0,"F Point: rEAL",0,"A Add b Sub",0,"C Prod d div",0,"F8 F2 bASE",0,"d MorE HELP",0,0
HL_B		DB	"b  binArY",0,"tYPE 0 1",0,"4 6 MoVE to",0,"A nibbLE",0,"bitS Go in",0,"tHErE",0,"F4 rub out",0,"F8 F2 bASE",0,"d MorE HELP",0,0
HL_R		DB	"r  rEAL",0,"0-9 F Point",0,"E SiGn",0,"EE EXPonEnt",0,"tHEn E turnS",0,"tHE SiGnS",0,"A Add b Sub",0,"C Prod d div",0,"F4 F6 SLidE",0,"F8 F2 bASE",0,"d MorE HELP",0,0
HL_O		DB	"o  oCtAL",0,"bYtE bY bYtE",0,"377 377",0,"F8 F2 bASE",0,"d MorE HELP",0,0
HL_F		DB	"F  FLAGS",0,"S 2 h P n C",0,"C FLiPS CArrY",0,"F8 F2 bASE",0,"d MorE HELP",0,0
HL_C		DB	"C  CHAr",0,"LoU bYtE",0,"itS CodE And",0,"CHArACtEr",0,"F8 F2 bASE",0,"d MorE HELP",0,0
HL_I		DB	"i  inStruCtion",0,"X AS An oPCodE",0,"And itS bYtE",0,"Jr GoES FroM Y",0,"F4 F6 SLidE",0,"F8 F2 bASE",0,"d MorE HELP",0,0
HL_Q		DB	"q  8.8 FiXEd",0,"16 bit onLY",0,"tYPE 0-9",0,"F Point E SiGn",0,"1 F 5 iS 0180",0,"A Add b Sub",0,"C Prod d div",0,"in 8.8",0,"F8 F2 bASE",0,"d MorE HELP",0,0

H_ARITH		DB	"AritHnEtiC",0,"6 GoES in",0,0
H_LOGIC		DB	"LoGiC",0,"6 GoES in",0,0
H_SHIFT		DB	"SHiFt And",0,"rotAtE",0,0
H_BIT		DB	"bitS",0,"6 GoES in",0,0
H_CARRY		DB	"uSE thE",0,"CArrY FLAG",0,0
H_BLOC		DB	"A bLoCh oF",0,"nEnorY",0,0
H_DBL		DB	"doubLE",0,"uidth",0,0
H_CONV		DB	"ConVErSionS",0,0
H_HELP		DB	"HoU to uSE",0,"ALL oF it",0,0
HT_START	DB	"CALC iS rPn",0,"tYPE A nuMbEr",0,"Fd EntEr",0,"tYPE AnotHEr",0
		DB	"F5 trEE",0,"2 d d: Add",0,"or on dEC: A",0,"AnSuEr in X",0,"F7 HELP on",0
		DB	"AnYtHinG",0
		DB	0
HT_KEYS		DB	"PLAin: diGitS",0,"Fd EntEr",0,"F5 trEE oF oPS",0,"FA AGAin",0
		DB	"F3 undo",0,"Fb CLEAr X",0,"tuiCE: ALL",0,"F8 F2 bASE",0
		DB	"F4 F6 SLidE",0,"F4 rub out",0,"F7 HELP",0,"F9 rECord",0
		DB	"FE Monitor",0
		DB	0
HT_TYPE		DB	"HEX 0-F",0,"bin 0 1 4 6",0,"oct 0-7",0,"dEC SiGnEd rEAL:",0
		DB	"0-9",0,"F Point",0,"E SiGn",0,"EE tEnS 1EE4",0
		DB	"EEE 1E-4 rEAL",0,"E on A nuMbEr",0,"CHAnGES SiGn",0,"A Add b Sub",0
		DB	"C Prod d div",0,"F Point on dEC",0,"MAhES A rEAL",0,"on FLAGS CHAr",0
		DB	"FiXEd A diGit",0,"GoES to tHE",0,"LASt bASE",0
		DB	0
HT_BASE		DB	"F8 F2 turn",0,"HEX dEC CHAr",0,"bin SiGnEd inSt",0,"oct FLAGS",0
		DB	"FiXEd 8.8 rEAL",0,"LEFt LEttEr",0,"nAMES it",0,"bin: 4 6 MoVE",0
		DB	"nEXt nibbLE",0,"or trEE: bASE",0
		DB	0
HT_STAC		DB	"16 nuMbErS",0,"X iS SHoun",0,"Y bELou it",0,"EntEr LiFtS",0
		DB	"oPS tAhE Y X",0,"trEE: StAC",0,"LooK SEES ALL",0,"SuAP droP roLL",0
		DB	"LASt: X bEForE",0,"CLr CLEAr",0
		DB	0
HT_TREE		DB	"F5 oPEnS it",0,"uHErE You",0,"LEFt it",0,"8 2 uP doun",0
		DB	"6 or d in",0,"4 or b out",0,"d or 5 doES",0,"7 HELP on it",0
		DB	"F LEAVES",0
		DB	0
HT_REAL		DB	"r LinE: rEAL",0,"16 diGitS",0,"F4 F6 SLidE",0,"uord And rEAL",0
		DB	"MAhE A rEAL",0,"trEE: SCi",0,"ConSt Conv",0,"SEt: AnGLE",0
		DB	"dEG or rAd",0,"Conv: int",0,"bACh to uord",0
		DB	0
HT_FLAG		DB	"LAMP 4 CArrY",0,"LAMP 3 ZEro",0,"F LinE ALL",0,"S Z H P n C",0
		DB	"tHE Z80 itSELF",0,"SEtS tHEM",0,"trEE: CArrY",0,"AdC SbC CP",0
		DB	"SCF CCF",0
		DB	0
HT_REC		DB	"F9 StArtS",0,"hEYS ArE hEPt",0,"F9 StoPS",0,"FA PLAYS",0
		DB	"64 hEYS",0,"F3 undoES",0
		DB	0
H_SCI		DB	"SCiEnCE",0,"on rEALS",0,0
H_SIN		DB	"SinE oF X",0,"SEt AnGLE",0,0
H_COS		DB	"CoSinE oF X",0,"SEt AnGLE",0,0
H_TAN		DB	"tAnGEnt oF X",0,"SEt AnGLE",0,0
H_ASIN		DB	"AnGLE uHoSE",0,"SinE iS X",0,0
H_ACOS		DB	"AnGLE uHoSE",0,"CoSinE iS X",0,0
H_ATAN		DB	"AnGLE uHoSE",0,"tAnGEnt iS X",0,0
H_ROOT		DB	"SQuArE root",0,"oF X",0,0
H_SQR		DB	"X tiMES X",0,0
H_RECIP		DB	"1 oVEr X",0,0
H_RAISE		DB	"Y to tHE X",0,0
H_LN		DB	"LoG oF X",0,"bASE E",0,0
H_LOG		DB	"LoG oF X",0,"bASE 10",0,0
H_ETO		DB	"E to tHE X",0,0
H_10TO		DB	"10 to tHE X",0,0
H_FACT		DB	"X FACtoriAL",0,"0 to 170",0,0
H_FRAC		DB	"X AFtEr",0,"tHE Point",0,0
H_INT		DB	"rEAL to uord",0,"touArd 0",0,0
H_REAL		DB	"uord to rEAL",0,"SiGnEd on d",0,0
H_CANG		DB	"AnGLES",0,0
H_D2R		DB	"dEGrEES",0,"to rAdiAnS",0,0
H_R2D		DB	"rAdiAnS",0,"to dEGrEES",0,0
H_CTEMP		DB	"tEMPErAturE",0,0
H_C2F		DB	"CELSiuS to",0,"FAHrEnHEit",0,0
H_F2C		DB	"FAHrEnHEit",0,"to CELSiuS",0,0
H_CLEN		DB	"LEnGtH",0,0
H_IN2CM		DB	"inCHES",0,"to Cm",0,0
H_CM2IN		DB	"Cm to",0,"inCHES",0,0
H_CTIME		DB	"tiME At",0,"4 MHZ",0,0
H_T2US		DB	"t StAtES to",0,"MiCroSEC",0,0
H_US2T		DB	"MiCroSEC to",0,"t StAtES",0,0
H_BAUDUS	DB	"bAud to",0,"uS A bit",0,0
H_CBCD		DB	"dECiMAL in",0,"HEX diGitS",0,0
H_CIEEE		DB	"A rEAL And",0,"itS bYtES",0,0
H_BITS		DB	"rEAL AS A",0,"SinGLE: tuo",0,"uordS",0,"HiGH in X",0,0
H_FLOAT		DB	"tuo uordS,",0,"A SinGLE,",0,"to A rEAL",0,0
H_KMATH		DB	"nuMbErS",0,0
H_KPHYS		DB	"nAturE",0,0
H_KPI		DB	"3.14159265",0,0
H_KE		DB	"2.71828183",0,0
H_KRT2		DB	"1.41421356",0,0
H_KLN2		DB	"0.69314718",0,0
H_KPHI		DB	"1.61803399",0,"GoLdEn",0,0
H_KC		DB	"LiGHt M/S",0,"299792458",0,0
H_KG		DB	"9.80665",0,"M/S/S",0,0
H_KQ		DB	"1.602176634E-19",0,"CouLoMb",0,0
H_KCLOC		DB	"4000000 HZ",0,0
H_KTICMS	DB	"1.024 MS",0,"A tiCh",0,0
H_ANG		DB	"AnGLES in",0,"dEG or rAd",0,0
H_CONST		DB	"ConStAntS",0,"oF thE CArd",0,0
H_STAC		DB	"thE StACh",0,0
H_MEM		DB	"PEEh And",0,"PohE",0,0
H_SET		DB	"SEttinGS",0,0
H_SWAP		DB	"X And Y",0,"SuAPPEd",0,0
H_BASE		DB	"X in HEX dEC",0,"bin oct ...",0,"or F8 F2",0,0
H_SIZE		DB	"uord SiZE",0,"16 or 8 bit",0,0
H_ADD		DB	"Y + X",0,"8  Add A,X",0,"16 Adc hL,dE",0,"C CLEAr FirSt",0,0
H_SUB		DB	"Y - X",0,"8  Sub X",0,"16 Sbc hL,dE",0,"C CLEAr FirSt",0,0
H_PROD		DB	"Y tinES X",0,"C  it did",0,"not Fit",0,"on q: 8.8",0,0
H_DIV		DB	"Y / X",0,"unSiGnEd",0,"on d: SiGnEd",0,"touArd 0",0,"on q: 8.8",0,0
H_REST		DB	"Y nod X",0,"uhAt div",0,"LEAVES",0,"on d: SiGnEd",0,0
H_NEG		DB	"0 - X",0,"8  nEG",0,0
H_ABS		DB	"X uithout",0,"itS SiGn",0,0
H_INC		DB	"X + 1",0,"16 inC hL",0,"SEtS no FLAGS",0,0
H_DEC		DB	"X - 1",0,"16 dEC hL",0,"SEtS no FLAGS",0,0
H_JREL		DB	"Y thE Jr",0,"X uhErE to",0,"thE oFFSEt",0,"Err too FAr",0,0
H_AND		DB	"Y And X",0,"h SEt",0,0
H_OR		DB	"Y or X",0,0
H_XOR		DB	"Y Xor X",0,0
H_CPL		DB	"not X",0,0
H_SLA		DB	"X LEFt 1",0,"C  bit out",0,0
H_SRA		DB	"X riGht 1",0,"hEEPS SiGn",0,0
H_SRL		DB	"X riGht 1",0,"0 in At toP",0,0
H_RLC		DB	"rotAtE LEFt",0,"C  bit out",0,0
H_RRC		DB	"rotAtE riGht",0,"C  bit out",0,0
H_RL		DB	"rotAtE LEFt",0,"thrOuGh C",0,0
H_RR		DB	"rotAtE riGht",0,"thrOuGh C",0,0
H_BITT		DB	"bit X oF Y",0,"2  it iS 0",0,0
H_SETB		DB	"Y uith",0,"bit X SEt",0,0
H_RES		DB	"Y uith",0,"bit X CLEAr",0,0
H_ONES		DB	"1 bitS in X",0,0
H_LEAD		DB	"0 bitS AboVE",0,"thE toP 1",0,0
H_TAIL		DB	"0 bitS bELou",0,"thE LoU 1",0,0
H_LEFT		DB	"X onES",0,"At thE LEFt",0,0
H_RIGHT		DB	"X onES",0,"At thE riGht",0,0
H_FLIP		DB	"bitS in",0,"rEVErSE",0,0
H_HILO		DB	"bYtES",0,"SuAPPEd",0,0
H_NIBS		DB	"LoU bYtE",0,"nibbLES",0,"SuAPPEd",0,0
H_SIGN		DB	"LoU bYtE",0,"SiGn EXtEndEd",0,0
H_ADC		DB	"Y + X + C",0,0
H_SBC		DB	"Y - X - C",0,0
H_CP		DB	"Y - X",0,"FLAGS onLY",0,0
H_DAA		DB	"dECinAL",0,"AdJuSt",0,0
H_SCF		DB	"C SEt",0,0
H_CCF		DB	"C FLiPPEd",0,0
H_SUM		DB	"Y FroN",0,"X hou nAnY",0,"bYtES AddEd",0,0
H_CRC		DB	"Y FroN",0,"X hou nAnY",0,"Crc-16",0,"XnodEn",0,0
H_DPROD		DB	"Y tinES X",0,"X  hiGh",0,"Y  LoU",0,0
H_DDIV		DB	"Y.2 / X",0,"Y hiGh",0,0
H_DREST		DB	"Y.2 nod X",0,"Y hiGh",0,0
H_TOBCD		DB	"1234 to",0,"1234h",0,0
H_FROMBCD	DB	"1234h to",0,"1234",0,0
H_KLED		DB	"thE diGitS",0,"FFE0",0,0
H_KANBAR	DB	"thE LAnPS",0,"FFE7",0,0
H_KTICS		DB	"tiCS",0,"FFF0",0,0
H_KTPA		DB	"CP/n tPA",0,"0100",0,0
H_KBDOS		DB	"CP/n bdoS",0,"0005",0,0
H_KBAUD		DB	"bAud",0,"9600",0,0
H_LOOK		DB	"uALh thE",0,"StACh",0,"d CoPiES",0,0
H_DROP		DB	"X GoES",0,0
H_ROLL		DB	"X to thE",0,"bottoN",0,0
H_LAST		DB	"X bEForE",0,"thE LASt oP",0,0
H_CLR		DB	"X  0",0,0
H_CLEAR		DB	"EnPtY",0,"StACh",0,0
H_PEEK		DB	"thE bYtE",0,"At X",0,0
H_PEEKW		DB	"tuo bYtES",0,"At X",0,0
H_POKE		DB	"Y thE PLACE",0,"X thE bYtE",0,0
H_POKEW		DB	"Y thE PLACE",0,"X LoU FirSt",0,0
