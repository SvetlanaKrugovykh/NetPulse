package com.netpulse.netpulse

import android.content.Context
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.*
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.Semaphore
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.sync.withPermit
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.Socket

/**
 * NetworkPlugin
 *
 * Exposes a Flutter MethodChannel "com.netpulse/network" with two methods:
 *
 *   ping(host: String, timeoutMs: Int) -> Map { alive, latencyMs, method }
 *   scanSubnet(subnet: String, timeoutMs: Int, maxParallel: Int)
 *       -> List<Map { ip, alive, latencyMs, method }>
 *
 * Battery-saving notes:
 *   - Uses InetAddress.isReachable (ICMP when available, TCP to port 7 on fallback).
 *   - Falls back to TCP connect on port 80/22 if ICMP is blocked by the OS.
 *   - scanSubnet limits concurrent coroutines via a semaphore (maxParallel).
 *   - All work runs on Dispatchers.IO - no main-thread blocking.
 */
object NetworkPlugin {
    private const val CHANNEL = "com.netpulse/network"

    fun register(messenger: BinaryMessenger, context: Context) {
        val channel = MethodChannel(messenger, CHANNEL)
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "ping" -> handlePing(call, result)
                "scanSubnet" -> handleScanSubnet(call, result)
                else -> result.notImplemented()
            }
        }
    }

    // ── ping ──────────────────────────────────────────────────────────────────

    private fun handlePing(call: MethodCall, result: MethodChannel.Result) {
        val host = call.argument<String>("host") ?: return result.error("INVALID", "host required", null)
        val timeout = call.argument<Int>("timeoutMs") ?: 3000

        CoroutineScope(Dispatchers.IO).launch {
            val pingResult = pingHost(host, timeout)
            withContext(Dispatchers.Main) { result.success(pingResult) }
        }
    }

    // ── scanSubnet ────────────────────────────────────────────────────────────

    private fun handleScanSubnet(call: MethodCall, result: MethodChannel.Result) {
        val subnet = call.argument<String>("subnet") ?: return result.error("INVALID", "subnet required", null)
        val timeout = call.argument<Int>("timeoutMs") ?: 2000
        val maxParallel = call.argument<Int>("maxParallel") ?: 8

        CoroutineScope(Dispatchers.IO).launch {
            val hosts = scanSubnet(subnet, timeout, maxParallel)
            withContext(Dispatchers.Main) { result.success(hosts) }
        }
    }

    // ── internals ─────────────────────────────────────────────────────────────

    /**
     * Ping a single host.
     *
     * Strategy (battery-friendly, minimises spurious wake-ups):
     *   1. Try ICMP via InetAddress.isReachable.  Fast and accurate when
     *      the kernel allows raw sockets (usually requires root or a rooted
     *      device to send true ICMP; on stock Android this may fall back
     *      internally to TCP echo on port 7).
     *   2. On failure / timeout, try a TCP connect to common ports
     *      (80 → 443 → 22 → 3389) to confirm reachability.
     *
     * Returns a Map compatible with Dart's Map<String, dynamic>:
     *   alive      : Boolean
     *   latencyMs  : Long   (0 if unreachable)
     *   method     : String ("icmp" | "tcp:<port>" | "unreachable")
     */
    private fun pingHost(host: String, timeoutMs: Int): Map<String, Any> {
        val start = System.currentTimeMillis()
        return try {
            val addr = InetAddress.getByName(host)
            if (addr.isReachable(timeoutMs)) {
                val latency = System.currentTimeMillis() - start
                mapOf("alive" to true, "latencyMs" to latency, "method" to "icmp")
            } else {
                // ICMP blocked or timed out - try TCP fallback
                tcpFallback(host, timeoutMs)
            }
        } catch (e: Exception) {
            mapOf("alive" to false, "latencyMs" to 0L, "method" to "unreachable")
        }
    }

    /**
     * TCP connect fallback.
     * Tries a short list of common ports in order.
     * Closes the socket immediately after a successful connect - we do NOT
     * send any data, so the cost is minimal (SYN/SYN-ACK only).
     */
    private fun tcpFallback(host: String, timeoutMs: Int): Map<String, Any> {
        val ports = listOf(80, 443, 22, 3389, 8080, 21, 25)
        for (port in ports) {
            val start = System.currentTimeMillis()
            try {
                Socket().use { socket ->
                    socket.connect(InetSocketAddress(host, port), timeoutMs)
                    val latency = System.currentTimeMillis() - start
                    return mapOf("alive" to true, "latencyMs" to latency, "method" to "tcp:$port")
                }
            } catch (_: Exception) { /* try next port */ }
        }
        return mapOf("alive" to false, "latencyMs" to 0L, "method" to "unreachable")
    }

    /**
     * Scan the given /24 subnet (e.g. "192.168.1").
     *
     * Battery-saving design:
     *   - Uses a semaphore to cap concurrent coroutines at [maxParallel] (default 8).
     *     More parallel probes are faster but consume more CPU/radio.
     *   - Skips .0 (network address) and .255 (broadcast).
     *   - Short timeouts avoid holding the radio active for long.
     */
    private suspend fun scanSubnet(
        subnet: String,
        timeoutMs: Int,
        maxParallel: Int
    ): List<Map<String, Any>> {
        val semaphore = Semaphore(maxParallel)
        val results = mutableListOf<Map<String, Any>>()
        val mutex = Mutex()

        coroutineScope {
            val jobs = (1..254).map { i ->
                val ip = "$subnet.$i"
                async {
                    semaphore.withPermit {
                        val result = pingHost(ip, timeoutMs)
                        if (result["alive"] == true) {
                            // Resolve hostname lazily; getHostName() can block, so wrap carefully.
                            val hostname = try {
                                InetAddress.getByName(ip).hostName
                            } catch (_: Exception) { ip }

                            val entry = result.toMutableMap<String, Any>()
                            entry["ip"] = ip
                            entry["hostname"] = hostname
                            mutex.withLock { results.add(entry) }
                        }
                    }
                }
            }
            jobs.awaitAll()
        }
        return results
    }
}
