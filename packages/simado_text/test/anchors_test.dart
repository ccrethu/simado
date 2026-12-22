import 'package:simado_text/simado_text.dart';
import 'package:test/test.dart';

void main() {
  final anchors = Anchors([0, 10, 20], [0, 100, 400]);

  test('between two pairs the values go evenly', () {
    expect(anchors.forward(5), 50);
    expect(anchors.forward(10), 100);
    expect(anchors.forward(15), 250);
    expect(anchors.back(250), 15);
    expect(anchors.back(50), 5);
  });

  test('outside the pairs the values stay at the ends', () {
    expect(anchors.forward(-3), 0);
    expect(anchors.forward(99), 400);
    expect(anchors.back(-1), 0);
    expect(anchors.back(1000), 20);
  });

  test('pairs at the same place do not divide by nothing', () {
    final flat = Anchors([0, 5, 5, 10], [0, 50, 80, 100]);
    expect(flat.forward(5), 80);
    expect(Anchors([0, 10], [7, 7]).back(7), 0);
  });

  test('one pair is all there is', () {
    expect(Anchors([3], [9]).forward(100), 9);
  });
}
