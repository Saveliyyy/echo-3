#include <stddef.h>
#include <stdio.h>

#define FIELDS(X) X(char, c) X(short, s) X(double, d)
#define MEMBER(type, field) type field;
struct data { FIELDS(MEMBER) };
#define SHOW(type, field) printf(#field ": %zu\n", offsetof(struct data, field));
int main(void) {
    FIELDS(SHOW)
    return 0;
}
