#include <stdint.h>
#include <stdio.h>
#include <inttypes.h>
#include <string.h>

#define COUNT(a) (sizeof(a) / sizeof((a)[0]))

static void print_data(const char *name, const void *value, size_t length) {
    const unsigned char *p = value;
    printf("%s:", name);
    for (size_t i = 0; i < length; ++i) printf(" 0x%02x", (unsigned)p[i]);
    putchar('\n');
}

/* Explicit 32-bit little-endian wire format, independent of host int. */
static int save_to_file(const char *path, const uint32_t *a, size_t count) {
    FILE *file = fopen(path, "wb");
    if (!file) return 0;
    int ok = 1;
    for (size_t i = 0; i < count && ok; ++i) {
        uint8_t bytes[4];
        for (unsigned j = 0; j < 4; ++j) bytes[j] = (uint8_t)(a[i] >> (8 * j));
        ok = fwrite(bytes, 1, 4, file) == 4;
    }
    return fclose(file) == 0 && ok;
}

static int load_from_file(const char *path, uint32_t *a, size_t count) {
    FILE *file = fopen(path, "rb");
    if (!file) return 0;
    int ok = 1;
    for (size_t i = 0; i < count; ++i) {
        uint8_t bytes[4];
        if (fread(bytes, 1, 4, file) != 4) { ok = 0; break; }
        uint32_t word = 0;
        for (unsigned j = 0; j < 4; ++j) word |= (uint32_t)bytes[j] << (8 * j);
        a[i] = word;
    }
    ok = ok && fgetc(file) == EOF && !ferror(file);
    return fclose(file) == 0 && ok;
}

int main(int argc, char **argv) {
    if (argc != 2 && !(argc == 3 && !strcmp(argv[1], "--read"))) {
        fputs("Usage: bytes [--read] FILE\n", stderr);
        return 2;
    }
    const short s = 127;
    const uint32_t i = UINT32_C(0xaabbccdd);
    const long long ll = 42;
    const double f = 0.5;
    print_data("s", &s, sizeof s);
    print_data("i", &i, sizeof i);
    print_data("ll", &ll, sizeof ll);
    print_data("f", &f, sizeof f);
    const uint32_t source[] = {10, 1, 2, 3, 4, 5, 6, 7};
    uint32_t result[COUNT(source)];
    const char *path = argv[argc - 1];
    if ((argc == 2 && !save_to_file(path, source, COUNT(source))) ||
        !load_from_file(path, result, COUNT(result))) {
        fputs("Expected exactly eight 32-bit words in a binary file\n", stderr);
        return 1;
    }
    for (size_t k = 0; k < COUNT(result); ++k) printf("%08" PRIx32 "\n", result[k]);
    return argc == 2 && memcmp(source, result, sizeof source) != 0;
}
