# Interface Contract Draft

This is a draft contract for the final link. It is expected to change as the
documents and modules are checked in detail.

## Common AXI4-Stream Rules

- All stream signals are synchronous to `clk` unless the stage is explicitly a
  clock-domain crossing boundary.
- Reset is active-low: `rst_n`.
- A transfer occurs only when `tvalid && tready` is true on a rising clock edge.
- A source must keep `tdata`, `tlast`, and sideband information stable while
  `tvalid` is high and `tready` is low.
- A sink may apply backpressure by lowering `tready`.
- Stages should not drop or duplicate transfers during backpressure.

## Draft Data Widths

| Boundary | Draft width | Meaning |
| --- | ---: | --- |
| Input source to LDPC encoder | 8 | Payload bytes or packed source bits |
| LDPC encoder output | 8 | Encoded bits packed as bytes |
| QAM mapper output | 32 | Complex QAM sample, draft `{imag[15:0], real[15:0]}` |
| Pilot/preamble output | 32 | Complex frequency-domain sample |
| IFFT/CP output | 32 | Complex time-domain sample |
| AD9361/baseband boundary | 32 | Complex sample, clock-domain crossing likely needed |
| FFT/equalizer output | 32 | Complex equalized constellation sample |
| Soft decision output | 48 | Six 8-bit soft values for one 64QAM symbol |
| LDPC decoder output | 8 | Decoded payload bytes or packed bits |

## Open Questions

- Does `tlast` mark an LDPC block, OFDM symbol, complete frame, or another unit?
- What is the exact LDPC block size and byte packing at the integration level?
- Is 64QAM input grouping MSB-first or LSB-first?
- What exact Q format should be used for normalized 64QAM samples?
- Should complex samples always use `{imag, real}` to match Xilinx IP convention?
- What FFT scaling schedule should be used to avoid overflow while preserving EVM?
- How should synchronization and equalization latency be reported and compensated?
- What soft-decision sign convention does the selected LDPC decoder expect?
- Where exactly should the AD9361 asynchronous FIFO boundary sit?

