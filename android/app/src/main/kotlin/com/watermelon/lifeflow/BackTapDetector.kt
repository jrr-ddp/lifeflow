package com.watermelon.lifeflow

import kotlin.math.sqrt

/**
 * Pure tap-detection state machine — no Android framework dependencies (no
 * SensorEvent, no SystemClock), so it can be driven and unit-tested with
 * plain JUnit instead of needing an instrumented/Robolectric test.
 *
 * BackTapService feeds it raw accelerometer samples plus an elapsed-time
 * value; [onSample] returns true exactly when a double-tap gesture just
 * completed. Detection is a best-effort heuristic (spike-above-rolling-
 * baseline, twice within a short window, similar force, unchanged resting
 * orientation, quiet lead-in) — there is no native OS gesture API for this,
 * so false positives/misses from normal handling are an inherent trade-off,
 * same as third-party "tap" apps on Android.
 */
class BackTapDetector(
    private val tapThreshold: Float = 4.0f, // m/s^2 above rolling baseline
    private val minPeakGapMs: Long = 60L,
    private val doubleTapMinGapMs: Long = 80L,
    private val doubleTapMaxGapMs: Long = 500L,
    private val triggerCooldownMs: Long = 1500L,
    // Rejects "set the phone down" false positives: placing it on a hard
    // surface tends to tilt it into a new resting orientation and/or
    // produce one hard impact followed by a much softer bounce, whereas a
    // deliberate tap leaves orientation basically unchanged and both taps
    // land with similar force.
    private val minOrientationCos: Float = 0.97f, // ~14 degrees
    private val maxPeakRatio: Float = 3.0f,
    // Rejects "set down on a soft surface" false positives: a bed/sofa lets
    // the phone sink in and rebound, producing two similar-force peaks in
    // the same orientation — indistinguishable from a real tap by force or
    // orientation alone. What's different is that the hand was actively
    // moving the phone through the air right up until it landed, whereas a
    // deliberate tap happens while the phone is already sitting still.
    //
    // Tuned loose on purpose: normal hand-holding has constant small tremor
    // that easily exceeds a low threshold, which made real taps register
    // inconsistently depending on how still the hand happened to be in the
    // preceding instant. This only needs to catch the much larger, sustained
    // motion of actively lowering the phone through the air onto a surface.
    private val motionThreshold: Float = 2.5f,
    private val minQuietBeforeMs: Long = 150L,
    gravityEarth: Float = 9.80665f,
) {
    private var baseline = gravityEarth

    // Slow low-pass of the raw signal — tracks device orientation (gravity
    // direction) without being perturbed by brief tap spikes.
    private var gravityX = 0f
    private var gravityY = 0f
    private var gravityZ = gravityEarth

    private var lastPeakTime = 0L
    private var firstPeakOfPairTime = 0L
    private var firstPeakDeviation = 0f
    private var orientationAtFirstPeakX = 0f
    private var orientationAtFirstPeakY = 0f
    private var orientationAtFirstPeakZ = 0f
    // Guarantees the very first cooldown/quiet check always passes, even if
    // this service happens to start within the cooldown/quiet window of
    // device boot (when elapsedRealtime() is still small) — a real 0L
    // default would otherwise block the first legitimate double-tap.
    private var lastTriggerTime = Long.MIN_VALUE / 2
    private var lastMotionTime = Long.MIN_VALUE / 2

    /** Feed one accelerometer sample; returns true exactly when a valid double-tap completes. */
    fun onSample(x: Float, y: Float, z: Float, nowMs: Long): Boolean {
        gravityX = gravityX * 0.96f + x * 0.04f
        gravityY = gravityY * 0.96f + y * 0.04f
        gravityZ = gravityZ * 0.96f + z * 0.04f

        val magnitude = sqrt(x * x + y * y + z * z)
        baseline = baseline * 0.9f + magnitude * 0.1f
        val deviation = magnitude - baseline

        // Captured before updating lastMotionTime with this sample, so it
        // reflects how long the phone was quiet *before* this moment.
        val quietBeforeMs = nowMs - lastMotionTime
        if (kotlin.math.abs(deviation) > motionThreshold) {
            lastMotionTime = nowMs
        }

        if (deviation <= tapThreshold) return false
        if (nowMs - lastPeakTime < minPeakGapMs) return false // same physical tap's ringing

        var triggered = false
        val gapFromFirst = nowMs - firstPeakOfPairTime
        if (gapFromFirst in doubleTapMinGapMs..doubleTapMaxGapMs) {
            if (nowMs - lastTriggerTime > triggerCooldownMs &&
                isSimilarForce(deviation) &&
                isSameOrientation()
            ) {
                lastTriggerTime = nowMs
                triggered = true
            }
            firstPeakOfPairTime = 0L
        } else if (quietBeforeMs >= minQuietBeforeMs) {
            // Only start a new pairing window if the phone was genuinely at
            // rest beforehand — otherwise this is a hand mid-motion (e.g.
            // lowering the phone onto a bed), not a tap on a resting phone.
            firstPeakOfPairTime = nowMs
            firstPeakDeviation = deviation
            orientationAtFirstPeakX = gravityX
            orientationAtFirstPeakY = gravityY
            orientationAtFirstPeakZ = gravityZ
        }
        lastPeakTime = nowMs
        return triggered
    }

    /** Rejects pairs where one impact was much harder than the other (a hard
     * table-set-down's impact + soft bounce, not two similar taps). */
    private fun isSimilarForce(secondDeviation: Float): Boolean {
        if (firstPeakDeviation <= 0f) return false
        val ratio = maxOf(firstPeakDeviation, secondDeviation) /
            minOf(firstPeakDeviation, secondDeviation)
        return ratio <= maxPeakRatio
    }

    /** Rejects pairs where the device's resting orientation shifted noticeably
     * between the two peaks (set down / picked up, not tapped in place). */
    private fun isSameOrientation(): Boolean {
        val dot = orientationAtFirstPeakX * gravityX +
            orientationAtFirstPeakY * gravityY +
            orientationAtFirstPeakZ * gravityZ
        val magBefore = sqrt(
            orientationAtFirstPeakX * orientationAtFirstPeakX +
                orientationAtFirstPeakY * orientationAtFirstPeakY +
                orientationAtFirstPeakZ * orientationAtFirstPeakZ,
        )
        val magAfter = sqrt(gravityX * gravityX + gravityY * gravityY + gravityZ * gravityZ)
        if (magBefore <= 0f || magAfter <= 0f) return false
        val cosAngle = dot / (magBefore * magAfter)
        return cosAngle >= minOrientationCos
    }
}
