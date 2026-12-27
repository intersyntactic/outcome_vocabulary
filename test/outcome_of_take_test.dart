import 'package:is_outcome_vocabulary/is_outcome_vocabulary.dart';
import 'package:test/test.dart';

void main() {
  test('a recorded outcome reads as itself, open or closed', () {
    const ran = Ran('output');
    expect(outcomeOfTake(ran, trajectoryClosed: false), same(ran));
    expect(outcomeOfTake(ran, trajectoryClosed: true), same(ran));
  });

  test('a take with no outcome reads as nothing yet while open', () {
    expect(outcomeOfTake<String>(null, trajectoryClosed: false), isNull);
  });

  test('a take with no outcome on a closed trajectory may have run', () {
    final read = outcomeOfTake<String>(null, trajectoryClosed: true);
    if (read case StoppedPartway(
      :final why,
      :final done,
      :final whatWouldFixIt,
    )) {
      expect(why, contains('may have run'));
      expect(done, isNull);
      expect(whatWouldFixIt, isNull);
      expect(read.toJson((o) => o).has('done'), isFalse);
    } else {
      fail('read as $read');
    }
  });
}
