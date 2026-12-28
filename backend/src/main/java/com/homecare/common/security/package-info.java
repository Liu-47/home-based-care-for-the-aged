/**
 * 公共鉴权与权限（负责人：组长）：JWT 签发与校验（JwtUtils）、鉴权拦截器（AuthInterceptor）、
 * 登录上下文（AuthContext）、角色菜单与权限点（RoleConfig）、机构级行数据范围（DataScope）、
 * 验证码暂存（VerificationCodeStore）。三端只调用 AuthContext / DataScope，不各自实现鉴权。
 */
package com.homecare.common.security;
