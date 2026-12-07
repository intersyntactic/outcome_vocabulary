# Changelog

## 0.3.0

- **Breaking:** an outcome whose `kind` is `refused` no longer reads; it
  is refused on `kind` like any other unknown kind.
- **Breaking:** a `ran` with no `output` key is refused on `output`. It
  used to reach the output decoder as null, so a decoder that accepts null
  read it as a finished run with a null output.
- `Outcome.fromJson` given something that is not a JSON object throws
  `FormatException('an outcome is a JSON object')`, without the value it
  was given.

## 0.2.0

- **Breaking:** `encodeOutcome` / `decodeOutcome` are gone. An `Outcome`
  turns into JSON with its own `toJson(outputToJson)` and back with
  `Outcome.fromJson(json, outputFromJson)`. The JSON it writes is the same
  as 0.1.0's, so anything recorded still reads back.
- **Breaking:** the decoder refuses a key that kind of outcome does not
  have, such as a misspelt `whyy` or a `done` on a `nothingRan`, with a
  `JsonFieldException` naming it. 0.1.0 ignored such keys. An error inside
  the output names its path from the outcome: `output.text`.
- **Breaking:** `ProgramMessage` (`Reported`, `Finished`) and
  `encodeProgramMessage` / `decodeProgramMessage` are gone, with the driver
  sockets they framed. The airlock still uses them, and every dependent
  shares the airlock's build directly or through a vocabulary it uses, so
  each stays on 0.1 until the airlock is off sockets.
- `NothingRan`'s doc says when a driver may answer it: only if nothing it
  did before stopping is still in the world; otherwise it undoes that
  first or answers `StoppedPartway`.
- Depends on `checked_json` ^0.5.0.

## 0.1.0

- `Outcome` (`Ran`, `NothingRan`, `StoppedPartway`), with
  `encodeOutcome` / `decodeOutcome`, moved unchanged from `is_effects`
  0.20.0. Its JSON is the same, so anything recorded still reads back.
- `ProgramMessage` (`Reported`, `Finished`), moved from `is_effects` and
  now generic over what is reported as well as the outcome:
  `ProgramMessage<P, O>`. Each action's own vocabulary names its report,
  such as a program's `Printed` line or a model's `ReplyArriving` piece, so
  a driver can only report the kind its action has. `encodeProgramMessage`
  / `decodeProgramMessage` take the report's codec too. The JSON is the
  same as long as each report keeps its own `kind`.
