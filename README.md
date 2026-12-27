# is_outcome_vocabulary

What became of an action, whichever action it is: reading a file, running
a program, a web request, a model call.

`Outcome<O>` answers one question: did the world change? `Ran` gave an
output. `NothingRan` means the world is as it was, and says why: a driver
answers it only if nothing it did is still in the world. `StoppedPartway`
started and stopped before the end, and is never safe to retry as if
nothing ran.

`NothingRan` and `StoppedPartway` can also say what would fix the cause
(`WhatWouldFixIt`): `wait` for an overload or rate limit, `changeSetup` for
a bad key or missing permission, `changeRequest` for a request that would
fail however often it was sent, `getApproval` for an action that needs a
person's approval it doesn't have. Null means the program didn't say. It
says what to change, never that running it again is safe.

`outcome.toJson(outputToJson)` and `Outcome.fromJson(json, outputFromJson)`
carry it as JSON, the output in whatever shape its action gives it. Both
`json` and the output handed to `outputFromJson` are checked_json
`JsonValue`s, so a refusal names the whole path, from wherever the outcome
was reached: `result.output.text`. The decoder is strict: a field this kind
of outcome does not have, such as a misspelt one, is refused with a
`JsonFieldException` naming the object that holds it, never the key the
sender wrote; one that is missing or of the wrong type is refused by name.

It holds types and does nothing, and depends on nothing but `dart:core`
and [checked_json](https://pub.dev/packages/checked_json).
