package com.example.children_english_learner

import android.os.Handler
import android.os.Looper
import com.tencent.cloud.soe.TAIOralController
import com.tencent.cloud.soe.audio.data.TAIDataSource
import com.tencent.cloud.soe.entity.HttpParameterKey
import com.tencent.cloud.soe.entity.OralEvaluationRequest
import com.tencent.cloud.soe.entity.TAIConfig
import com.tencent.cloud.soe.listener.TAIListener
import com.tencent.cloud.soe.listener.OralEvaluationStateListener
import com.tencent.cloud.soe.entity.ClientException
import com.tencent.cloud.soe.entity.ServerException
import android.util.Log
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.flutter.embedding.engine.FlutterEngine
import java.util.TreeMap

class TencentSoePlugin(flutterEngine: FlutterEngine) : MethodCallHandler {

    companion object {
        private const val TAG = "TencentSoePlugin"
        private const val METHOD_CHANNEL_NAME = "com_tencent_soe_evaluation"
        private const val EVENT_CHANNEL_NAME = "com_tencent_soe_evaluation/events"

        fun registerWith(flutterEngine: FlutterEngine) {
            val methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL_NAME)
            val eventChannel = EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL_NAME)
            val plugin = TencentSoePlugin(flutterEngine, eventChannel)
            methodChannel.setMethodCallHandler(plugin)
        }
    }

    private var taiOralController: TAIOralController? = null
    private val handler = Handler(Looper.getMainLooper())
    private var eventSink: EventChannel.EventSink? = null
    private lateinit var eventChannel: EventChannel

    // 评测参数
    private var currentRefText: String = ""
    private var currentEvalMode: Int = 1 // 0=单词, 1=句子, 2=段落, 3=自由说
    private var currentServerType: String = "16k_en" // 16k_en=英文, 16k_zh=中文
    private var scoreCoeff: Double = 1.0 // 苛刻指数 1.0-4.0
    private var currentAudioData: ByteArray? = null

    constructor(flutterEngine: FlutterEngine, eventChannel: EventChannel) : this(flutterEngine) {
        this.eventChannel = eventChannel
        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
            }

            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "startEvaluation" -> {
                val refText = call.argument<String>("referenceText") ?: ""
                val evalMode = call.argument<Int>("evalMode") ?: 1
                val serverType = call.argument<String>("serverType") ?: "16k_en"
                val scoreCoefficient = call.argument<Double>("scoreCoefficient") ?: 1.0
                val appId = call.argument<Int>("appId") ?: 0
                val secretId = call.argument<String>("secretId") ?: ""
                val secretKey = call.argument<String>("secretKey") ?: ""
                val token = call.argument<String>("token") ?: ""
                val audioData = call.argument<ByteArray>("audioData")

                startEvaluation(refText, evalMode, serverType, scoreCoefficient, appId, secretId, secretKey, token, audioData, result)
            }
            "stopEvaluation" -> {
                stopEvaluation(result)
            }
            "cancelEvaluation" -> {
                cancelEvaluation(result)
            }
            "initSDK" -> {
                result.success(true)
            }
            "writeAudio" -> {
                val audioData = call.argument<ByteArray>("audioData")
                if (audioData != null) {
                    // 直接在配置中设置音频数据并启动评测
                    currentAudioData = audioData
                    result.success(mapOf("event" to "audioWritten", "size" to audioData.size))
                } else {
                    result.error("INVALID_ARGUMENT", "audioData is null", null)
                }
            }
            "finishEvaluation" -> {
                finishEvaluation()
                result.success(mapOf("event" to "evaluationFinished"))
            }
            else -> {
                result.notImplemented()
            }
        }
    }

    private fun startEvaluation(
        refText: String,
        evalMode: Int,
        serverType: String,
        scoreCoefficient: Double,
        appId: Int,
        secretId: String,
        secretKey: String,
        token: String,
        audioData: ByteArray?,
        result: Result
    ) {
        currentRefText = refText
        currentEvalMode = evalMode
        currentServerType = serverType
        scoreCoeff = scoreCoefficient

        // 先完全释放旧的评测实例（不需要 cancel，因为每次都是新实例）
        try {
            taiOralController?.release()
        } catch (e: Exception) {
            Log.w(TAG, "release failed: $e")
        }
        taiOralController = null

        // 构建 API 参数
        val apiParams = TreeMap<String, Any>()
        apiParams[HttpParameterKey.SERVER_ENGINE_TYPE] = currentServerType
        apiParams[HttpParameterKey.EVAL_MODE] = currentEvalMode
        apiParams[HttpParameterKey.TEXT_MODE] = 0 // 普通文本
        apiParams[HttpParameterKey.SCORE_COEFF] = scoreCoeff.toString()
        apiParams[HttpParameterKey.SENTENCE_INFO_ENABLED] = 1 // 输出中间结果
        apiParams[HttpParameterKey.VOICE_FORMAT] = 0 // PCM 格式
        apiParams[HttpParameterKey.REF_TEXT] = currentRefText
        // 录音评测模式：1=一次性模式（录音评测），0=实时评测模式（默认）
        apiParams[HttpParameterKey.REC_MODE] = 1

        // 腾讯云密钥（从 Flutter 端传入）
        val actualAppId = if (appId != 0) appId else BuildConfig.TENCENT_APP_ID
        val actualSecretId = if (secretId.isNotEmpty()) secretId else BuildConfig.TENCENT_SECRET_ID
        val actualSecretKey = if (secretKey.isNotEmpty()) secretKey else BuildConfig.TENCENT_SECRET_KEY
        val actualToken = if (token.isNotEmpty()) token else BuildConfig.TENCENT_TOKEN

        Log.d(TAG, "startEvaluation: audioData=${audioData?.size ?: 0} bytes")

        // 如果有音频数据，使用 recordAudioData 模式
        if (audioData != null && audioData.size > 0) {
            val pcmData = convertWavToPcm(audioData)
            Log.d(TAG, "PCM data length: ${pcmData.size} bytes")

            val taiConfigWithAudio = TAIConfig.Builder()
                .appID(actualAppId)
                .secretID(actualSecretId)
                .secretKey(actualSecretKey)
                .token(actualToken)
                .apiParams(apiParams)
                .enableVAD(false) // 禁用 VAD，因为我们已经有了完整录音
                .recordAudioData(pcmData)
                .build()
            taiOralController = TAIOralController(taiConfigWithAudio)
        } else {
            // 无音频数据，使用内置录音模式
            val taiConfig = TAIConfig.Builder()
                .appID(actualAppId)
                .secretID(actualSecretId)
                .secretKey(actualSecretKey)
                .token(actualToken)
                .apiParams(apiParams)
                .enableVAD(true)
                .vadInterval(3000)
                .vadDBThreshold(20)
                .stopOnVadDetected(true)
                .dataSource(TAIDataSource(true))
                .build()
            taiOralController = TAIOralController(taiConfig)
        }

        // 启动评测
        taiOralController?.startOralEvaluation(object : TAIListener {

            override fun onMessage(msg: String?) {
                msg?.let {
                    handler.post {
                        eventSink?.success(
                            mapOf(
                                "event" to "onMessage",
                                "data" to it
                            )
                        )
                    }
                }
            }

            override fun onVad() {
                handler.post {
                    eventSink?.success(
                        mapOf(
                            "event" to "onVad"
                        )
                    )
                }
            }

            override fun onFinish(msg: String?) {
                msg?.let {
                    handler.post {
                        eventSink?.success(
                            mapOf(
                                "event" to "onFinish",
                                "data" to parseSoeResult(it)
                            )
                        )
                    }
                }
            }

            override fun onError(
                request: OralEvaluationRequest?,
                clientException: ClientException?,
                serverException: ServerException?,
                response: String?
            ) {
                val errorMsg = buildString {
                    if (clientException != null) {
                        append("ClientError: ${clientException.message}")
                    }
                    if (serverException != null) {
                        append("ServerError: ${serverException.message}")
                    }
                    if (!response.isNullOrEmpty()) {
                        append("Response: $response")
                    }
                }
                handler.post {
                    eventSink?.error(
                        "SOE_ERROR",
                        errorMsg,
                        null
                    )
                }
            }

            override fun onVolumeDb(volumeDb: Float) {
                handler.post {
                    eventSink?.success(
                        mapOf(
                            "event" to "onVolume",
                            "volumeDb" to volumeDb
                        )
                    )
                }
            }
        }, object : OralEvaluationStateListener {

            override fun onStartRecord(request: OralEvaluationRequest?) {
                Log.d(TAG, "onStartRecord")
            }

            override fun onStopRecord(request: OralEvaluationRequest?) {
                Log.d(TAG, "onStopRecord")
            }

            override fun onAudioData(audioData: ShortArray?, readBufferLen: Int) {
                // 音频数据回调
            }
        })

        // 立即返回成功，异步结果通过 EventChannel 发送
        result.success(mapOf("event" to "started"))
    }

    private fun stopEvaluation(result: Result) {
        taiOralController?.stopOralEvaluation()
        result.success(mapOf("event" to "stopped"))
    }

    private fun cancelEvaluation(result: Result) {
        taiOralController?.cancelOralEvaluation()
        result.success(mapOf("event" to "cancelled"))
    }

    private fun finishEvaluation() {
        Log.d(TAG, "finishEvaluation: stopping oral evaluation")
        taiOralController?.stopOralEvaluation()
    }

    /**
     * 从 WAV 格式音频数据中提取 PCM 数据
     * WAV 格式: RIFF header (12 bytes) + fmt chunk (24 bytes) + data chunk (8 bytes + data)
     * PCM 数据从 data chunk 开始
     */
    private fun convertWavToPcm(wavData: ByteArray): ByteArray {
        if (wavData.size < 44) {
            Log.w(TAG, "WAV data too small, returning as-is")
            return wavData
        }

        // 检查 WAV 头
        val riff = String(wavData.copyOfRange(0, 4))
        val wave = String(wavData.copyOfRange(8, 12))
        if (riff != "RIFF" || wave != "WAVE") {
            Log.w(TAG, "Not a valid WAV file, returning as-is")
            return wavData
        }

        // 找到 data chunk 的位置
        var offset = 12
        while (offset < wavData.size - 8) {
            val chunkId = String(wavData.copyOfRange(offset, offset + 4))
            val chunkSize = (wavData[offset + 4].toInt() and 0xFF) or
                    ((wavData[offset + 5].toInt() and 0xFF) shl 8) or
                    ((wavData[offset + 6].toInt() and 0xFF) shl 16) or
                    ((wavData[offset + 7].toInt() and 0xFF) shl 24)

            if (chunkId == "data") {
                Log.d(TAG, "Found data chunk at offset $offset, size $chunkSize")
                // 返回 PCM 数据
                return wavData.copyOfRange(offset + 8, offset + 8 + chunkSize)
            }
            offset += 8 + chunkSize
        }

        Log.w(TAG, "No data chunk found in WAV, returning as-is")
        return wavData
    }

    private fun parseSoeResult(jsonStr: String): Map<String, Any?> {
        return try {
            val map = mutableMapOf<String, Any?>()
            map["rawJson"] = jsonStr

            // 腾讯云返回格式: {"result":{"SuggestedScore":0,"PronAccuracy":0,...}}
            // 提取 SuggestedScore (最终评分, 0-100)
            val suggestedScoreRegex = """"SuggestedScore"\s*:\s*([\d.]+)""".toRegex()
            suggestedScoreRegex.find(jsonStr)?.let {
                map["score"] = it.groupValues[1].toDoubleOrNull()
            }

            // 提取 PronAccuracy (发音准确度, 0-100)
            val accuracyRegex = """"PronAccuracy"\s*:\s*([\d.]+)""".toRegex()
            accuracyRegex.find(jsonStr)?.let {
                map["accuracy"] = it.groupValues[1].toDoubleOrNull()
            }

            // 提取 PronFluency (流利度, 可能为-1表示无效)
            val fluencyRegex = """"PronFluency"\s*:\s*([\d.-]+)""".toRegex()
            fluencyRegex.find(jsonStr)?.let {
                val fluency = it.groupValues[1].toDoubleOrNull()
                if (fluency != null && fluency >= 0) {
                    map["fluency"] = fluency
                }
            }

            // 提取 PronCompletion (完整度, 0-100)
            val completionRegex = """"PronCompletion"\s*:\s*([\d.]+)""".toRegex()
            completionRegex.find(jsonStr)?.let {
                map["completeness"] = it.groupValues[1].toDoubleOrNull()
            }

            map
        } catch (e: Exception) {
            mapOf("rawJson" to jsonStr)
        }
    }

    fun release() {
        taiOralController?.release()
        taiOralController = null
    }
}
