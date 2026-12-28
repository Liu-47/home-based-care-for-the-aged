package com.homecare.common.security;

import com.homecare.common.exception.BusinessException;
import com.homecare.common.result.ErrorCode;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerInterceptor;

/**
 * 全局 JWT 鉴权拦截器：校验 Bearer Token 并写入 AuthContext；/api/s1|s2|s3 仅限所属端角色访问（ADMIN 放行）。
 * 免鉴权：OPTIONS 预检、健康检查、获取验证码、登录（WebMvcConfig 排除）与 GET 上传文件访问。
 */
@Component
public class AuthInterceptor implements HandlerInterceptor {

    private final JwtUtils jwtUtils;

    public AuthInterceptor(JwtUtils jwtUtils) {
        this.jwtUtils = jwtUtils;
    }

    @Override
    public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) {
        if ("OPTIONS".equalsIgnoreCase(request.getMethod())) {
            return true;
        }
        String uri = request.getRequestURI();
        if ("GET".equalsIgnoreCase(request.getMethod()) && uri.startsWith("/api/common/files/")) {
            return true;
        }
        String header = request.getHeader("Authorization");
        if (header == null || !header.startsWith("Bearer ")) {
            throw new BusinessException(ErrorCode.UNAUTHORIZED, "未登录或登录凭证缺失");
        }
        String token = header.substring(7).trim();
        if (token.isEmpty()) {
            throw new BusinessException(ErrorCode.UNAUTHORIZED, "未登录或登录凭证缺失");
        }
        LoginUser user = jwtUtils.parse(token);
        String requiredEnd = requiredEnd(uri);
        if (requiredEnd != null && !"ADMIN".equals(user.getRoleCode()) && !requiredEnd.equals(user.getEnd())) {
            throw new BusinessException(ErrorCode.FORBIDDEN, "当前角色（" + user.getRoleName() + "）无权访问该端接口");
        }
        AuthContext.set(user);
        return true;
    }

    @Override
    public void afterCompletion(HttpServletRequest request, HttpServletResponse response, Object handler, Exception ex) {
        AuthContext.clear();
    }

    private static String requiredEnd(String uri) {
        if (uri.equals("/api/s1") || uri.startsWith("/api/s1/")) {
            return "s1";
        }
        if (uri.equals("/api/s2") || uri.startsWith("/api/s2/")) {
            return "s2";
        }
        if (uri.equals("/api/s3") || uri.startsWith("/api/s3/")) {
            return "s3";
        }
        return null;
    }
}
