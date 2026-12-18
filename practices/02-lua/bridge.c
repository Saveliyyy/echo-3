#include "Calc.h"
#include "calc.h"
#include <math.h>

static void invalid(JNIEnv *e) {
    jclass type = (*e)->FindClass(e, "java/lang/IllegalArgumentException");
    if (type) (*e)->ThrowNew(e, type, "invalid numeric argument");
}

JNIEXPORT jlong JNICALL Java_Calc_rnd(JNIEnv *e, jclass type, jlong state) {
    (void)type;
    if (state < 1 || state > UINT32_MAX) { invalid(e); return 0; }
    return rnd((uint32_t)state);
}

JNIEXPORT jdouble JNICALL Java_Calc_sum(JNIEnv *e, jclass type, jdoubleArray a, jdouble start) {
    (void)type;
    if (!a) { invalid(e); return 0; }
    jsize n = (*e)->GetArrayLength(e, a);
    if (!n) return start;
    double *v = (*e)->GetDoubleArrayElements(e, a, NULL);
    if (!v) return 0;
    double result = sum(v, (size_t)n, start);
    (*e)->ReleaseDoubleArrayElements(e, a, v, JNI_ABORT);
    return result;
}

JNIEXPORT jfloat JNICALL Java_Calc_rsqrt(JNIEnv *e, jclass type, jfloat x) {
    (void)type;
    float y = rsqrt(x);
    if (isnan(y)) invalid(e);
    return y;
}

JNIEXPORT jdoubleArray JNICALL Java_Calc_smooth(JNIEnv *e, jclass type, jdoubleArray a, jdouble alpha) {
    (void)type;
    if (!a || !(alpha >= 0 && alpha <= 1)) { invalid(e); return NULL; }
    jsize n = (*e)->GetArrayLength(e, a);
    jdoubleArray out = (*e)->NewDoubleArray(e, n);
    if (!out || !n) return out;
    double *v = (*e)->GetDoubleArrayElements(e, out, NULL);
    if (!v) return NULL;
    (*e)->GetDoubleArrayRegion(e, a, 0, n, v);
    if (!(*e)->ExceptionCheck(e)) smooth(v, (size_t)n, alpha);
    (*e)->ReleaseDoubleArrayElements(e, out, v, 0);
    return out;
}
