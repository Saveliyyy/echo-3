#include "calc.h"
#include <float.h>
#include <math.h>
#include <string.h>

uint32_t rnd(uint32_t state) {
    state ^= state << 13;
    state ^= state >> 17;
    return state ^ (state << 5);
}

double sum(const double *values, size_t count, double start) {
    for (size_t i = 0; i < count; ++i) start += values[i];
    return start;
}

float rsqrt(float x) {
    if (!(x > 0) || !isfinite(x)) return NAN;
    if (sizeof(float) != sizeof(uint32_t) || FLT_RADIX != 2 ||
        FLT_MANT_DIG != 24 || x < FLT_MIN) return 1.0f / sqrtf(x);
    uint32_t bits;
    memcpy(&bits, &x, sizeof bits);
    bits = UINT32_C(0x5f3759df) - (bits >> 1);
    float y;
    memcpy(&y, &bits, sizeof y);
    return y * (1.5f - (0.5f * x) * y * y);
}

int smooth(double *v, size_t n, double alpha) {
    if (!(alpha >= 0 && alpha <= 1) || (n && !v)) return 0;
    for (size_t i = 1; i < n; i++) v[i] = alpha*v[i] + (1-alpha)*v[i-1];
    return 1;
}
