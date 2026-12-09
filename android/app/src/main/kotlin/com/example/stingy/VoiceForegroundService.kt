package com.example.stingy

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat

class VoiceForegroundService : Service() {

    companion object {
        const val CHANNEL_ID = "stingy_voice_channel"
        const val NOTIFICATION_ID = 1001

        const val ACTION_START_SERVICE = "com.example.stingy.START_SERVICE"
        const val ACTION_START_RECORDING = "com.example.stingy.START_RECORDING"
        const val ACTION_STOP_RECORDING = "com.example.stingy.STOP_RECORDING"
        const val ACTION_SEND_AUDIO = "com.example.stingy.SEND_AUDIO"
        const val ACTION_STOP_SERVICE = "com.example.stingy.STOP_SERVICE"

        var isRunning: Boolean = false
            private set
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private var speechRecognizer: SpeechRecognizer? = null
    private var isListening = false
    private var lastTranscript: String = ""

    override fun onCreate() {
        super.onCreate()
        isRunning = true
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_START_RECORDING -> startListening()
            ACTION_STOP_RECORDING -> stopListening()
            ACTION_SEND_AUDIO -> sendCapturedTranscript()
            ACTION_STOP_SERVICE -> {
                stopListening()
                stopSelf()
                return START_NOT_STICKY
            }
            else -> {
                promoteToForeground(
                    buildNotification(
                        title = "Stingy ativo em segundo plano",
                        content = "Toque em Gravar para registar uma despesa por voz."
                    )
                )
            }
        }
        return START_STICKY
    }

    private fun promoteToForeground(notification: Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ServiceCompat.startForeground(
                this,
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun startListening() {
        mainHandler.post {
            if (!SpeechRecognizer.isRecognitionAvailable(this)) {
                updateNotification("Voz indisponível", "Reconhecimento de fala não suportado neste dispositivo.")
                return@post
            }

            lastTranscript = ""
            isListening = true
            promoteToForeground(
                buildNotification(
                    title = "A gravar despesa...",
                    content = "Fale agora (ex.: Gastei 35 reais no almoço no Pix)."
                )
            )

            speechRecognizer?.destroy()
            speechRecognizer = SpeechRecognizer.createSpeechRecognizer(this).apply {
                setRecognitionListener(object : RecognitionListener {
                    override fun onReadyForSpeech(params: Bundle?) {}
                    override fun onBeginningOfSpeech() {}
                    override fun onRmsChanged(rmsdB: Float) {}
                    override fun onBufferReceived(buffer: ByteArray?) {}
                    override fun onEndOfSpeech() {}

                    override fun onError(error: Int) {
                        isListening = false
                        val message = if (lastTranscript.isNotBlank()) {
                            "Captado: \"$lastTranscript\". Toque em Enviar."
                        } else {
                            "Não foi possível ouvir. Toque em Gravar novamente."
                        }
                        updateNotification("Gravação terminada", message)
                    }

                    override fun onResults(results: Bundle?) {
                        isListening = false
                        val matches = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        val text = matches?.firstOrNull().orEmpty().trim()
                        if (text.isNotEmpty()) {
                            lastTranscript = text
                            updateNotification(
                                "Pronto para enviar",
                                "\"$lastTranscript\" — toque em Enviar para guardar."
                            )
                        } else {
                            updateNotification(
                                "Nada reconhecido",
                                "Toque em Gravar para tentar novamente."
                            )
                        }
                    }

                    override fun onPartialResults(partialResults: Bundle?) {
                        val matches = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        val text = matches?.firstOrNull().orEmpty().trim()
                        if (text.isNotEmpty()) {
                            lastTranscript = text
                            updateNotification("A gravar...", "\"$lastTranscript\"")
                        }
                    }

                    override fun onEvent(eventType: Int, params: Bundle?) {}
                })

                val recognizerIntent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE, "pt-BR")
                    putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                }
                startListening(recognizerIntent)
            }
        }
    }

    private fun stopListening() {
        mainHandler.post {
            isListening = false
            speechRecognizer?.stopListening()
            val message = if (lastTranscript.isNotBlank()) {
                "\"$lastTranscript\" — toque em Enviar para registar."
            } else {
                "Gravação pausada. Toque em Gravar para tentar de novo."
            }
            updateNotification("Stingy em segundo plano", message)
        }
    }

    private fun sendCapturedTranscript() {
        val textToSend = lastTranscript.trim()
        if (textToSend.isEmpty()) {
            updateNotification("Sem áudio captado", "Toque em Gravar antes de enviar.")
            return
        }

        val delivered = MainActivity.deliverBackgroundTranscript(applicationContext, textToSend)
        lastTranscript = ""
        isListening = false

        val status = if (delivered) {
            "Despesa enviada: \"$textToSend\""
        } else {
            "Guardado em fila: \"$textToSend\" (será processado ao abrir o Stingy)"
        }
        updateNotification("Enviado com sucesso", status)
    }

    private fun updateNotification(title: String, content: String) {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.notify(NOTIFICATION_ID, buildNotification(title, content))
    }

    private fun buildNotification(title: String, content: String): Notification {
        val openAppIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openAppPending = PendingIntent.getActivity(
            this, 0, openAppIntent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(content)
            .setStyle(NotificationCompat.BigTextStyle().bigText(content))
            .setContentIntent(openAppPending)
            .setOngoing(true)
            .setSilent(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)

        if (isListening) {
            builder.addAction(0, "Parar", serviceActionPendingIntent(ACTION_STOP_RECORDING, 2))
        } else {
            builder.addAction(0, "Gravar", serviceActionPendingIntent(ACTION_START_RECORDING, 1))
        }

        if (lastTranscript.isNotBlank()) {
            builder.addAction(0, "Enviar", serviceActionPendingIntent(ACTION_SEND_AUDIO, 3))
        }

        builder.addAction(0, "Fechar", serviceActionPendingIntent(ACTION_STOP_SERVICE, 4))

        return builder.build()
    }

    private fun serviceActionPendingIntent(action: String, requestCode: Int): PendingIntent {
        val intent = Intent(this, VoiceForegroundService::class.java).apply {
            this.action = action
        }
        return PendingIntent.getService(
            this,
            requestCode,
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Gravação rápida de despesas",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Permite gravar e enviar despesas por voz pela barra de notificações."
            }
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }
    }

    override fun onDestroy() {
        isRunning = false
        mainHandler.post { speechRecognizer?.destroy() }
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}