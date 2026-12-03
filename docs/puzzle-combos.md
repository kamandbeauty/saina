# Power combinations in the puzzle game (v16)

Adjacent power pieces are combined by swapping them. Each pair is spent once, as part of a single move.

| Pair | Initial board effect |
| --- | --- |
| Rocket + rocket | One row and one column centered on the destination of the swap, regardless of both rockets' original orientations. |
| Bomb + rocket | Three rows and three columns centered on the destination; the footprint is clipped at the board edge. |
| Bomb + bomb | A full-board wave. The existing fire is masked to the removed cells. |
| Kite + bomb or rocket | Both power pieces fly to one eligible quest tile selected among outstanding targets. A single local 3×3 bomb hits there; the original two specials do not separately activate. |

Only the actual hit cells can receive flame. Holes, crates, ice, keys, locks, trays, and other special pieces struck by the effect use the usual board rules. The targeted landing is chosen without mutating the gameplay random stream, and the same plan runs after the flight that produced its preview. Unrelated power pairs retain their existing behavior.
