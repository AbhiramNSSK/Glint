package com.adoberival.docsuite

import android.app.ActivityManager
import android.content.Context
import android.opengl.EGL14
import android.opengl.EGLConfig
import android.opengl.EGLContext
import android.opengl.EGLDisplay
import android.opengl.EGLSurface
import android.opengl.GLES20
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val CHANNEL_HAPTICS = "com.adoberival.docsuite/haptics"
        private const val CHANNEL_HARDWARE = "com.adoberival.docsuite/hardware"
        private const val CHANNEL_SECURITY = "com.adoberival.docsuite/security"
        private const val KEYSTORE_ALIAS = "docsuite_sqlcipher_master_v1"
        private const val PREFS_NAME = "docsuite_keystore_prefs"
        private const val PREF_WRAPPED_KEY = "wrapped_db_key"
        private const val PREF_WRAPPED_IV = "wrapped_db_iv"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_HAPTICS)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "supportsHaptics" -> result.success(hasVibrator())
                    "cameraDocumentLock" -> {
                        triggerCameraDocumentLock()
                        result.success(null)
                    }
                    "cropHandleSnap" -> {
                        triggerCropHandleSnap()
                        result.success(null)
                    }
                    "thumbnailScrubberTick" -> {
                        val intensity = (call.argument<Double>("intensity") ?: 0.45).toFloat()
                        triggerScrubberTick(intensity)
                        result.success(null)
                    }
                    "signatureStampCommit" -> {
                        triggerSignatureStampCommit()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_HARDWARE)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "probeHardwareCapabilities" -> result.success(probeHardware())
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_SECURITY)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getOrCreateSqlCipherKey" -> {
                        try {
                            result.success(getOrCreateSqlCipherHexKey())
                        } catch (e: Exception) {
                            result.error("KEYSTORE_ERR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun vibrator(): Vibrator? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val mgr = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            mgr?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
    }

    private fun hasVibrator(): Boolean = vibrator()?.hasVibrator() == true

    private fun triggerCameraDocumentLock() {
        val vib = vibrator() ?: return
        if (!vib.hasVibrator()) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && vib.areAllPrimitivesSupported(
                VibrationEffect.Composition.PRIMITIVE_CLICK
            )
        ) {
            val comp = VibrationEffect.startComposition()
                .addPrimitive(VibrationEffect.Composition.PRIMITIVE_CLICK, 0.85f, 0)
                .addPrimitive(VibrationEffect.Composition.PRIMITIVE_CLICK, 0.95f, 45)
                .compose()
            vib.vibrate(comp)
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vib.vibrate(
                VibrationEffect.createWaveform(
                    longArrayOf(0, 12, 42, 16),
                    intArrayOf(0, 190, 0, 235),
                    -1
                )
            )
        }
    }

    private fun triggerCropHandleSnap() {
        val vib = vibrator() ?: return
        if (!vib.hasVibrator()) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            vib.vibrate(VibrationEffect.createPredefined(VibrationEffect.EFFECT_TICK))
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vib.vibrate(VibrationEffect.createOneShot(8, 90))
        }
    }

    private fun triggerScrubberTick(intensity: Float) {
        val vib = vibrator() ?: return
        if (!vib.hasVibrator()) return
        val clamped = intensity.coerceIn(0.15f, 0.90f)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && vib.areAllPrimitivesSupported(
                VibrationEffect.Composition.PRIMITIVE_TICK
            )
        ) {
            val comp = VibrationEffect.startComposition()
                .addPrimitive(VibrationEffect.Composition.PRIMITIVE_TICK, clamped, 0)
                .compose()
            vib.vibrate(comp)
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val amp = (clamped * 220f).toInt().coerceIn(20, 220)
            vib.vibrate(VibrationEffect.createOneShot(6, amp))
        }
    }

    private fun triggerSignatureStampCommit() {
        val vib = vibrator() ?: return
        if (!vib.hasVibrator()) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && vib.areAllPrimitivesSupported(
                VibrationEffect.Composition.PRIMITIVE_THUD
            )
        ) {
            val comp = VibrationEffect.startComposition()
                .addPrimitive(VibrationEffect.Composition.PRIMITIVE_THUD, 1.0f, 0)
                .addPrimitive(VibrationEffect.Composition.PRIMITIVE_LOW_TICK, 0.35f, 28)
                .compose()
            vib.vibrate(comp)
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            vib.vibrate(VibrationEffect.createPredefined(VibrationEffect.EFFECT_HEAVY_CLICK))
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vib.vibrate(
                VibrationEffect.createWaveform(
                    longArrayOf(0, 32, 22, 16),
                    intArrayOf(0, 255, 0, 90),
                    -1
                )
            )
        }
    }

    private fun probeHardware(): Map<String, Any> {
        val startNs = System.nanoTime()
        val am = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val memInfo = ActivityManager.MemoryInfo()
        am.getMemoryInfo(memInfo)

        val refreshHz = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            display?.mode?.refreshRate?.toDouble() ?: 60.0
        } else {
            @Suppress("DEPRECATION")
            windowManager.defaultDisplay.refreshRate.toDouble()
        }

        val renderer = queryGlRendererFast()
        val probeMicros = ((System.nanoTime() - startNs) / 1000L).toInt()
        return mapOf(
            "physicalRamBytes" to memInfo.totalMem,
            "gpuRenderer" to renderer,
            "refreshRateHz" to refreshHz,
            "nativeProbeMicros" to probeMicros
        )
    }

    private fun queryGlRendererFast(): String {
        var display: EGLDisplay = EGL14.EGL_NO_DISPLAY
        var context: EGLContext = EGL14.EGL_NO_CONTEXT
        var surface: EGLSurface = EGL14.EGL_NO_SURFACE
        return try {
            display = EGL14.eglGetDisplay(EGL14.EGL_DEFAULT_DISPLAY)
            if (display == EGL14.EGL_NO_DISPLAY) return "UnknownEGL"
            val version = IntArray(2)
            if (!EGL14.eglInitialize(display, version, 0, version, 1)) return "UnknownEGL"
            val attribList = intArrayOf(
                EGL14.EGL_RED_SIZE, 8,
                EGL14.EGL_GREEN_SIZE, 8,
                EGL14.EGL_BLUE_SIZE, 8,
                EGL14.EGL_RENDERABLE_TYPE, EGL14.EGL_OPENGL_ES2_BIT,
                EGL14.EGL_NONE
            )
            val configs = arrayOfNulls<EGLConfig>(1)
            val numConfig = IntArray(1)
            if (!EGL14.eglChooseConfig(display, attribList, 0, configs, 0, 1, numConfig, 0) ||
                numConfig[0] == 0
            ) {
                return "UnknownEGLConfig"
            }
            val ctxAttribs = intArrayOf(EGL14.EGL_CONTEXT_CLIENT_VERSION, 2, EGL14.EGL_NONE)
            context = EGL14.eglCreateContext(display, configs[0], EGL14.EGL_NO_CONTEXT, ctxAttribs, 0)
            val surfAttribs = intArrayOf(EGL14.EGL_WIDTH, 1, EGL14.EGL_HEIGHT, 1, EGL14.EGL_NONE)
            surface = EGL14.eglCreatePbufferSurface(display, configs[0], surfAttribs, 0)
            EGL14.eglMakeCurrent(display, surface, surface, context)
            GLES20.glGetString(GLES20.GL_RENDERER) ?: "UnknownGLES"
        } catch (_: Throwable) {
            "FallbackGLES"
        } finally {
            if (display != EGL14.EGL_NO_DISPLAY) {
                EGL14.eglMakeCurrent(
                    display,
                    EGL14.EGL_NO_SURFACE,
                    EGL14.EGL_NO_SURFACE,
                    EGL14.EGL_NO_CONTEXT
                )
                if (surface != EGL14.EGL_NO_SURFACE) EGL14.eglDestroySurface(display, surface)
                if (context != EGL14.EGL_NO_CONTEXT) EGL14.eglDestroyContext(display, context)
                EGL14.eglTerminate(display)
            }
        }
    }

    private fun getOrCreateMasterKey(): SecretKey {
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existing = ks.getKey(KEYSTORE_ALIAS, null) as? SecretKey
        if (existing != null) return existing
        val keyGen = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        val spec = KeyGenParameterSpec.Builder(
            KEYSTORE_ALIAS,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .build()
        keyGen.init(spec)
        return keyGen.generateKey()
    }

    private fun getOrCreateSqlCipherHexKey(): String {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val wrappedB64 = prefs.getString(PREF_WRAPPED_KEY, null)
        val ivB64 = prefs.getString(PREF_WRAPPED_IV, null)
        val masterKey = getOrCreateMasterKey()

        val rawBytes: ByteArray = if (wrappedB64 != null && ivB64 != null) {
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(
                Cipher.DECRYPT_MODE,
                masterKey,
                GCMParameterSpec(128, Base64.decode(ivB64, Base64.NO_WRAP))
            )
            cipher.doFinal(Base64.decode(wrappedB64, Base64.NO_WRAP))
        } else {
            ByteArray(32).also { SecureRandom().nextBytes(it) }.also { fresh ->
                val cipher = Cipher.getInstance("AES/GCM/NoPadding")
                cipher.init(Cipher.ENCRYPT_MODE, masterKey)
                val encrypted = cipher.doFinal(fresh)
                prefs.edit()
                    .putString(PREF_WRAPPED_KEY, Base64.encodeToString(encrypted, Base64.NO_WRAP))
                    .putString(PREF_WRAPPED_IV, Base64.encodeToString(cipher.iv, Base64.NO_WRAP))
                    .apply()
            }
        }

        return rawBytes.joinToString(separator = "") { b -> "%02x".format(b) }
    }
}
