package com.homecare.common.security;

import com.homecare.common.exception.BusinessException;
import com.homecare.common.result.ErrorCode;

/**
 * 登录上下文（ThreadLocal）：由 AuthInterceptor 填充与清理；控制器与服务层通过静态方法读取当前登录人。
 */
public final class AuthContext {

    private static final ThreadLocal<LoginUser> HOLDER = new ThreadLocal<>();

    private AuthContext() {
    }

    public static void set(LoginUser user) {
        HOLDER.set(user);
    }

    public static LoginUser get() {
        return HOLDER.get();
    }

    public static LoginUser require() {
        LoginUser user = HOLDER.get();
        if (user == null) {
            throw new BusinessException(ErrorCode.UNAUTHORIZED, "未登录或登录凭证缺失");
        }
        return user;
    }

    public static void clear() {
        HOLDER.remove();
    }

    public static Long userId() {
        return require().getAccountId();
    }

    public static String roleCode() {
        return require().getRoleCode();
    }

    public static Long orgId() {
        return require().getOrgId();
    }

    public static boolean isAdmin() {
        LoginUser user = HOLDER.get();
        return user != null && "ADMIN".equals(user.getRoleCode());
    }
}
