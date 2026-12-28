package com.homecare.common.security;

import lombok.Data;

import java.util.List;

/**
 * 登录态：鉴权成功后由 AuthInterceptor 放入 AuthContext；三端通过 AuthContext.require() 读取当前登录人。
 */
@Data
public class LoginUser {

    private Long accountId;
    private String name;
    private String phone;
    private String roleCode;
    private String roleName;
    private Long orgId;
    private String end;
    private List<String> permissions;
    private List<RoleConfig.Menu> menus;
}
