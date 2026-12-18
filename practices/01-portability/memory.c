#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* Isolated negative test for Memcheck. The default path is correct. */
int main(int argc, char **argv) {
    const size_t count = 8;
    unsigned char *data = calloc(count, sizeof *data);
    if (!data) return 1;
    size_t index = argc == 2 && !strcmp(argv[1], "--fault") ? count : count - 1;
    printf("last byte = %u\n", (unsigned)data[index]);
    free(data);
    return 0;
}
