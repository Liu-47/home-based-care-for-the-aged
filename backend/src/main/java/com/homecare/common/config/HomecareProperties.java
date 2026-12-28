package com.homecare.common.config;

import lombok.Data;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.stereotype.Component;

/**
 * 公共配置项（application.yml 的 homecare.*）：JWT 密钥与有效期、上传目录、验证码有效期。
 */
@Data
@Component
@ConfigurationProperties(prefix = "homecare")
public class HomecareProperties {

    private Jwt jwt = new Jwt();
    private Upload upload = new Upload();
    private Auth auth = new Auth();

    @Data
    public static class Jwt {
        private String secret = "homecare-dev-secret-change-me-0123456789";
        private long expireHours = 168;
    }

    @Data
    public static class Upload {
        private String dir = "uploads";
    }

    @Data
    public static class Auth {
        private long codeExpireSeconds = 300;
    }
}
