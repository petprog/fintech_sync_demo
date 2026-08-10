package com.demo.fintech_sync_demo

import okhttp3.CertificatePinner
import okhttp3.OkHttpClient
import okhttp3.Request
import java.io.IOException
import java.security.MessageDigest
import java.security.cert.X509Certificate
import javax.net.ssl.SSLContext
import javax.net.ssl.TrustManager
import javax.net.ssl.X509TrustManager

/**
 * Native certificate pinning for Android using OkHttp's CertificatePinner.
 *
 * ╔══════════════════════════════════════════════════════════════════════════╗
 * ║  INTERVIEW TALKING POINT — "When have you written Kotlin for Flutter?"║
 * ║                                                                        ║
 * ║  This is real OkHttp certificate pinning, not a plugin wrapper.       ║
 * ║  The CertificatePinner validates the server's public key hash         ║
 * ║  during the TLS handshake, before any response data is decrypted.     ║
 * ║                                                                        ║
 * ║  Why OkHttp for Android (vs. HttpsURLConnection)?                     ║
 * ║  - OkHttp's CertificatePinner API is cleaner and well-tested.        ║
 * ║  - OkHttp is already a transitive dependency of many Android libs.    ║
 * ║  - Built-in support for backup pins and wildcard domains.             ║
 * ╚══════════════════════════════════════════════════════════════════════════╝
 */
class CertPinning {

    /**
     * SHA-256 SPKI hashes of the server's public key.
     *
     * To generate these from your server's certificate:
     * ```bash
     * openssl s_client -connect api.demo-fintech.app:443 -servername api.demo-fintech.app 2>/dev/null \
     *   | openssl x509 -pubkey -noout \
     *   | openssl pkey -pubin -outform DER \
     *   | openssl dgst -sha256 -binary \
     *   | base64
     * ```
     *
     * IMPORTANT: Always include at least one backup pin.
     * If your primary key is compromised, the backup ensures the app
     * can still connect after key rotation without a store update.
     */
    private val certificatePinner = CertificatePinner.Builder()
        // Primary pin (replace with your actual hash)
        .add("api.demo-fintech.app", "sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=")
        // Backup pin (replace with your backup hash)
        .add("api.demo-fintech.app", "sha256/BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB=")
        .build()

    /**
     * OkHttp client configured with certificate pinning.
     *
     * [Interview note — TLS 1.2+ Enforcement]:
     * On Android API 20+, TLS 1.2 is enabled by default.
     * For API 16-19, you'd need a custom SSLSocketFactory.
     * This demo targets API 21+ (minSdk in build.gradle), so TLS 1.2
     * is guaranteed without extra configuration.
     */
    private val pinnedClient = OkHttpClient.Builder()
        .certificatePinner(certificatePinner)
        .build()

    /**
     * Verify a server's certificate against our pinned hashes.
     *
     * Makes a HEAD request to the target host. If OkHttp's CertificatePinner
     * rejects the certificate, the request throws an SSLPeerUnverifiedException.
     *
     * @param host The hostname to verify (e.g., "api.demo-fintech.app")
     * @param callback Called with `true` if the cert is valid, `false` otherwise
     */
    fun verifyCertificate(host: String, callback: (Boolean) -> Unit) {
        Thread {
            try {
                val request = Request.Builder()
                    .url("https://$host")
                    .head() // HEAD request — no body transfer, minimal bandwidth
                    .build()

                pinnedClient.newCall(request).execute().use { response ->
                    // If we reach here, the certificate matched our pins
                    callback(true)
                }
            } catch (e: javax.net.ssl.SSLPeerUnverifiedException) {
                // Certificate hash didn't match our pins — potential MITM
                //
                // [Interview note — Fail Closed]:
                // We return false (reject), NOT true (allow).
                // This is "fail closed" security: when in doubt, block.
                callback(false)
            } catch (e: IOException) {
                // Network error — not a pinning failure, but we still fail closed
                callback(false)
            }
        }.start()
    }
}
