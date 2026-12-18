#ifndef CALC_H
#define CALC_H
#include <stddef.h>
#include <stdint.h>
uint32_t rnd(uint32_t state);
double sum(const double *values, size_t count, double start);
float rsqrt(float x);
int smooth(double *values, size_t count, double alpha);
#endif
