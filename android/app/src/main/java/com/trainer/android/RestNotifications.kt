package com.trainer.android

import android.Manifest
import android.app.*
import android.content.*
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import com.trainer.core.*

object RestNotifications {
    private const val channel = "trainer-rest"
    fun schedule(context: Context, data: TrainerData) {
        val alarms = context.getSystemService(AlarmManager::class.java)
        val pending = PendingIntent.getBroadcast(context, 1, Intent(context, RestReceiver::class.java), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        alarms.cancel(pending)
        context.getSystemService(NotificationManager::class.java).cancel(1)
        val deadline = data.restDeadline ?: return
        if (!data.preferences.notifications || deadline <= now()) return
        // Inexact alarms avoid requesting special exact-alarm access. The visible timer remains deadline-based.
        alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, unixMillis(deadline), pending)
    }
    fun show(context: Context) {
        if (Build.VERSION.SDK_INT >= 33 && ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return
        val manager = context.getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(NotificationChannel(channel, "Rest timer", NotificationManager.IMPORTANCE_DEFAULT))
        val open = PendingIntent.getActivity(context, 0, Intent(context, MainActivity::class.java), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        manager.notify(1, NotificationCompat.Builder(context, channel).setSmallIcon(R.drawable.ic_trainer)
            .setContentTitle("Ready for your next set?").setContentText("Your rest timer has finished.")
            .setContentIntent(open).setAutoCancel(true).build())
    }
}
class RestReceiver : BroadcastReceiver() { override fun onReceive(context: Context, intent: Intent) { RestNotifications.show(context) } }
