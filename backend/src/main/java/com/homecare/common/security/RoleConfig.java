package com.homecare.common.security;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * 角色配置（与 t_account.role_code 及 sql/02_seed.sql 字典一致）：角色 → 中文名、所属端、按钮权限点、菜单。
 * 三端页面落地后由组长在 ROLES 中追加菜单；页面按钮用 v-permission="'权限点'" 控制。
 */
public final class RoleConfig {

    public record Menu(String title, String path) {
    }

    public record RoleInfo(String code, String name, String end, List<String> permissions, List<Menu> menus) {
    }

    private static final Map<String, RoleInfo> ROLES = new LinkedHashMap<>();

    static {
        register(new RoleInfo("ELDER", "长者", "s1",
                List.of("order:create", "order:confirm", "evaluation:submit", "complaint:submit", "profile:view"),
                List.of(new Menu("首页", "/s1"))));
        register(new RoleInfo("FAMILY", "家属", "s1",
                List.of("order:create", "order:confirm", "evaluation:submit", "complaint:submit", "profile:view", "binding:manage"),
                List.of(new Menu("首页", "/s1"))));
        register(new RoleInfo("STAFF", "护工", "s2",
                List.of("order:take", "order:serve", "health:upload", "event:report"),
                List.of(new Menu("工单", "/s2"))));
        register(new RoleInfo("DISPATCH", "调度员", "s3",
                List.of("order:accept", "order:dispatch"),
                List.of(new Menu("工作台", "/s3"))));
        register(new RoleInfo("ORG_ADMIN", "机构管理员", "s3",
                List.of("order:dispatch", "staff:manage", "cert:submit"),
                List.of(new Menu("工作台", "/s3"))));
        register(new RoleInfo("COMMUNITY", "社区", "s3",
                List.of("order:accept", "order:confirm", "complaint:handle", "inspection:manage", "subsidy:manage"),
                List.of(new Menu("工作台", "/s3"))));
        register(new RoleInfo("FINANCE", "财务", "s3",
                List.of("settlement:manage", "subsidy:manage", "report:view"),
                List.of(new Menu("工作台", "/s3"))));
        register(new RoleInfo("REG", "监管", "s3",
                List.of("price:manage", "inspection:manage", "report:view", "audit:view"),
                List.of(new Menu("工作台", "/s3"))));
        register(new RoleInfo("ADMIN", "运维", "s3",
                List.of("*"),
                List.of(new Menu("工作台", "/s3"))));
    }

    private RoleConfig() {
    }

    private static void register(RoleInfo info) {
        ROLES.put(info.code(), info);
    }

    public static RoleInfo get(String roleCode) {
        return roleCode == null ? null : ROLES.get(roleCode);
    }

    public static String nameOf(String roleCode) {
        RoleInfo info = get(roleCode);
        return info == null ? roleCode : info.name();
    }

    public static String endOf(String roleCode) {
        RoleInfo info = get(roleCode);
        return info == null ? null : info.end();
    }

    public static void apply(LoginUser user) {
        RoleInfo info = get(user.getRoleCode());
        if (info == null) {
            user.setRoleName(user.getRoleCode());
            user.setEnd(null);
            user.setPermissions(List.of());
            user.setMenus(List.of());
            return;
        }
        user.setRoleName(info.name());
        user.setEnd(info.end());
        user.setPermissions(info.permissions());
        user.setMenus(info.menus());
    }
}
