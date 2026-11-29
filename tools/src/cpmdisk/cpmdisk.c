#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define APPIN		stdin
#define APPOUT		stdout
#define APPERR		stderr

#define uint8		unsigned char
#define uint16		unsigned short int

#define FMT_UINT8	"%hhu"
#define FMT_UINT16	"%hu"

#define BYTES_PER_SECTOR	128
#define RESERVED_TRACKS		2
#define ENTRY_DELETED		0xe5

/*
00E90300 1A00030700F2003F00C00010000200 = 8" SSSD 250K
ssssssss aaaabbccddeeeeffffgghhiiiijjjj

aaaa	.DW	1Ah		;SEC PER TRACK 	(26)
bb		.DB	3		;BLOCK SHIFT 	(3)
cc		.DB	7		;BLOCK MASK 	(7)
dd		.DB	0		;EXTNT MASK 	(0)
eeee	.DW	0F2H	;DISK SIZE-1 	(242)
ffff	.DW	03fh	;DIRECTORY MAX	(63)
gg		.DB	0c0h	;ALLOC0			(192)
hh		.DB	00		;ALLOC1			(0)
iiii	.DW	10h		;CHECK SIZE		(16)
jjjj	.DW	2		;OFFSET			(2)

;8"   SSSD     77*1*26*128 = 256,256      250K  OFFSET-2
 */

struct disk {
	uint8 heads;
	uint8 tracks;
	uint8 sectors;
	uint8 block_shift;
	uint8 block_mask;
	uint8 extent_mask;
	uint16 size;
	uint16 fde_max;
	uint8 alloc0;
	uint8 alloc1;
	uint16 check_size;
	uint16 offset;
	FILE *image;
};

struct fde {
	uint8 user;
	char name[8];
	char typ[3];
	uint8 extent;
	uint8 resv[2];
	uint8 recused;
	union {
		uint8 u8[16];
		uint16 u16[8];
	} abused;
};

int fdump(FILE *stream, int n)
{
	char buffer[17], *s = buffer, d;
	int c;

	while (n--) {
		c = fgetc(stream);

		if (c == EOF) {
			return 1;
		}

		*s++ = c >= 0x20 && c < 0x7f ? c & 0xff : '.';

		fprintf(APPOUT, "%02X ", c);

		d = s - buffer;

		if ((d & 0x7) == 0) {
			fputc(' ', APPOUT);
		}

		if (d == 16) {
			*s = 0;
			s = buffer;
			fputs(buffer, APPOUT);
			fputs("\n", APPOUT);
		}
	}

	return 0;
}

int display_disk(struct disk *disk)
{
	return fprintf(
		APPOUT,
		"Disk Image:\n"
		"  - heads: "FMT_UINT8"\n"
		"  - tracks: "FMT_UINT8"\n"
		"  - sectors: "FMT_UINT8"\n"
		"  - block_shift: "FMT_UINT8"\n"
		"  - block_mask: "FMT_UINT8"\n"
		"  - extent_mask: "FMT_UINT8"\n"
		"  - size: "FMT_UINT16"\n"
		"  - fde_max: "FMT_UINT16"\n"
		"  - alloc0: "FMT_UINT8"\n"
		"  - alloc1: "FMT_UINT8"\n"
		"  - check_size: "FMT_UINT16"\n"
		"  - offset: "FMT_UINT16"\n"
		,
		disk->heads,
		disk->tracks,
		disk->sectors,
		disk->block_shift,
		disk->block_mask,
		disk->extent_mask,
		disk->size,
		disk->fde_max,
		disk->alloc0,
		disk->alloc1,
		disk->check_size,
		disk->offset
	);
}

int display_fde(struct fde *fde)
{
	return fprintf(
		APPOUT,
		"  - user: "FMT_UINT8
		", name: %.8s"
		", typ: %.3s"
		", extent: "FMT_UINT8
		", resv: "FMT_UINT8", "FMT_UINT8
		", recused: "FMT_UINT8
		", abused:"
		"\n"
		,
		fde->user,
		fde->name,
		fde->typ,
		fde->extent,
		fde->resv[0], fde->resv[1],
		fde->recused
	);
}

int disk_seek_block(struct disk *disk, uint16 block)
{
	uint16 block_size = BYTES_PER_SECTOR << disk->block_shift;

	return fseek(disk->image, RESERVED_TRACKS * disk->sectors * BYTES_PER_SECTOR + block * block_size, SEEK_SET);
}

int main(int argc, char *argv[], char *env[])
{
	FILE *image;
	uint8 track = 0, sector = 1, av[31], i, j, k;
	uint16 block_size;
	struct disk disk = {
		1, 77, 26, 3, 7, 0, 242, 63, 192, 0, 16, 2, fopen("22srcimg/22src2.img", "r")
	};
	struct fde fde;

	if ( ! disk.image) {
		perror("ERROR: ");
		exit(1);
	}

	display_disk(&disk);

	block_size = BYTES_PER_SECTOR << disk.block_shift;

	bzero(av, 31);
	fseek(disk.image, disk.offset * disk.sectors * BYTES_PER_SECTOR, SEEK_SET);

	for (i = disk.fde_max; i--; ) {
		fread(&fde, sizeof(fde), 1, disk.image);

		if (fde.user == ENTRY_DELETED) {
			continue;
		}

		if (fde.extent == 0) {
			// printf("%.8s.%.3s\n", fde.name, fde.typ);
			display_fde(&fde);
		}

		for (j = 0; j < 16; j++) {
			if (fde.abused.u8[j]) {
				printf(FMT_UINT8" ", fde.abused.u8[j]);
				av[fde.abused.u8[j] >> 3] |= 1 << (7 - fde.abused.u8[j] & 7);
			}
		}

		printf("\n");
	}

	for (i = 0, k = 0; i < 31; i++) {
		for (j = 128; j; j >>= 1) {
			putchar(av[i] & j ? 'X' : '.');
		}

		if (k++ == 7) {
			k = 0;
			printf("\n");
		}
	}

	printf("\n");

	// return 0;

	// disk_seek_block(&disk, 241);
	// fdump(disk.image, block_size);
	// fdump(disk.image, /*fde.recused*/ 7 * BYTES_PER_SECTOR);

	// for (int i=2; i--; ) {
	// 	fdump(disk.image, block_size);
	// }

	fclose(disk.image);


	return 0;
}

