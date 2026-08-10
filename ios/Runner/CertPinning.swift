import Foundation
import Security
import CommonCrypto
import Flutter

/// Native certificate pinning via SPKI hash comparison.
///
/// ╔══════════════════════════════════════════════════════════════════════════╗
/// ║  INTERVIEW TALKING POINT — "When have you written Swift for Flutter?" ║
/// ║                                                                        ║
/// ║  This is NOT a plugin wrapper. It's a direct URLSessionDelegate       ║
/// ║  implementation that performs SPKI-based certificate pinning at the    ║
/// ║  TLS layer, exposed to Dart via a MethodChannel.                      ║
/// ║                                                                        ║
/// ║  Why SPKI hashes instead of full certificate hashes?                  ║
/// ║  - Certificates rotate (Let's Encrypt renews every 90 days).          ║
/// ║  - Public keys rotate less frequently.                                 ║
/// ║  - Pinning the SPKI (Subject Public Key Info) hash allows the         ║
/// ║    server to renew its certificate without breaking the pin,           ║
/// ║    as long as it uses the same key pair.                              ║
/// ║                                                                        ║
/// ║  Why native-level pinning instead of Dart-level?                      ║
/// ║  - The TLS handshake happens BEFORE any response data reaches Dart.  ║
/// ║  - A Dart-level check would still receive the (potentially            ║
/// ║    MITM-proxied) response before validating.                          ║
/// ║  - The attacker already has the plaintext request at that point.      ║
/// ╚══════════════════════════════════════════════════════════════════════════╝

class CertPinningHandler: NSObject {
    
    // MARK: - SPKI Pin Hashes
    
    /// Base64-encoded SHA-256 hashes of the server's Subject Public Key Info.
    ///
    /// To generate these hashes from your server's certificate:
    /// ```bash
    /// openssl s_client -connect api.demo-fintech.app:443 -servername api.demo-fintech.app 2>/dev/null \
    ///   | openssl x509 -pubkey -noout \
    ///   | openssl pkey -pubin -outform DER \
    ///   | openssl dgst -sha256 -binary \
    ///   | base64
    /// ```
    ///
    /// ALWAYS include a backup pin. If your primary key is compromised,
    /// the backup ensures the app can still connect after key rotation.
    private let pinnedHashes: Set<String> = [
        // Primary pin (replace with your actual hash)
        "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=",
        // Backup pin (replace with your backup hash)
        "BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB=",
    ]
    
    // MARK: - Certificate Verification
    
    /// Verify a host's certificate against our pinned SPKI hashes.
    ///
    /// Returns `true` if the certificate's public key hash matches one of
    /// our pinned hashes. Returns `false` otherwise (fail closed).
    func verifyCertificate(host: String, completion: @escaping (Bool) -> Void) {
        let url = URL(string: "https://\(host)")!
        let session = URLSession(
            configuration: .ephemeral,
            delegate: PinningDelegate(pinnedHashes: pinnedHashes),
            delegateQueue: nil
        )
        
        let task = session.dataTask(with: url) { _, response, error in
            if let httpResponse = response as? HTTPURLResponse {
                // If we got a response, the pinning delegate approved the cert
                completion(true)
            } else {
                // Connection failed — either network error or pin mismatch
                completion(false)
            }
        }
        task.resume()
    }
    
    /// Check if certificate pinning is available (always true on iOS).
    func isPinningAvailable() -> Bool {
        return true
    }
}

// MARK: - URLSession Delegate for Certificate Pinning

/// Custom URLSessionDelegate that validates the server's public key
/// against our hardcoded SPKI hashes during the TLS handshake.
private class PinningDelegate: NSObject, URLSessionDelegate {
    
    let pinnedHashes: Set<String>
    
    init(pinnedHashes: Set<String>) {
        self.pinnedHashes = pinnedHashes
    }
    
    /// Called during the TLS handshake when the server presents its certificate.
    ///
    /// [Interview note — TLS Handshake Flow]:
    /// 1. Client connects to the server.
    /// 2. Server sends its certificate chain.
    /// 3. This delegate method is called with the server trust challenge.
    /// 4. We extract the server's public key and compute its SPKI hash.
    /// 5. If the hash matches one of our pins, we accept the connection.
    /// 6. If not, we CANCEL the connection (fail closed, not fail open).
    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        // 1. Ensure this is a server trust challenge
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let serverTrust = challenge.protectionSpace.serverTrust else {
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }
        
        // 2. Get the server's certificate
        if #available(iOS 15.0, *) {
            guard let certificates = SecTrustCopyCertificateChain(serverTrust) as? [SecCertificate],
                  let serverCertificate = certificates.first else {
                completionHandler(.cancelAuthenticationChallenge, nil)
                return
            }
            
            // 3. Extract the public key and compute SPKI hash
            if let serverPublicKey = SecCertificateCopyKey(serverCertificate) {
                let serverKeyData = SecKeyCopyExternalRepresentation(serverPublicKey, nil)
                
                if let keyData = serverKeyData as Data? {
                    let hash = sha256Hash(data: keyData)
                    let hashBase64 = hash.base64EncodedString()
                    
                    // 4. Check against our pinned hashes
                    if pinnedHashes.contains(hashBase64) {
                        let credential = URLCredential(trust: serverTrust)
                        completionHandler(.useCredential, credential)
                        return
                    }
                }
            }
        }
        
        // 5. Pin mismatch — CANCEL the connection (fail closed)
        //
        // [Interview note — Fail Closed]:
        // We reject the connection rather than allowing it.
        // "Fail open" (allowing on error) would defeat the entire
        // purpose of certificate pinning, because a MITM proxy
        // would simply present a different certificate.
        completionHandler(.cancelAuthenticationChallenge, nil)
    }
    
    /// Compute SHA-256 hash of the public key data.
    private func sha256Hash(data: Data) -> Data {
        var hash = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        data.withUnsafeBytes { buffer in
            _ = CC_SHA256(buffer.baseAddress, CC_LONG(data.count), &hash)
        }
        return Data(hash)
    }
}
