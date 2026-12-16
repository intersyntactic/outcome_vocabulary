import 'package:checked_json/checked_json.dart';
import 'package:is_node_vocabulary/is_node_vocabulary.dart';

/// The body of an outcome-of-proposed-action logbook entry, which keeps
/// what an action an agent loop proposed came to: what it ran to, or why it
/// was refused. It answers the action-proposed-by-agent-loop logbook entry
/// [proposed], and [resultAsJson] is the `Outcome` as `Outcome.toJson`
/// writes it with that program's codec. [proposed] is the id the logbook
/// gave that entry, the hash of the whole entry as the logbook keeps it,
/// never a hash of its body.
///
/// It is the one copy of what the action returned: a read's text, a
/// program's output, a site's answer, a model's reply. The loop whose
/// path's chain holds the proposal reads the result with the program it
/// proposed.
Object? outcomeOfProposedActionToJson(EntryId proposed, Object? resultAsJson) =>
    {'proposed': proposed.hex, 'result': resultAsJson};

/// [body] read back as an outcome-of-proposed-action logbook entry's body:
/// the proposal it answers and its result, which only the program that was
/// proposed can read further. Null when [body] is not exactly one, as when
/// the airlock kept the result of an action no loop proposed, or when it is
/// JSON that `JsonObject.decode` refuses, such as one holding a
/// noncharacter.
({EntryId proposed, JsonValue result})? readOutcomeOfProposedAction(
  String body,
) {
  final JsonObject json;
  try {
    json = JsonObject.decode(body);
  } on FormatException {
    return null;
  }
  if (json.keys.length != 2 || !json.has('result')) return null;
  return switch (json.raw('proposed')) {
    final String hex => switch (EntryId.parse(hex)) {
      final proposed? => (proposed: proposed, result: json.value('result')),
      null => null,
    },
    _ => null,
  };
}
