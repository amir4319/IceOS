package com.iceos.updater;

import android.os.Build;
import android.util.Base64;

import org.json.JSONException;
import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.InputStream;
import java.security.KeyFactory;
import java.security.PublicKey;
import java.security.Signature;
import java.security.spec.X509EncodedKeySpec;
import java.util.Enumeration;
import java.util.HashSet;
import java.util.Locale;
import java.util.Set;
import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;

/**
 * Fail-closed verifier for the IceOS update bundle format.
 *
 * The release public key is provisioned by the product build at
 * /system/etc/security/iceos-release-ed25519.pub. Its contents must be
 * Base64-encoded X.509 SubjectPublicKeyInfo DER for an Ed25519 key.
 *
 * This class verifies a bundle only; it deliberately does not install it.
 */
final class UpdateBundleVerifier {
    static final String TRUST_KEY_PATH =
            "/system/etc/security/iceos-release-ed25519.pub";
    private static final String MANIFEST = "META-INF/iceos-update.json";
    private static final String SIGNATURE = "META-INF/iceos-update.sig";
    private static final String PAYLOAD = "payload.bin";
    private static final int MAX_MANIFEST_BYTES = 64 * 1024;
    private static final int MAX_SIGNATURE_TEXT_BYTES = 4096;
    private static final long MAX_PAYLOAD_BYTES = 8L * 1024L * 1024L * 1024L;

    static final class Result {
        final boolean verified;
        final String message;
        final String product;
        final String architecture;
        final String version;
        final String channel;
        final String payloadType;
        final String keyId;
        final String releaseNotes;
        final long payloadSize;
        final String payloadSha256;
        final long targetBuildTimestamp;

        Result(boolean verified, String message, JSONObject json) {
            this.verified = verified;
            this.message = message;
            product = json == null ? "" : json.optString("product", "");
            architecture = json == null ? "" : json.optString("architecture", "");
            version = json == null ? "" : json.optString("target_version", "");
            channel = json == null ? "" : json.optString("channel", "");
            payloadType = json == null ? "" : json.optString("payload_type", "");
            keyId = json == null ? "" : json.optString("key_id", "");
            releaseNotes = json == null ? "" : json.optString("release_notes", "");
            payloadSize = json == null ? 0 : json.optLong("payload_size", 0);
            payloadSha256 = json == null ? "" : json.optString("payload_sha256", "");
            targetBuildTimestamp = json == null ? 0 : json.optLong("target_build_timestamp", 0);
        }
    }

    private UpdateBundleVerifier() {}

    static Result verify(File bundle) {
        JSONObject manifestJson = null;
        try (ZipFile zip = new ZipFile(bundle)) {
            Set<String> names = new HashSet<>();
            Enumeration<? extends ZipEntry> entries = zip.entries();
            int entryCount = 0;
            while (entries.hasMoreElements()) {
                ZipEntry entry = entries.nextElement();
                entryCount++;
                if (!names.add(entry.getName())) {
                    return fail("بسته دارای ورودی تکراری است.", null);
                }
                if (entry.isDirectory()) {
                    return fail("پوشهٔ اضافی در بسته مجاز نیست.", null);
                }
            }
            if (entryCount != 3 || !names.contains(MANIFEST)
                    || !names.contains(SIGNATURE) || !names.contains(PAYLOAD)) {
                return fail("ساختار بسته معتبر نیست؛ سه ورودی الزامی یافت نشد.", null);
            }

            byte[] manifestBytes = readBounded(zip.getInputStream(zip.getEntry(MANIFEST)),
                    MAX_MANIFEST_BYTES);
            byte[] signatureText = readBounded(zip.getInputStream(zip.getEntry(SIGNATURE)),
                    MAX_SIGNATURE_TEXT_BYTES);
            byte[] signatureBytes;
            try {
                signatureBytes = Base64.decode(new String(signatureText, "UTF-8").trim(),
                        Base64.DEFAULT);
            } catch (IllegalArgumentException ex) {
                return fail("قالب امضای دیجیتال معتبر نیست.", null);
            }
            if (signatureBytes.length != 64) {
                return fail("طول امضای Ed25519 معتبر نیست.", null);
            }

            TrustedKey trustedKey = loadTrustedKey();
            if (trustedKey == null) {
                return fail("کلید عمومی انتشار IceOS در ایمیج سیستم نصب نشده است؛ بسته رد شد.", null);
            }

            Signature verifier = Signature.getInstance("Ed25519");
            verifier.initVerify(trustedKey.publicKey);
            verifier.update(manifestBytes);
            if (!verifier.verify(signatureBytes)) {
                return fail("امضای دیجیتال بسته معتبر نیست.", null);
            }

            try {
                manifestJson = new JSONObject(new String(manifestBytes, "UTF-8"));
            } catch (JSONException ex) {
                return fail("مانیفست امضاشده JSON معتبر نیست.", null);
            }

            String declaredKeyId = requiredString(manifestJson, "key_id");
            if (!trustedKey.keyId.equalsIgnoreCase(declaredKeyId)) {
                return fail("شناسهٔ کلید مانیفست با کلید مورداعتماد مطابقت ندارد.", manifestJson);
            }

            String format = requiredString(manifestJson, "format_version");
            if (!"1".equals(format)) return fail("نسخهٔ قالب بسته پشتیبانی نمی‌شود.", manifestJson);

            String product = requiredString(manifestJson, "product");
            if (!product.equals(Build.PRODUCT) && !product.equals(Build.DEVICE)) {
                return fail("این بسته برای محصول دیگری ساخته شده است.", manifestJson);
            }

            String architecture = requiredString(manifestJson, "architecture");
            if (!"x86_64".equals(architecture) || !supportsX86_64()) {
                return fail("معماری بسته با این دستگاه سازگار نیست.", manifestJson);
            }

            String type = requiredString(manifestJson, "payload_type");
            if (!"full".equals(type) && !"incremental".equals(type)
                    && !"recovery".equals(type)) {
                return fail("نوع بستهٔ سیستم‌عامل پشتیبانی نمی‌شود.", manifestJson);
            }

            String source = requiredString(manifestJson, "source_fingerprint");
            if ("incremental".equals(type) && !Build.FINGERPRINT.equals(source)) {
                return fail("نسخهٔ مبدأ بسته با سیستم نصب‌شده مطابقت ندارد.", manifestJson);
            }
            if (!"incremental".equals(type) && !"*".equals(source)
                    && !Build.FINGERPRINT.equals(source)) {
                return fail("محدودیت نسخهٔ مبدأ بسته برقرار نیست.", manifestJson);
            }

            long targetTime = manifestJson.getLong("target_build_timestamp");
            if (targetTime <= Build.TIME) {
                return fail("نسخهٔ هدف قدیمی‌تر یا هم‌سطح نسخهٔ نصب‌شده است.", manifestJson);
            }

            long declaredSize = manifestJson.getLong("payload_size");
            ZipEntry payloadEntry = zip.getEntry(PAYLOAD);
            if (declaredSize <= 0 || declaredSize > MAX_PAYLOAD_BYTES
                    || payloadEntry.getSize() != declaredSize) {
                return fail("اندازهٔ محموله با مانیفست مطابقت ندارد.", manifestJson);
            }

            String expectedHash = requiredString(manifestJson, "payload_sha256")
                    .toLowerCase(Locale.ROOT);
            if (!expectedHash.matches("[0-9a-f]{64}")) {
                return fail("SHA-256 اعلام‌شده معتبر نیست.", manifestJson);
            }
            String actualHash = sha256(zip.getInputStream(payloadEntry));
            if (!expectedHash.equals(actualHash)) {
                return fail("محتوای محموله با SHA-256 امضاشده مطابقت ندارد.", manifestJson);
            }

            requiredString(manifestJson, "target_version");
            requiredString(manifestJson, "channel");
            return new Result(true, "امضای انتشار و محتوای بسته معتبر است؛ نصب هنوز فعال نیست.",
                    manifestJson);
        } catch (Exception ex) {
            String message = ex.getMessage();
            return fail(message == null ? "بررسی بسته ناموفق بود." : message, manifestJson);
        }
    }

