package com.homecare.common.security;

import com.homecare.common.config.HomecareProperties;
import org.springframework.stereotype.Component;

import java.security.SecureRandom;
import java.time.Instant;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * 短信验证码暂存（课程演示不接真实短信通道）：内存存储，默认 5 分钟有效、一次性使用、重发覆盖旧码。
 */
@Component
public class VerificationCodeStore {

    private record Entry(String code, Instant expireAt) {
    }

    private final Map<String, Entry> codes = new ConcurrentHashMap<>();
    private final SecureRandom random = new SecureRandom();
    private final long expireSeconds;

    public VerificationCodeStore(HomecareProperties properties) {
        this.expireSeconds = properties.getAuth().getCodeExpireSeconds();
    }

    public String issue(String phone) {
        String code = String.format("%06d", random.nextInt(1_000_000));
        codes.put(phone, new Entry(code, Instant.now().plusSeconds(expireSeconds)));
        cleanup();
        return code;
    }

    public boolean verify(String phone, String code) {
        if (phone == null || code == null) {
            return false;
        }
        Entry entry = codes.get(phone);
        if (entry == null) {
            return false;
        }
        if (Instant.now().isAfter(entry.expireAt())) {
            codes.remove(phone, entry);
            return false;
        }
        if (!entry.code().equals(code.trim())) {
            return false;
        }
        codes.remove(phone, entry);
        return true;
    }

    public long getExpireSeconds() {
        return expireSeconds;
    }

    private void cleanup() {
        Instant now = Instant.now();
        codes.entrySet().removeIf(e -> now.isAfter(e.getValue().expireAt()));
    }
}
