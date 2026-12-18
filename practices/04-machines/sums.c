#include <stdint.h>
__attribute__((import_module("env"), import_name("prompt"))) int32_t read_number(void);
__attribute__((import_module("env"), import_name("alert"))) void show_number(int32_t);

uint32_t S(uint32_t n) {
    return (uint32_t)((uint64_t)n * ((uint64_t)n + 1) / 2);
}

void collect(void) {
    uint32_t total = 0;
    for (;;) {
        int32_t value = read_number();
        if (value == 0) break;
        total += (uint32_t)value;
    }
    show_number((int32_t)total);
}
