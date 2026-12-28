package com.homecare.common.security;

import com.homecare.common.config.HomecareProperties;
import com.homecare.common.exception.BusinessException;
import com.homecare.common.result.ErrorCode;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.ExpiredJwtException;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.SignatureAlgorithm;
import io.jsonwebtoken.security.Keys;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.util.Date;

/**
 * JWT 签发与校验（HS256）：载荷含账号 ID、姓名、手机号、角色、机构与所属端；
 * 解析时按 RoleConfig 重新装载角色名、权限点与菜单，不从令牌信任权限列表。
 */
@Component
public class JwtUtils {

    private static final String CLAIM_NAME = "name";
    private static final String CLAIM_PHONE = "phone";
    private static final String CLAIM_ROLE = "role";
    private static final String CLAIM_ORG = "orgId";
    private static final String CLAIM_END = "end";

    private final SecretKey key;
    private final long expireMillis;

    public JwtUtils(HomecareProperties properties) {
        this.key = Keys.hmacShaKeyFor(normalizeSecret(properties.getJwt().getSecret()));
        this.expireMillis = properties.getJwt().getExpireHours() * 3_600_000L;
    }

    public String generate(LoginUser user) {
        long now = System.currentTimeMillis();
        return Jwts.builder()
                .setSubject(String.valueOf(user.getAccountId()))
                .claim(CLAIM_NAME, user.getName())
                .claim(CLAIM_PHONE, user.getPhone())
                .claim(CLAIM_ROLE, user.getRoleCode())
                .claim(CLAIM_ORG, user.getOrgId() == null ? null : String.valueOf(user.getOrgId()))
                .claim(CLAIM_END, user.getEnd())
                .setIssuedAt(new Date(now))
                .setExpiration(new Date(now + expireMillis))
                .signWith(key, SignatureAlgorithm.HS256)
                .compact();
    }

    public LoginUser parse(String token) {
        try {
            Claims claims = Jwts.parserBuilder().setSigningKey(key).build().parseClaimsJws(token).getBody();
            LoginUser user = new LoginUser();
            user.setAccountId(Long.valueOf(claims.getSubject()));
            user.setName(claims.get(CLAIM_NAME, String.class));
            user.setPhone(claims.get(CLAIM_PHONE, String.class));
            user.setRoleCode(claims.get(CLAIM_ROLE, String.class));
            String orgId = claims.get(CLAIM_ORG, String.class);
            user.setOrgId(orgId == null ? null : Long.valueOf(orgId));
            RoleConfig.apply(user);
            return user;
        } catch (ExpiredJwtException e) {
            throw new BusinessException(ErrorCode.UNAUTHORIZED, "登录已过期，请重新登录");
        } catch (JwtException | IllegalArgumentException e) {
            throw new BusinessException(ErrorCode.UNAUTHORIZED, "登录凭证无效，请重新登录");
        }
    }

    private static byte[] normalizeSecret(String secret) {
        byte[] bytes = (secret == null ? "" : secret).getBytes(StandardCharsets.UTF_8);
        if (bytes.length >= 32) {
            return bytes;
        }
        byte[] padded = new byte[32];
        System.arraycopy(bytes, 0, padded, 0, bytes.length);
        return padded;
    }
}
