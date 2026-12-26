package com.atomits.atomits

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothServerSocket
import android.bluetooth.BluetoothSocket
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.WindowManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.IOException
import java.util.UUID
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicReference

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val SECURITY_CHANNEL = "com.atomits.app/security"
        private const val BLUETOOTH_CHANNEL = "com.atomits.app/bluetooth"
        private const val REQUEST_BT_PERMISSIONS = 4101
        private const val REQUEST_BT_ENABLE = 4102
        private const val MAX_PAYLOAD_BYTES = 10 * 1024 * 1024 // 10 MB safety cap
        private val ATOMITS_UUID: UUID = UUID.fromString("7e4f8c2a-91d4-4b63-a8e2-5d1f3c9b7a10")
        private const val SERVICE_NAME = "AtomitsTransfer"
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val ioExecutor = Executors.newCachedThreadPool()
    private val activeServerSocket = AtomicReference<BluetoothServerSocket?>(null)
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingEnableResult: MethodChannel.Result? = null

    private fun getBluetoothAdapter(): BluetoothAdapter? {
        val manager = getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
        return manager?.adapter
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SECURITY_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setSecureFlag" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        runOnUiThread {
                            if (enabled) {
                                window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                            } else {
                                window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                            }
                            result.success(enabled)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BLUETOOTH_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isSupported" -> result.success(getBluetoothAdapter() != null)
                    "isEnabled" -> result.success(getBluetoothAdapter()?.isEnabled == true)
                    "hasPermissions" -> result.success(hasBluetoothPermissions())
                    "requestPermissions" -> requestBluetoothPermissions(result)
                    "requestEnable" -> requestEnableBluetooth(result)
                    "getPairedDevices" -> getPairedDevices(result)
                    "sendPayload" -> {
                        val address = call.argument<String>("address")
                        val payload = call.argument<String>("payload")
                        if (address.isNullOrBlank() || payload == null) {
                            result.error("INVALID_ARGS", "Missing device address or payload", null)
                        } else {
                            sendPayload(address, payload, result)
                        }
                    }
                    "startReceiving" -> startReceiving(result)
                    "stopReceiving" -> {
                        closeServerSocket()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasBluetoothPermissions(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val connectGranted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.BLUETOOTH_CONNECT
        ) == PackageManager.PERMISSION_GRANTED
        val scanGranted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.BLUETOOTH_SCAN
        ) == PackageManager.PERMISSION_GRANTED
        return connectGranted && scanGranted
    }

    private fun requestBluetoothPermissions(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || hasBluetoothPermissions()) {
            result.success(true)
            return
        }
        pendingPermissionResult?.error("CANCELLED", "Replaced by new permission request", null)
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(
                Manifest.permission.BLUETOOTH_CONNECT,
                Manifest.permission.BLUETOOTH_SCAN
            ),
            REQUEST_BT_PERMISSIONS
        )
    }

    @SuppressLint("MissingPermission")
    private fun requestEnableBluetooth(result: MethodChannel.Result) {
        val adapter = getBluetoothAdapter()
        if (adapter == null) {
            result.error("UNSUPPORTED", "Bluetooth is not available on this device", null)
            return
        }
        if (adapter.isEnabled) {
            result.success(true)
            return
        }
        if (!hasBluetoothPermissions()) {
            result.error("NO_PERMISSION", "Bluetooth permission is required first", null)
            return
        }
        pendingEnableResult?.error("CANCELLED", "Replaced by new enable request", null)
        pendingEnableResult = result
        try {
            val enableIntent = Intent(BluetoothAdapter.ACTION_REQUEST_ENABLE)
            @Suppress("DEPRECATION")
            startActivityForResult(enableIntent, REQUEST_BT_ENABLE)
        } catch (e: Exception) {
            pendingEnableResult = null
            result.error("ENABLE_FAILED", e.message ?: "Unable to request Bluetooth enable", null)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_BT_PERMISSIONS) {
            val allGranted = grantResults.isNotEmpty() &&
                grantResults.all { it == PackageManager.PERMISSION_GRANTED }
            val callback = pendingPermissionResult
            pendingPermissionResult = null
            callback?.success(allGranted)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST_BT_ENABLE) {
            val callback = pendingEnableResult
            pendingEnableResult = null
            callback?.success(getBluetoothAdapter()?.isEnabled == true)
        }
    }

    @SuppressLint("MissingPermission")
    private fun getPairedDevices(result: MethodChannel.Result) {
        val adapter = getBluetoothAdapter()
        if (adapter == null) {
            result.error("UNSUPPORTED", "Bluetooth not supported on this device", null)
            return
        }
        if (!hasBluetoothPermissions()) {
            result.error("NO_PERMISSION", "Bluetooth permission required", null)
            return
        }
        try {
            val bonded: Set<BluetoothDevice> = adapter.bondedDevices ?: emptySet()
            val list = bonded.map { device ->
                mapOf(
                    "name" to (device.name ?: "Unknown device"),
                    "address" to device.address
                )
            }.sortedBy { (it["name"] ?: "").lowercase() }
            result.success(list)
        } catch (e: SecurityException) {
            result.error("NO_PERMISSION", e.message ?: "Bluetooth permission denied", null)
        }
    }

    @SuppressLint("MissingPermission")
    private fun sendPayload(address: String, payload: String, result: MethodChannel.Result) {
        val adapter = getBluetoothAdapter()
        if (adapter == null) {
            result.error("UNSUPPORTED", "Bluetooth not supported", null)
            return
        }
        if (!hasBluetoothPermissions()) {
            result.error("NO_PERMISSION", "Bluetooth permission required", null)
            return
        }
        val bytes = payload.toByteArray(Charsets.UTF_8)
        if (bytes.size > MAX_PAYLOAD_BYTES) {
            result.error("TOO_LARGE", "Transfer file exceeds 10 MB limit", null)
            return
        }

        ioExecutor.execute {
            var socket: BluetoothSocket? = null
            try {
                val device = adapter.getRemoteDevice(address)
                try {
                    adapter.cancelDiscovery()
                } catch (_: Exception) {
                }
                socket = device.createRfcommSocketToServiceRecord(ATOMITS_UUID)
                socket.connect()

                val output = DataOutputStream(socket.outputStream)
                output.writeInt(bytes.size)
                output.write(bytes)
                output.flush()

                // Wait briefly for receiver ACK byte (tolerant if peer closes early)
                try {
                    val input = DataInputStream(socket.inputStream)
                    input.readByte()
                } catch (_: IOException) {
                }

                mainHandler.post { result.success(true) }
            } catch (e: Exception) {
                mainHandler.post {
                    result.error(
                        "SEND_FAILED",
                        "Could not connect to device. Make sure it is paired, nearby, and waiting on Receive.",
                        e.message
                    )
                }
            } finally {
                try {
                    socket?.close()
                } catch (_: IOException) {
                }
            }
        }
    }

    @SuppressLint("MissingPermission")
    private fun startReceiving(result: MethodChannel.Result) {
        val adapter = getBluetoothAdapter()
        if (adapter == null) {
            result.error("UNSUPPORTED", "Bluetooth not supported", null)
            return
        }
        if (!hasBluetoothPermissions()) {
            result.error("NO_PERMISSION", "Bluetooth permission required", null)
            return
        }
        closeServerSocket()

        ioExecutor.execute {
            var server: BluetoothServerSocket? = null
            var client: BluetoothSocket? = null
            try {
                server = adapter.listenUsingRfcommWithServiceRecord(SERVICE_NAME, ATOMITS_UUID)
                activeServerSocket.set(server)
                client = server.accept(90_000)

                val input = DataInputStream(client.inputStream)
                val length = input.readInt()
                if (length <= 0 || length > MAX_PAYLOAD_BYTES) {
                    throw IOException("Invalid incoming payload size: $length")
                }
                val buffer = ByteArray(length)
                input.readFully(buffer)

                try {
                    val output = DataOutputStream(client.outputStream)
                    output.writeByte(1)
                    output.flush()
                } catch (_: IOException) {
                }

                val text = String(buffer, Charsets.UTF_8)
                mainHandler.post { result.success(text) }
            } catch (e: Exception) {
                mainHandler.post {
                    result.error(
                        "RECEIVE_ENDED",
                        e.message ?: "Waiting for Bluetooth transfer stopped or timed out.",
                        null
                    )
                }
            } finally {
                activeServerSocket.compareAndSet(server, null)
                try {
                    client?.close()
                } catch (_: IOException) {
                }
                try {
                    server?.close()
                } catch (_: IOException) {
                }
            }
        }
    }

    private fun closeServerSocket() {
        val server = activeServerSocket.getAndSet(null)
        try {
            server?.close()
        } catch (_: IOException) {
        }
    }

    override fun onDestroy() {
        closeServerSocket()
        ioExecutor.shutdownNow()
        super.onDestroy()
    }
}
