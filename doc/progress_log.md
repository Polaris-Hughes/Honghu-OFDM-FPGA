# Progress Log

## 2026-06-23

### Interface Skeleton

Completed the first AXI4-Stream integration skeleton.

Verified:

- `valid/ready` propagation.
- Basic backpressure behavior.
- `tlast` can pass through the chain.
- The top-level simulation can move one packet from input to output.

### TX Frontend

Completed and verified:

```text
payload byte
  -> LDPC Encoder IP
  -> FIFO Generator IP, 24bit to 6bit
  -> 64QAM mapper
```

Verified result:

```text
Observed QAM tlast at symbol 215
PASS: real LDPC IP + real FIFO IP produced 216 QAM symbols from one 81-byte block
```

Meaning:

- One LDPC input block is 81 bytes.
- LDPC output is 1296 bits.
- 1296 bits / 6 bits per 64QAM symbol = 216 QAM symbols.
- `tlast` is asserted on QAM symbol index 215.

### LDPC/QAM No-Channel Loopback

Built the no-channel digital loopback:

```text
payload byte
  -> LDPC Encoder IP
  -> FIFO Generator IP, 24bit to 6bit
  -> 64QAM mapper
  -> 64QAM soft decision
  -> LDPC Decoder IP
  -> recovered payload byte
```

Observed simulation result before final sign/order correction:

- `sent_count = 0x51`, decimal 81.
- `recv_count = 0x51`, decimal 81.
- `err_count = 0x51`, decimal 81.
- `last_count = 1`.

Meaning:

- One complete 81-byte payload block was sent.
- One complete 81-byte payload block was recovered.
- The decoded output `tlast` appeared once at the end of the block.
- All 81 decoded bytes mismatched, so the loopback is not yet correct.
- Two alignment fixes were applied after this result:
  - Match project_2 QAM convention by negating the mapped imaginary component.
  - Match project_2 byte handoff by reversing each LDPC output byte before
    the 24bit-to-6bit FIFO and preserving the original byte ordering convention.

Final verified PASS text:

```text
Observed decoded tlast at byte 80
PASS: LDPC + FIFO + QAM + soft decision + LDPC decode recovered one 81-byte block
```

### Resource Note

For target part `xczu5eg-sfvc784-2-e`, approximate standalone IP resource use:

| Module | LUT | FF | BRAM |
| --- | ---: | ---: | ---: |
| LDPC Encoder | 14223 | 11288 | 23.5 |
| LDPC Decoder | 55720 | 59974 | 124.5 |
| Combined | 69943 | 71262 | 148.0 |

Approximate impact:

- LUT: about 60%.
- FF: about 30%.
- BRAM: about 103%.

The LDPC Decoder dominates BRAM usage. The combined Encoder + Decoder may not
fit on the selected board once the rest of the OFDM chain is added.

Future integration should keep open the option to split TX and RX into separate
builds or separate hardware validation flows:

```text
TX-only build:
  LDPC Encoder -> QAM -> OFDM TX -> AD9361 TX

RX-only build:
  AD9361 RX -> OFDM RX -> soft decision -> LDPC Decoder
```

### OFDM Frame TX/RX Loopback

Built and verified the paired OFDM frame layer:

```text
216 QAM symbols
  -> pilot/null insertion
  -> preamble insertion
  -> preamble removal
  -> pilot/data extraction
  -> 216 QAM symbols
```

Verified result:

```text
Observed extracted tlast at QAM symbol 215
PASS: OFDM frame TX/RX loopback preserved 216 QAM symbols
```

Meaning:

- The frame layer preserves the 216 QAM data symbols required by one LDPC block.
- The extracted `tlast` appears on QAM symbol index 215.
- The current preamble is a deterministic fixture, not yet the final experiment-3
  `preamble.coe` sequence.

### LDPC/QAM/Frame No-Channel Loopback

Added the next integration layer:

```text
payload byte
  -> LDPC Encoder IP
  -> FIFO Generator IP, 24bit to 6bit
  -> 64QAM mapper
  -> OFDM frame TX
  -> OFDM frame RX
  -> 64QAM soft decision
  -> LDPC Decoder IP
  -> recovered payload byte
```

New files:

- `rtl/ldpc_qam_frame_loopback.v`
- `sim/tb_ldpc_qam_frame_loopback.v`

Verified PASS text:

```text
Observed decoded tlast at byte 80
PASS: LDPC + FIFO + QAM + OFDM frame TX/RX + soft decision + LDPC decode recovered one 81-byte block
```

Meaning:

- One 81-byte payload block was sent and recovered.
- The decoded `tlast` appeared once at byte index 80.
- `err_count` was zero.
- The OFDM frame layer is now proven not to disturb the LDPC/QAM no-channel
  decoding path.

### Next Work

Next integration layer:

```text
OFDM frame TX -> IFFT/CP TX -> CP remove/FFT RX -> OFDM frame RX
```

Implemented RTL for this layer using a more accurate split:

```text
TX:
  QAM
    -> pilot/null insertion
    -> IFFT + CP
    -> preamble insertion

RX:
  preamble removal
    -> CP remove + FFT
    -> pilot/null extraction
    -> QAM
```

New files:

- `rtl/time/sync_fifo.v`
- `rtl/time/fftshift_256.v`
- `rtl/time/ifft_cp_wrapper_axis.v`
- `rtl/time/cp_remove_axis.v`
- `rtl/time/fft_wrapper_axis.v`
- `rtl/time/ofdm_time_tx_axis.v`
- `rtl/time/ofdm_time_rx_axis.v`
- `rtl/ofdm_phy_tx_axis.v`
- `rtl/ofdm_phy_rx_axis.v`
- `rtl/ofdm_phy_loopback.v`
- `rtl/ldpc_qam_phy_loopback.v`
- `sim/tb_ofdm_time_loopback_zero.v`
- `sim/tb_ldpc_qam_phy_loopback.v`

Expected PASS texts:

```text
PASS: OFDM time-domain loopback preserved one zero 256-bin symbol
```

```text
Observed decoded tlast at byte 80
PASS: LDPC + FIFO + QAM + OFDM PHY TX/RX + soft decision + LDPC decode recovered one 81-byte block
```

Keep both verification levels:

- Layer loopback: QAM symbols through IFFT/CP and FFT/CP-removal return to the
  same frequency-domain bins.
- Full loopback: payload through LDPC/QAM/frame/IFFT/CP/FFT/frame/soft-decision/
  LDPC decode returns the original 81 bytes.

Prepare for later board work:

- Split TX-only and RX-only top levels because LDPC Encoder + Decoder together
  may exceed BRAM resources.
- Keep a shared interface contract for complex sample format, `tlast`, OFDM
  frame layout, FFT scaling and AD9361 clock-domain crossing.
