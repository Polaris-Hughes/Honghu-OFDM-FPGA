# OFDM Frame TX/RX Plan

The frame layer is implemented as paired TX/RX modules so that each transmit
operation has a matching receive-side inverse.

## Current Pair

```text
TX:
  216 QAM symbols
    -> pilot/null insertion
    -> preamble insertion
    -> framed stream

RX:
  framed stream
    -> preamble removal
    -> pilot/null removal
    -> 216 QAM symbols
```

This gives an immediate loopback test:

```text
QAM input -> frame TX -> frame RX -> QAM output
```

Expected testbench:

```text
tb_ofdm_frame_loopback
```

Expected PASS:

```text
PASS: OFDM frame TX/RX loopback preserved 216 QAM symbols
```

## Current Simplification

The preamble generator currently uses a deterministic synthesizable fixture.
It is not yet the final experiment-3 preamble sequence from `preamble.coe`.

This is intentional for now:

- It avoids an additional ROM IP dependency while validating TX/RX structure.
- It lets RX preamble removal be tested as a paired inverse immediately.
- The preamble source can later be replaced by a ROM initialized from
  `preamble.coe` without changing the surrounding stream interfaces.

## Mapping

Pilot/null insertion follows the original experiment-3 logic:

- Null bins: `0..7`, `124..132`, `249..255`
- Pilot bins: indexes whose low nibble is `8`, excluding null bins
- Data bins: all remaining bins

This maps 216 QAM data symbols into 256 frequency-domain bins.

