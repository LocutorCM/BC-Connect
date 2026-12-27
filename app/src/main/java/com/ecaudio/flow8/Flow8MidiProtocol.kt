package com.ecaudio.flow8

/** MIDI map transcribed from SpotlightKid/flow8-web-midi-control (MIT). */
internal object Flow8MidiProtocol {
    const val FADER = 7
    const val MUTE = 5
    const val SOLO = 6
    const val GAIN = 8
    const val LOW_CUT = 9
    const val COMPRESSOR = 11
    const val PAN = 10
    const val EQ_LOW = 1
    const val EQ_LOW_MID = 2
    const val EQ_HIGH_MID = 3
    const val EQ_HIGH = 4
    const val SEND_MON1 = 14
    const val SEND_MON2 = 15
    const val SEND_FX1 = 16
    const val SEND_FX2 = 17
    const val PHANTOM_48V = 12

    const val MAIN_BUS_CHANNEL = 8
    const val MON1_BUS_CHANNEL = 9
    const val MON2_BUS_CHANNEL = 10
    const val FX1_BUS_CHANNEL = 11
    const val FX2_BUS_CHANNEL = 12
    const val FX1_CHANNEL = 14
    const val FX2_CHANNEL = 15
    const val SNAPSHOT_CHANNEL = 16

    fun controlChange(controller: Int, value: Int, midiChannel: Int): ByteArray {
        require(midiChannel in 1..16)
        require(controller in 0..127)
        require(value in 0..127)
        return byteArrayOf((0xB0 or (midiChannel - 1)).toByte(), controller.toByte(), value.toByte())
    }

    fun programChange(program: Int, midiChannel: Int): ByteArray {
        require(midiChannel in 1..16)
        require(program in 1..128)
        return byteArrayOf((0xC0 or (midiChannel - 1)).toByte(), (program - 1).toByte())
    }
}
