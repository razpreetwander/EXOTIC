package com.global.exotic.exotic

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.database.Cursor
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.audiofx.BassBoost
import android.media.audiofx.Equalizer
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.support.v4.media.MediaMetadataCompat
import android.support.v4.media.session.MediaSessionCompat
import android.support.v4.media.session.PlaybackStateCompat
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.InputStream
import java.net.HttpURLConnection
import java.net.URL
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private val AUDIO_CHANNEL = "com.global.exotic/device_audio"
    private val NOTIF_CHANNEL = "com.global.exotic/native_notification"
    private val AUDIO_FX_CHANNEL = "com.global.exotic/audio_fx"

    private var nativeEqualizer: Equalizer? = null
    private var nativeBassBoost: BassBoost? = null
    private var audioManager: AudioManager? = null
    private var audioFocusChangeListener: AudioManager.OnAudioFocusChangeListener? = null
    private var audioFocusRequest: AudioFocusRequest? = null

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingNotifPermissionResult: MethodChannel.Result? = null
    private val STORAGE_PERMISSION_CODE = 4040
    private val NOTIFICATION_PERMISSION_CODE = 5050

    private val PLAYBACK_CHANNEL_ID = "exotic_playback_channel"
    private val ALERTS_CHANNEL_ID = "exotic_alerts_channel"
    private val PLAYBACK_NOTIFICATION_ID = 1001

    private var flutterMethodChannel: MethodChannel? = null
    private var mediaReceiver: BroadcastReceiver? = null
    private var mediaSession: MediaSessionCompat? = null

    companion object {
        const val ACTION_PREVIOUS = "com.global.exotic.ACTION_PREVIOUS"
        const val ACTION_PLAY_PAUSE = "com.global.exotic.ACTION_PLAY_PAUSE"
        const val ACTION_NEXT = "com.global.exotic.ACTION_NEXT"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        createNotificationChannels()
        initMediaSession()

        // 1. Device Audio Channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUDIO_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "checkPermission" -> {
                    result.success(checkStoragePermission())
                }
                "requestPermission" -> {
                    if (checkStoragePermission()) {
                        result.success(true)
                    } else {
                        pendingPermissionResult = result
                        val permissions = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            arrayOf(Manifest.permission.READ_MEDIA_AUDIO)
                        } else {
                            arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE)
                        }
                        ActivityCompat.requestPermissions(this, permissions, STORAGE_PERMISSION_CODE)
                    }
                }
                "getDeviceAudioFiles" -> {
                    try {
                        val songs = fetchMediaStoreAudio()
                        result.success(songs)
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        // 2. Native Notification & Media Controls Channel
        flutterMethodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NOTIF_CHANNEL)
        flutterMethodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "checkNotificationPermission" -> {
                    result.success(checkNotificationPermission())
                }
                "requestNotificationPermission" -> {
                    if (checkNotificationPermission()) {
                        result.success(true)
                    } else {
                        pendingNotifPermissionResult = result
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                NOTIFICATION_PERMISSION_CODE
                            )
                        } else {
                            result.success(true)
                        }
                    }
                }
                "showMediaNotification" -> {
                    val title = call.argument<String>("title") ?: "Now Playing"
                    val artist = call.argument<String>("artist") ?: "EXOTIC MUSIC"
                    val album = call.argument<String>("album") ?: ""
                    val isPlaying = call.argument<Boolean>("isPlaying") ?: true
                    val coverUrl = call.argument<String>("coverUrl")
                    val durationMs = (call.argument<Number>("durationMs"))?.toLong() ?: 0L
                    val positionMs = (call.argument<Number>("positionMs"))?.toLong() ?: 0L
                    showMediaNotification(title, artist, album, isPlaying, coverUrl, durationMs, positionMs)
                    result.success(true)
                }
                "hideMediaNotification" -> {
                    hideMediaNotification()
                    result.success(true)
                }
                "showCustomNotification" -> {
                    val id = call.argument<Int>("id") ?: 2001
                    val title = call.argument<String>("title") ?: "EXOTIC MUSIC"
                    val body = call.argument<String>("body") ?: ""
                    showCustomNotification(id, title, body)
                    result.success(true)
                }
                "cancelNotification" -> {
                    val id = call.argument<Int>("id") ?: 2001
                    cancelNotification(id)
                    result.success(true)
                }
                "openUrl" -> {
                    val url = call.argument<String>("url") ?: "https://exoticmusic.xsupreme.world"
                    try {
                        val browserIntent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        }
                        startActivity(browserIntent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        // 3. Native Hardware Audio FX Channel (Real Equalizer & BassBoost)
        initAudioFx()
        initAudioFocus()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUDIO_FX_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "setBassBoost" -> {
                    val strength = call.argument<Int>("strength") ?: 0
                    try {
                        nativeBassBoost?.setStrength(strength.toShort())
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "setBandLevel" -> {
                    val band = call.argument<Int>("band") ?: 0
                    val level = call.argument<Int>("level") ?: 0
                    try {
                        nativeEqualizer?.setBandLevel(band.toShort(), level.toShort())
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "setPreset" -> {
                    val preset = call.argument<Int>("preset") ?: 0
                    try {
                        nativeEqualizer?.usePreset(preset.toShort())
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        // Register Media Controls & Becoming Noisy BroadcastReceiver
        registerMediaReceiver()
    }

    private fun initMediaSession() {
        if (mediaSession != null) return

        mediaSession = MediaSessionCompat(this, "ExoticMediaSession").apply {
            setFlags(
                MediaSessionCompat.FLAG_HANDLES_MEDIA_BUTTONS or
                MediaSessionCompat.FLAG_HANDLES_TRANSPORT_CONTROLS
            )

            setCallback(object : MediaSessionCompat.Callback() {
                override fun onPlay() {
                    runOnUiThread {
                        flutterMethodChannel?.invokeMethod("onMediaAction", "play_pause")
                    }
                }

                override fun onPause() {
                    runOnUiThread {
                        flutterMethodChannel?.invokeMethod("onMediaAction", "play_pause")
                    }
                }

                override fun onSkipToNext() {
                    runOnUiThread {
                        flutterMethodChannel?.invokeMethod("onMediaAction", "next")
                    }
                }

                override fun onSkipToPrevious() {
                    runOnUiThread {
                        flutterMethodChannel?.invokeMethod("onMediaAction", "previous")
                    }
                }

                override fun onSeekTo(pos: Long) {
                    runOnUiThread {
                        flutterMethodChannel?.invokeMethod("onMediaSeek", pos)
                    }
                }

                override fun onStop() {
                    runOnUiThread {
                        flutterMethodChannel?.invokeMethod("onMediaAction", "play_pause")
                    }
                }
            })

            val openAppIntent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val openAppPendingIntent = PendingIntent.getActivity(
                this@MainActivity, 0, openAppIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            setSessionActivity(openAppPendingIntent)
            isActive = true
        }
    }

    private fun initAudioFx() {
        try {
            if (nativeEqualizer == null) {
                nativeEqualizer = Equalizer(0, 0).apply { enabled = true }
            }
            if (nativeBassBoost == null) {
                nativeBassBoost = BassBoost(0, 0).apply { enabled = true }
            }
        } catch (_: Exception) {}
    }

    private fun initAudioFocus() {
        audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        audioFocusChangeListener = AudioManager.OnAudioFocusChangeListener { focusChange ->
            when (focusChange) {
                AudioManager.AUDIOFOCUS_LOSS,
                AudioManager.AUDIOFOCUS_LOSS_TRANSIENT,
                AudioManager.AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK -> {
                    runOnUiThread { flutterMethodChannel?.invokeMethod("onMediaAction", "pause_only") }
                }
            }
        }
    }

    private fun requestFocus() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                if (audioFocusRequest == null) {
                    val playbackAttributes = AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()
                    audioFocusChangeListener?.let { listener ->
                        audioFocusRequest = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                            .setAudioAttributes(playbackAttributes)
                            .setAcceptsDelayedFocusGain(false)
                            .setOnAudioFocusChangeListener(listener)
                            .build()
                    }
                }
                audioFocusRequest?.let { audioManager?.requestAudioFocus(it) }
            } else {
                audioFocusChangeListener?.let { listener ->
                    @Suppress("DEPRECATION")
                    audioManager?.requestAudioFocus(listener, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN)
                }
            }
        } catch (_: Exception) {}
    }

    private fun abandonFocus() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                audioFocusRequest?.let { audioManager?.abandonAudioFocusRequest(it) }
            } else {
                audioFocusChangeListener?.let { listener ->
                    @Suppress("DEPRECATION")
                    audioManager?.abandonAudioFocus(listener)
                }
            }
        } catch (_: Exception) {}
    }

    private fun registerMediaReceiver() {
        val filter = IntentFilter().apply {
            addAction(ACTION_PREVIOUS)
            addAction(ACTION_PLAY_PAUSE)
            addAction(ACTION_NEXT)
            addAction(AudioManager.ACTION_AUDIO_BECOMING_NOISY)
        }
        mediaReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                when (intent?.action) {
                    ACTION_PREVIOUS -> {
                        runOnUiThread { flutterMethodChannel?.invokeMethod("onMediaAction", "previous") }
                    }
                    ACTION_PLAY_PAUSE -> {
                        runOnUiThread { flutterMethodChannel?.invokeMethod("onMediaAction", "play_pause") }
                    }
                    ACTION_NEXT -> {
                        runOnUiThread { flutterMethodChannel?.invokeMethod("onMediaAction", "next") }
                    }
                    AudioManager.ACTION_AUDIO_BECOMING_NOISY -> {
                        runOnUiThread { flutterMethodChannel?.invokeMethod("onMediaAction", "pause_only") }
                    }
                }
            }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(mediaReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(mediaReceiver, filter)
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        abandonFocus()
        try {
            mediaReceiver?.let { unregisterReceiver(it) }
        } catch (_: Exception) {}

        try {
            mediaSession?.isActive = false
            mediaSession?.release()
            mediaSession = null
        } catch (_: Exception) {}

        try {
            nativeEqualizer?.release()
            nativeEqualizer = null
        } catch (_: Exception) {}

        try {
            nativeBassBoost?.release()
            nativeBassBoost = null
        } catch (_: Exception) {}
    }

    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

            val playbackChannel = NotificationChannel(
                PLAYBACK_CHANNEL_ID,
                "EXOTIC Music Player",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shows currently playing song with playback controls in Quick Settings and lockscreen"
                setShowBadge(false)
                lockscreenVisibility = NotificationCompat.VISIBILITY_PUBLIC
            }
            manager.createNotificationChannel(playbackChannel)

            val alertsChannel = NotificationChannel(
                ALERTS_CHANNEL_ID,
                "EXOTIC Music Alerts",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Music recommendations, welcome messages, and activity reminders"
                enableLights(true)
                lightColor = Color.parseColor("#FF7A00")
                enableVibration(true)
                setShowBadge(true)
                lockscreenVisibility = NotificationCompat.VISIBILITY_PUBLIC
            }
            manager.createNotificationChannel(alertsChannel)
        }
    }

    private fun showMediaNotification(
        title: String,
        artist: String,
        album: String,
        isPlaying: Boolean,
        coverUrl: String?,
        durationMs: Long,
        positionMs: Long
    ) {
        initMediaSession()

        if (isPlaying) {
            requestFocus()
        } else {
            abandonFocus()
        }

        // 1. Update MediaSessionCompat PlaybackState for Android 11+ Quick Settings Player
        val playbackState = if (isPlaying) PlaybackStateCompat.STATE_PLAYING else PlaybackStateCompat.STATE_PAUSED
        val playbackSpeed = if (isPlaying) 1.0f else 0.0f
        val playbackActions = PlaybackStateCompat.ACTION_PLAY or
                PlaybackStateCompat.ACTION_PAUSE or
                PlaybackStateCompat.ACTION_PLAY_PAUSE or
                PlaybackStateCompat.ACTION_SKIP_TO_NEXT or
                PlaybackStateCompat.ACTION_SKIP_TO_PREVIOUS or
                PlaybackStateCompat.ACTION_SEEK_TO or
                PlaybackStateCompat.ACTION_STOP

        val stateBuilder = PlaybackStateCompat.Builder()
            .setActions(playbackActions)
            .setState(playbackState, positionMs, playbackSpeed)

        mediaSession?.setPlaybackState(stateBuilder.build())

        fun updateMediaMetadata(bitmap: Bitmap?) {
            val metaBuilder = MediaMetadataCompat.Builder()
                .putString(MediaMetadataCompat.METADATA_KEY_TITLE, title)
                .putString(MediaMetadataCompat.METADATA_KEY_ARTIST, artist)
                .putString(MediaMetadataCompat.METADATA_KEY_ALBUM, album)
                .putString(MediaMetadataCompat.METADATA_KEY_ALBUM_ARTIST, artist)
                .putString(MediaMetadataCompat.METADATA_KEY_DISPLAY_TITLE, title)
                .putString(MediaMetadataCompat.METADATA_KEY_DISPLAY_SUBTITLE, artist)
                .putLong(MediaMetadataCompat.METADATA_KEY_DURATION, durationMs)

            if (bitmap != null) {
                metaBuilder.putBitmap(MediaMetadataCompat.METADATA_KEY_ALBUM_ART, bitmap)
                metaBuilder.putBitmap(MediaMetadataCompat.METADATA_KEY_ART, bitmap)
                metaBuilder.putBitmap(MediaMetadataCompat.METADATA_KEY_DISPLAY_ICON, bitmap)
            }
            mediaSession?.setMetadata(metaBuilder.build())
            mediaSession?.isActive = true
        }

        updateMediaMetadata(null)

        // 2. Pending Intents with Explicit Package to ensure Android 12+ Broadcast delivery
        val openAppIntent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openAppPendingIntent = PendingIntent.getActivity(
            this, 0, openAppIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val prevIntent = Intent(ACTION_PREVIOUS).apply { setPackage(packageName) }
        val prevPendingIntent = PendingIntent.getBroadcast(
            this, 1, prevIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val playPauseIntent = Intent(ACTION_PLAY_PAUSE).apply { setPackage(packageName) }
        val playPausePendingIntent = PendingIntent.getBroadcast(
            this, 2, playPauseIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val nextIntent = Intent(ACTION_NEXT).apply { setPackage(packageName) }
        val nextPendingIntent = PendingIntent.getBroadcast(
            this, 3, nextIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val playPauseIcon = if (isPlaying) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play
        val playPauseTitle = if (isPlaying) "Pause" else "Play"

        val builder = NotificationCompat.Builder(this, PLAYBACK_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(artist)
            .setSubText("EXOTIC MUSIC")
            .setColor(Color.parseColor("#FF7A00"))
            .setColorized(true)
            .setContentIntent(openAppPendingIntent)
            .setOngoing(isPlaying)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .addAction(android.R.drawable.ic_media_previous, "Previous", prevPendingIntent)
            .addAction(playPauseIcon, playPauseTitle, playPausePendingIntent)
            .addAction(android.R.drawable.ic_media_next, "Next", nextPendingIntent)
            .setStyle(
                androidx.media.app.NotificationCompat.MediaStyle()
                    .setMediaSession(mediaSession?.sessionToken)
                    .setShowActionsInCompactView(0, 1, 2)
            )

        val notificationManager = NotificationManagerCompat.from(this)
        if (ActivityCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED || Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            notificationManager.notify(PLAYBACK_NOTIFICATION_ID, builder.build())
        }

        if (!coverUrl.isNullOrEmpty() && coverUrl.startsWith("http")) {
            thread {
                try {
                    val url = URL(coverUrl)
                    val conn = url.openConnection() as HttpURLConnection
                    conn.connectTimeout = 4000
                    conn.readTimeout = 4000
                    conn.doInput = true
                    conn.connect()
                    val input: InputStream = conn.inputStream
                    val bitmap: Bitmap? = BitmapFactory.decodeStream(input)
                    if (bitmap != null) {
                        runOnUiThread {
                            updateMediaMetadata(bitmap)
                            builder.setLargeIcon(bitmap)
                            if (ActivityCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED || Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                                notificationManager.notify(PLAYBACK_NOTIFICATION_ID, builder.build())
                            }
                        }
                    }
                } catch (_: Exception) {}
            }
        }
    }

    private fun hideMediaNotification() {
        abandonFocus()
        val stateBuilder = PlaybackStateCompat.Builder()
            .setActions(0)
            .setState(PlaybackStateCompat.STATE_STOPPED, 0, 0f)
        mediaSession?.setPlaybackState(stateBuilder.build())
        mediaSession?.isActive = false

        val notificationManager = NotificationManagerCompat.from(this)
        notificationManager.cancel(PLAYBACK_NOTIFICATION_ID)
    }

    private fun showCustomNotification(id: Int, title: String, body: String) {
        val openAppIntent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openAppPendingIntent = PendingIntent.getActivity(
            this, id, openAppIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = NotificationCompat.Builder(this, ALERTS_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setColor(Color.parseColor("#FF7A00"))
            .setColorized(true)
            .setAutoCancel(true)
            .setContentIntent(openAppPendingIntent)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)

        val notificationManager = NotificationManagerCompat.from(this)
        if (ActivityCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED || Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            notificationManager.notify(id, builder.build())
        }
    }

    private fun cancelNotification(id: Int) {
        val notificationManager = NotificationManagerCompat.from(this)
        notificationManager.cancel(id)
    }

    private fun checkNotificationPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    private fun checkStoragePermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(this, Manifest.permission.READ_MEDIA_AUDIO) == PackageManager.PERMISSION_GRANTED
        } else {
            ContextCompat.checkSelfPermission(this, Manifest.permission.READ_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == STORAGE_PERMISSION_CODE) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        } else if (requestCode == NOTIFICATION_PERMISSION_CODE) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingNotifPermissionResult?.success(granted)
            pendingNotifPermissionResult = null
        }
    }

    private fun fetchMediaStoreAudio(): List<Map<String, Any>> {
        val audioList = mutableListOf<Map<String, Any>>()
        val uri: Uri = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        val projection = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.DATA,
            MediaStore.Audio.Media.SIZE
        )

        val selection = "${MediaStore.Audio.Media.IS_MUSIC} != 0"
        val sortOrder = "${MediaStore.Audio.Media.TITLE} ASC"

        val cursor: Cursor? = contentResolver.query(uri, projection, selection, null, sortOrder)
        cursor?.use {
            val idCol = it.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val titleCol = it.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val artistCol = it.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val albumCol = it.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
            val durationCol = it.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
            val dataCol = it.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)
            val sizeCol = it.getColumnIndexOrThrow(MediaStore.Audio.Media.SIZE)

            while (it.moveToNext()) {
                val id = it.getLong(idCol)
                val title = it.getString(titleCol) ?: "Unknown Track"
                val artist = it.getString(artistCol) ?: "Unknown Artist"
                val album = it.getString(albumCol) ?: "Unknown Album"
                val duration = it.getLong(durationCol)
                val path = it.getString(dataCol) ?: ""
                val size = it.getLong(sizeCol)

                if (path.isNotEmpty() && size > 40000) {
                    val contentUri = android.content.ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id).toString()
                    val item = mapOf(
                        "id" to "local_$id",
                        "title" to title,
                        "artist" to if (artist.contains("<unknown>", ignoreCase = true)) "Unknown Artist" else artist,
                        "album" to if (album.contains("<unknown>", ignoreCase = true)) "Unknown Album" else album,
                        "durationMs" to duration,
                        "path" to path,
                        "contentUri" to contentUri,
                        "size" to size
                    )
                    audioList.add(item)
                }
            }
        }

        return audioList
    }
}
