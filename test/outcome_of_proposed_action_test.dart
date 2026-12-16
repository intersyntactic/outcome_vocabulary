import 'dart:convert';

import 'package:is_outcome_vocabulary/is_outcome_vocabulary.dart';
import 'package:is_node_vocabulary/is_node_vocabulary.dart';
import 'package:test/test.dart';

void main() {
  final id = EntryId.parse('ab' * 32)!;

  test('a result reads back only with the proposal it answers, exactly', () {
    final refused = outcomeOfProposedActionToJson(
      id,
      const NothingRan('why').toJson((_) => null),
    );
    expect(
      jsonEncode(refused),
      '{"proposed":"${id.hex}","result":{"kind":"nothingRan","why":"why"}}',
    );
    final back = readOutcomeOfProposedAction(jsonEncode(refused))!;
    expect(back.proposed, id);
    expect(back.result, {'kind': 'nothingRan', 'why': 'why'});
  });

  test('anything else reads as no answer to a proposal', () {
    for (final json in [
      null,
      'a line a person reads',
      {'result': null},
      {'proposed': 'nope', 'result': null},
      {'proposed': id.hex},
      {'proposed': id.hex, 'result': null, 'outcome': null},
    ]) {
      expect(
        readOutcomeOfProposedAction(jsonEncode(json)),
        isNull,
        reason: '$json',
      );
    }
    expect(readOutcomeOfProposedAction('not json'), isNull);
    expect(
      readOutcomeOfProposedAction(
        '{"proposed":"${id.hex}","result":"\\uFDD0"}',
      ),
      isNull,
      reason: 'a noncharacter',
    );
  });
}
