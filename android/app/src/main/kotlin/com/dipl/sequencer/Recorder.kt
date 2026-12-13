package com.dipl.sequencer

import android.media.AudioFormat
import android.media.AudioRecord
import android.media.AudioTimestamp
import android.media.MediaRecorder
import android.os.Build

class Recorder {
    private var record: AudioRecord? = null
    private var thread: Thread? = null
    private val samples = FloatArray(SAMPLE_RATE * MAX_SECONDS)
    private var count = 0
    private var stampFrame = -1L
    private var stampNanos = 0L

    @Volatile
    private var running = false

    fun start(): Boolean {
        if (record != null) return false

        val source = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            MediaRecorder.AudioSource.VOICE_PERFORMANCE
        } else {
            MediaRecorder.AudioSource.MIC
        }
        val minBytes = AudioRecord.getMinBufferSize(
            SAMPLE_RATE,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_FLOAT,
        )
        if (minBytes <= 0) return false

        val record = try {
            AudioRecord(
                source,
                SAMPLE_RATE,
                AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_FLOAT,
                maxOf(minBytes, SAMPLE_RATE / 5 * 4),
            )
        } catch (e: SecurityException) {
            return false
        }
        if (record.state != AudioRecord.STATE_INITIALIZED) {
            record.release()
            return false
        }

        count = 0
        stampFrame = -1L
        stampNanos = 0L
        running = true
        record.startRecording()
        this.record = record
        thread = Thread { readLoop(record) }.also { it.start() }
        return true
    }

    private fun readLoop(record: AudioRecord) {
        val timestamp = AudioTimestamp()
        while (running && count < samples.size) {
            val read = record.read(
                samples,
                count,
                minOf(READ_FRAMES, samples.size - count),
                AudioRecord.READ_BLOCKING,
            )
            if (read <= 0) break
            count += read
            if (record.getTimestamp(timestamp, AudioTimestamp.TIMEBASE_MONOTONIC) ==
                AudioRecord.SUCCESS
            ) {
                stampFrame = timestamp.framePosition
                stampNanos = timestamp.nanoTime
            }
        }
    }

    fun stop(): Map<String, Any>? {
        val record = record ?: return null
        running = false
        thread?.join(500)
        thread = null
        record.stop()
        record.release()
        this.record = null

        if (stampFrame < 0) return null
        return mapOf(
            "samples" to samples.copyOf(count),
            "sampleRate" to SAMPLE_RATE,
            "startNanos" to stampNanos - stampFrame * 1_000_000_000L / SAMPLE_RATE,
        )
    }

    companion object {
        private const val SAMPLE_RATE = 48000
        private const val MAX_SECONDS = 10
        private const val READ_FRAMES = 480
    }
}