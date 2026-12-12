/// Integer clamping that is statically typed as `int` (num.clamp returns num).
extension IntClampX on int {
  int clampInt(int lower, int upper) {
    if (this < lower) return lower;
    if (this > upper) return upper;
    return this;
  }
}
