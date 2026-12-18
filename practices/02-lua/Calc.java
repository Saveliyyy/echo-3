import java.util.Arrays;

public final class Calc {
    static { System.loadLibrary("calcjni"); }
    private Calc() {}
    public static native long rnd(long state);
    public static native double sum(double[] v, double start);
    public static native float rsqrt(float x);
    public static native double[] smooth(double[] v, double alpha);

    public static void main(String[] args) {
        double[] input = {10, 14, 8};
        if (rnd(1) != 270369 || sum(new double[]{5, 1, -3}, 0) != 3 ||
            Math.abs(rsqrt(4) - .5) >= .001 ||
            !Arrays.equals(smooth(input, .5), new double[]{10, 12, 10}) ||
            input[1] != 14 || smooth(new double[]{}, .5).length != 0)
            throw new AssertionError("native binding mismatch");
        System.out.println("Java OK: rnd=270369, sum=3, rsqrt(4)~0.5, smooth=10 12 10");
    }
}
