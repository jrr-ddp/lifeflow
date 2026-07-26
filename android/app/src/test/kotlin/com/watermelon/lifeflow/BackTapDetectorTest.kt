package com.watermelon.lifeflow

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class BackTapDetectorTest {

    private val restingZ = 9.81f

    @Test
    fun `two similar taps within the timing window trigger`() {
        val detector = BackTapDetector()

        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 600L)) // tap 1
        assertFalse(detector.onSample(0f, 0f, restingZ, 620L)) // settle
        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 750L)) // tap 2 (150ms later) — pending
        assertFalse(detector.onSample(0f, 0f, restingZ, 800L)) // still inside confirmation window
        assertTrue(detector.onSample(0f, 0f, restingZ, 1200L)) // confirmed quiet afterward
    }

    @Test
    fun `a single tap alone never triggers`() {
        val detector = BackTapDetector()

        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 600L))
        assertFalse(detector.onSample(0f, 0f, restingZ, 620L))
        assertFalse(detector.onSample(0f, 0f, restingZ, 900L))
        assertFalse(detector.onSample(0f, 0f, restingZ, 1200L))
    }

    @Test
    fun `taps too far apart are treated as two separate singles`() {
        val detector = BackTapDetector()

        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 600L)) // tap 1
        assertFalse(detector.onSample(0f, 0f, restingZ, 620L))
        // 600ms later — past the 500ms max double-tap window.
        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 1200L))
    }

    @Test
    fun `rapid re-spike from the same physical tap is debounced`() {
        val detector = BackTapDetector()

        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 600L)) // tap 1
        // 30ms later — within the 60ms same-tap ringing window, ignored.
        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 630L))
        // A real second tap 150ms after the original peak still triggers,
        // once the confirmation window passes quietly.
        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 750L))
        assertTrue(detector.onSample(0f, 0f, restingZ, 1200L))
    }

    @Test
    fun `cooldown blocks an immediate second trigger`() {
        val detector = BackTapDetector()

        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 600L))
        assertFalse(detector.onSample(0f, 0f, restingZ, 620L))
        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 750L))
        assertTrue(detector.onSample(0f, 0f, restingZ, 1200L)) // first trigger confirms

        // Another valid-looking pair well within the 1500ms cooldown
        // (measured from the original trigger at 750L), fed after the first
        // pair's own confirmation has already resolved at 1200L.
        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 1300L))
        assertFalse(detector.onSample(0f, 0f, restingZ, 1320L))
        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 1450L))
    }

    @Test
    fun `orientation change between peaks rejects a set-down-then-pickup false positive`() {
        val detector = BackTapDetector()

        // Resting face-up, then a tap.
        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 600L))
        assertFalse(detector.onSample(0f, 0f, restingZ, 610L))

        // Device reorients from lying flat (gravity on Z) to on its side
        // (gravity on X) — simulates being set down/picked up in between.
        var t = 611L
        repeat(70) {
            detector.onSample(restingZ, 0f, 0f, t)
            t += 1L
        }

        // A second spike that would otherwise complete the pair (good timing,
        // similar force) but the resting orientation has clearly changed.
        assertFalse(detector.onSample(restingZ + 6f, 0f, 0f, t + 4L))
    }

    @Test
    fun `mismatched force between peaks rejects a hard-impact-then-soft-bounce false positive`() {
        val detector = BackTapDetector()

        // A hard impact (e.g. set down firmly on a table)...
        assertFalse(detector.onSample(0f, 0f, restingZ + 18f, 600L))
        // A few resting samples so the rolling baseline relaxes back down —
        // otherwise the softer second bump would fail the plain threshold
        // check instead of the force-ratio check this test targets.
        assertFalse(detector.onSample(0f, 0f, restingZ, 610L))
        assertFalse(detector.onSample(0f, 0f, restingZ, 620L))
        assertFalse(detector.onSample(0f, 0f, restingZ, 630L))
        assertFalse(detector.onSample(0f, 0f, restingZ, 640L))
        assertFalse(detector.onSample(0f, 0f, restingZ, 650L))
        // ...followed by a much softer bounce: clears the absolute threshold
        // on its own, but its force is under a third of the first impact's.
        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 700L))
    }

    @Test
    fun `setting the phone down on a soft surface does not trigger`() {
        val detector = BackTapDetector()

        // The hand lowering the phone through the air — sustained motion
        // clearly above ordinary hand tremor, right up until it lands.
        assertFalse(detector.onSample(0f, 0f, restingZ + 4f, 500L))
        assertFalse(detector.onSample(0f, 0f, restingZ + 4f, 550L))

        // Landing on a soft surface: sinks in and rebounds quickly — two
        // peaks of similar force, same orientation, well within double-tap
        // timing. Unlike a genuine tap, neither one had a quiet lead-in.
        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 600L))
        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 700L))
    }

    @Test
    fun `brief incidental hand tremor shortly before a tap does not block it`() {
        val detector = BackTapDetector()

        // Ordinary hand-holding jitter — small, well under the "actively
        // moving the phone" threshold, so it must not count as motion.
        assertFalse(detector.onSample(0f, 0f, restingZ + 2f, 400L))

        // A deliberate double-tap 200ms later still registers normally.
        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 600L))
        assertFalse(detector.onSample(0f, 0f, restingZ, 620L))
        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 750L))
        assertTrue(detector.onSample(0f, 0f, restingZ, 1200L))
    }

    @Test
    fun `two deliberate taps of comparable force still trigger despite some variance`() {
        val detector = BackTapDetector()

        assertFalse(detector.onSample(0f, 0f, restingZ + 5f, 600L))
        assertFalse(detector.onSample(0f, 0f, restingZ, 620L))
        // Second tap a bit stronger, but well within the similar-force ratio.
        assertFalse(detector.onSample(0f, 0f, restingZ + 7f, 780L))
        assertTrue(detector.onSample(0f, 0f, restingZ, 1230L))
    }

    @Test
    fun `candidate callback fires immediately, well before the confirmed trigger`() {
        var candidateFiredAt = -1L
        val detector = BackTapDetector(onCandidateAccepted = { candidateFiredAt = 750L })

        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 600L))
        assertFalse(detector.onSample(0f, 0f, restingZ, 620L))
        assertFalse(detector.onSample(0f, 0f, restingZ + 6f, 750L)) // candidate accepted here
        assertTrue(candidateFiredAt == 750L)
        assertTrue(detector.onSample(0f, 0f, restingZ, 1200L)) // confirmed later
    }

    @Test
    fun `walking with the phone in a pocket never triggers`() {
        val detector = BackTapDetector()

        // Each stride bounces the phone twice in the pocket (impact + settle)
        // — same orientation, similar force, valid double-tap timing — with
        // a genuine quiet gap to the next stride. Only the very first stride
        // could even be mistaken for an isolated pair; every stride after it
        // has a recent-enough prior peak to be rejected outright, and the
        // first one's pending confirmation gets cancelled by the next
        // stride's opening bounce before it can fire.
        var t = 1000L
        var everTriggered = false
        repeat(8) {
            everTriggered = everTriggered || detector.onSample(0f, 0f, restingZ + 6f, t)
            everTriggered = everTriggered || detector.onSample(0f, 0f, restingZ + 6f, t + 150L)
            t += 550L
        }
        // Flush the confirmation window after the last stride too.
        everTriggered = everTriggered || detector.onSample(0f, 0f, restingZ, t + 500L)

        assertFalse(everTriggered)
    }
}
