package com.example.frontend_vocabloom

import android.media.AudioAttributes
import android.media.AudioManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale
import java.util.UUID

class MainActivity : FlutterActivity() {
    companion object {
        private const val TAG = "VocabloomTTS"
        private const val TTS_CHANNEL = "vocabloom/tts"
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var triedGoogleFallback = false

    private var activeUtteranceId: String? = null
    private var activeResult: MethodChannel.Result? = null

    private var queuedText: String? = null
    private var queuedSlow = false
    private var queuedWait = false
    private var queuedResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initTts(enginePackage = null)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, TTS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "speak" -> {
                        val text = call.argument<String>("text")?.trim().orEmpty()
                        val slow = call.argument<Boolean>("slow") ?: false
                        val wait = call.argument<Boolean>("wait") ?: false
                        if (text.isEmpty()) {
                            result.success(null)
                            return@setMethodCallHandler
                        }
                        handleSpeak(text, slow, wait, result)
                    }
                    "stop" -> {
                        handleStop()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun initTts(enginePackage: String?) {
        val listener = TextToSpeech.OnInitListener { status ->
            Log.d(TAG, "onInit status=$status engine=${enginePackage ?: "default"}")
            if (status == TextToSpeech.SUCCESS) {
                val engine = tts ?: return@OnInitListener
                engine.setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build()
                )
                val langCandidates = listOf(Locale.US, Locale.UK, Locale.ENGLISH)
                var chosenLang: Locale? = null
                for (loc in langCandidates) {
                    val res = engine.setLanguage(loc)
                    if (res != TextToSpeech.LANG_MISSING_DATA &&
                        res != TextToSpeech.LANG_NOT_SUPPORTED
                    ) {
                        chosenLang = loc
                        break
                    }
                }
                Log.d(TAG, "selected language=$chosenLang")
                engine.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                    override fun onStart(utteranceId: String?) {}

                    override fun onDone(utteranceId: String?) {
                        completeActiveIfMatching(utteranceId)
                    }

                    @Deprecated("Deprecated in Java")
                    override fun onError(utteranceId: String?) {
                        Log.w(TAG, "utterance error utteranceId=$utteranceId")
                        completeActiveIfMatching(utteranceId)
                    }

                    override fun onError(utteranceId: String?, errorCode: Int) {
                        Log.w(TAG, "utterance error code=$errorCode utteranceId=$utteranceId")
                        completeActiveIfMatching(utteranceId)
                    }

                    override fun onStop(utteranceId: String?, interrupted: Boolean) {
                        completeActiveIfMatching(utteranceId)
                    }
                })
                ttsReady = true

                val pendingText = queuedText
                val pendingResult = queuedResult
                val pendingSlow = queuedSlow
                val pendingWait = queuedWait
                queuedText = null
                queuedResult = null
                if (pendingText != null && pendingResult != null) {
                    speakNow(pendingText, pendingSlow, pendingWait, pendingResult)
                }
            } else if (!triedGoogleFallback && enginePackage == null) {
                triedGoogleFallback = true
                tts?.shutdown()
                initTts(enginePackage = "com.google.android.tts")
            } else {
                Log.e(TAG, "TTS initialization failed permanently")
                ttsReady = false
                resolveResult(queuedResult)
                queuedResult = null
                queuedText = null
            }
        }

        tts = if (enginePackage == null) {
            TextToSpeech(applicationContext, listener)
        } else {
            TextToSpeech(applicationContext, listener, enginePackage)
        }
    }

    private fun handleSpeak(
        text: String,
        slow: Boolean,
        wait: Boolean,
        result: MethodChannel.Result
    ) {
        if (!ttsReady || tts == null) {
            resolveResult(queuedResult)
            queuedText = text
            queuedSlow = slow
            queuedWait = wait
            queuedResult = result
            if (tts == null) {
                initTts(enginePackage = null)
            }
            return
        }
        speakNow(text, slow, wait, result)
    }

    private fun speakNow(
        text: String,
        slow: Boolean,
        wait: Boolean,
        result: MethodChannel.Result
    ) {
        val engine = tts
        if (engine == null) {
            result.success(null)
            return
        }

        resolveResult(activeResult)
        activeResult = null
        activeUtteranceId = null

        val utteranceId = UUID.randomUUID().toString()
        if (wait) {
            activeUtteranceId = utteranceId
            activeResult = result
        }

        engine.setSpeechRate(if (slow) 0.65f else 0.92f)
        engine.setPitch(1.0f)
        val params = Bundle().apply {
            putInt(TextToSpeech.Engine.KEY_PARAM_STREAM, AudioManager.STREAM_MUSIC)
            putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 1.0f)
        }
        val queueStatus = engine.speak(text, TextToSpeech.QUEUE_FLUSH, params, utteranceId)
        Log.d(TAG, "speak text='$text' slow=$slow status=$queueStatus")

        if (!wait) {
            result.success(null)
        } else if (queueStatus != TextToSpeech.SUCCESS) {
            activeUtteranceId = null
            activeResult = null
            result.success(null)
        }
    }

    private fun handleStop() {
        resolveResult(queuedResult)
        queuedResult = null
        queuedText = null

        resolveResult(activeResult)
        activeResult = null
        activeUtteranceId = null

        tts?.stop()
    }

    private fun completeActiveIfMatching(utteranceId: String?) {
        mainHandler.post {
            if (utteranceId != null && utteranceId == activeUtteranceId) {
                val res = activeResult
                activeResult = null
                activeUtteranceId = null
                try {
                    res?.success(null)
                } catch (_: IllegalStateException) {}
            }
        }
    }

    private fun resolveResult(result: MethodChannel.Result?) {
        if (result == null) return
        mainHandler.post {
            try {
                result.success(null)
            } catch (_: IllegalStateException) {}
        }
    }

    override fun onDestroy() {
        handleStop()
        tts?.shutdown()
        tts = null
        ttsReady = false
        super.onDestroy()
    }
}
