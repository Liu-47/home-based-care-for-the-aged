package com.homecare.common.security;

import com.homecare.common.exception.BusinessException;
import com.homecare.common.result.ErrorCode;

/**
 * 行级数据范围（机构隔离）：三端访问机构数据前 assertOrgAccess 校验，或按 canAccessOrg 过滤列表。
 * 规则：ADMIN、REG 全局可见；其余角色仅可见本机构数据；未归属机构的账号不命中机构数据。
 */
public final class DataScope {

    private DataScope() {
    }

    public static boolean isGlobal() {
        String role = AuthContext.roleCode();
        return "ADMIN".equals(role) || "REG".equals(role);
    }

    public static boolean canAccessOrg(Long targetOrgId) {
        if (isGlobal()) {
            return true;
        }
        Long own = AuthContext.orgId();
        return own != null && own.equals(targetOrgId);
    }

    public static void assertOrgAccess(Long targetOrgId) {
        if (!canAccessOrg(targetOrgId)) {
            throw new BusinessException(ErrorCode.FORBIDDEN, "无权访问其他机构的数据");
        }
    }
}
