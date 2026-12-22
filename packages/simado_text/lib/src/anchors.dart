/// Pairs of values that belong together, in rising order: here the lines
/// of a text and the heights they are shown at. Between two pairs the
/// values go evenly from one to the other; outside them they stay at the
/// first or last pair.
class Anchors {
  Anchors(this.from, this.to)
    : assert(from.length == to.length),
      assert(from.isNotEmpty);

  final List<double> from;
  final List<double> to;

  /// The [to] value that belongs to [value] of [from].
  double forward(double value) => _map(value, from, to);

  /// The [from] value that belongs to [value] of [to].
  double back(double value) => _map(value, to, from);

  static double _map(double value, List<double> xs, List<double> ys) {
    if (value <= xs.first) return ys.first;
    if (value >= xs.last) return ys.last;
    // The last pair that is not after the value.
    var low = 0;
    var high = xs.length - 1;
    while (high - low > 1) {
      final middle = (low + high) ~/ 2;
      if (xs[middle] <= value) {
        low = middle;
      } else {
        high = middle;
      }
    }
    final span = xs[high] - xs[low];
    if (span <= 0) return ys[low];
    return ys[low] + (ys[high] - ys[low]) * (value - xs[low]) / span;
  }
}