    private static final class TrustedKey {
        final PublicKey publicKey;
        final String keyId;

        TrustedKey(PublicKey publicKey, String keyId) {
            this.publicKey = publicKey;
            this.keyId = keyId;
        }
    }

    private static TrustedKey loadTrustedKey() {
        File keyFile = new File(TRUST_KEY_PATH);
        if (!keyFile.isFile() || !keyFile.canRead()) return null;
        try (InputStream input = new FileInputStream(keyFile)) {
            byte[] encoded = readBounded(input, 8192);
            byte[] der = Base64.decode(new String(encoded, "UTF-8").trim(), Base64.DEFAULT);
            PublicKey key = KeyFactory.getInstance("Ed25519")
                    .generatePublic(new X509EncodedKeySpec(der));
            java.security.MessageDigest digest = java.security.MessageDigest.getInstance("SHA-256");
            byte[] fingerprint = digest.digest(der);
            StringBuilder id = new StringBuilder(64);
            for (byte b : fingerprint) id.append(String.format(Locale.ROOT, "%02x", b & 0xff));
            return new TrustedKey(key, id.toString());
        } catch (Exception ex) {
            return null;
        }
    }

    private static boolean supportsX86_64() {
        for (String abi : Build.SUPPORTED_ABIS) {
            if ("x86_64".equalsIgnoreCase(abi)) return true;
        }
        return false;
    }

    private static String requiredString(JSONObject json, String key) throws JSONException {
        String value = json.getString(key);
        if (value == null || value.trim().isEmpty()) {
            throw new JSONException("فیلد الزامی مانیفست خالی است: " + key);
        }
        return value.trim();
    }

    private static byte[] readBounded(InputStream input, int limit) throws Exception {
        if (input == null) throw new IllegalStateException("ورودی بسته وجود ندارد.");
        try (InputStream in = input; ByteArrayOutputStream out = new ByteArrayOutputStream()) {
            byte[] buffer = new byte[8192];
            int count;
            int total = 0;
            while ((count = in.read(buffer)) != -1) {
                total += count;
                if (total > limit) throw new IllegalStateException("اندازهٔ فراداده بیش از حد مجاز است.");
                out.write(buffer, 0, count);
            }
            return out.toByteArray();
        }
    }

    private static String sha256(InputStream input) throws Exception {
        java.security.MessageDigest digest = java.security.MessageDigest.getInstance("SHA-256");
        try (InputStream in = input) {
            byte[] buffer = new byte[64 * 1024];
            int count;
            long total = 0;
            while ((count = in.read(buffer)) != -1) {
                total += count;
                if (total > MAX_PAYLOAD_BYTES) {
                    throw new IllegalStateException("حجم محموله از سقف مجاز بیشتر است.");
                }
                digest.update(buffer, 0, count);
            }
        }
        StringBuilder out = new StringBuilder(64);
        for (byte b : digest.digest()) out.append(String.format(Locale.ROOT, "%02x", b & 0xff));
        return out.toString();
    }

    private static Result fail(String message, JSONObject json) {
        return new Result(false, message, json);
    }
}
