#include <stddef.h>
#include <stdio.h>

#define FIELDS(X) X(char, c) X(short, s) X(double, d)
#define MEMBER(type, field) type field;
struct data { FIELDS(MEMBER) };
#define SHOW(type, field) do {                                           \
    size_t off = offsetof(struct data, field);                            \
    if ((const void *)&probe.field != (const void *)(start + off)) return 1;    \
    printf(#field ": %zu\n", off);                                       \
} while (0);

int main(void) {
    const struct data probe = {0};
    const unsigned char *start = (const unsigned char *)&probe;
    FIELDS(SHOW)
    return 0;
}
