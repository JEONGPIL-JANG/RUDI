package com.example.rudi

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager

class WorkoutForegroundService : Service() {
    companion object {
        private const val actionStart = "com.example.rudi.action.START_WORKOUT"
        private const val actionUpdate = "com.example.rudi.action.UPDATE_WORKOUT"
        private const val channelId = "rudi_workout_runtime"
        private const val notificationId = 2001
        private const val extraTitle = "title"
        private const val extraSubtitle = "subtitle"

        fun startIntent(context: Context, title: String, subtitle: String) =
            Intent(context, WorkoutForegroundService::class.java).apply {
                action = actionStart
                putExtra(extraTitle, title)
                putExtra(extraSubtitle, subtitle)
            }

        fun updateIntent(context: Context, title: String, subtitle: String) =
            Intent(context, WorkoutForegroundService::class.java).apply {
                action = actionUpdate
                putExtra(extraTitle, title)
                putExtra(extraSubtitle, subtitle)
            }
    }

    private var wakeLock: PowerManager.WakeLock? = null

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        wakeLock = powerManager.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "$packageName:workout-runtime",
        ).apply {
            setReferenceCounted(false)
            acquire()
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val title = intent?.getStringExtra(extraTitle) ?: "RUDI 운동 진행 중"
        val subtitle = intent?.getStringExtra(extraSubtitle) ?:
            "화면이 꺼져도 타이머를 계속 실행합니다."
        val notification = buildNotification(title, subtitle)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                notificationId,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK,
            )
        } else {
            startForeground(notificationId, notification)
        }
        return START_STICKY
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java)
        val channel = NotificationChannel(
            channelId,
            "운동 타이머 실행",
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = "화면이 꺼지거나 다른 앱을 사용하는 동안 타이머를 유지합니다."
            setSound(null, null)
            enableVibration(false)
        }
        manager.createNotificationChannel(channel)
    }

    private fun buildNotification(title: String, subtitle: String): Notification {
        val openApp = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            openApp,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, channelId)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setSmallIcon(android.R.drawable.ic_media_play)
            .setContentTitle(title)
            .setContentText(subtitle)
            .setContentIntent(pendingIntent)
            .setCategory(Notification.CATEGORY_TRANSPORT)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .build()
    }

    override fun onDestroy() {
        wakeLock?.let { lock ->
            if (lock.isHeld) lock.release()
        }
        wakeLock = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
