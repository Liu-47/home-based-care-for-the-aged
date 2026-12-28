package com.homecare.common.controller;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.homecare.common.entity.Account;
import com.homecare.common.exception.BusinessException;
import com.homecare.common.mapper.AccountMapper;
import com.homecare.common.result.ErrorCode;
import com.homecare.common.result.Result;
import com.homecare.common.security.AuthContext;
import com.homecare.common.security.JwtUtils;
import com.homecare.common.security.LoginUser;
import com.homecare.common.security.RoleConfig;
import com.homecare.common.security.VerificationCodeStore;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.core.env.Environment;
import org.springframework.core.env.Profiles;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * 公共认证：手机号 + 短信验证码登录（课程演示不发真实短信，dev 环境验证码随响应返回便于联调）。
 * 登录成功返回 JWT、用户信息、按钮权限点与菜单；三端请求统一携带 Authorization: Bearer &lt;token&gt;。
 */
@Tag(name = "公共-认证", description = "验证码、登录、当前用户、退出、续期")
@RestController
@RequestMapping("/api/common/auth")
@Validated
public class AuthController {

    private static final Logger log = LoggerFactory.getLogger(AuthController.class);
    private static final String PHONE_REGEX = "^1\\d{10}$";

    private final AccountMapper accountMapper;
    private final JwtUtils jwtUtils;
    private final VerificationCodeStore codeStore;
    private final Environment environment;

    public AuthController(AccountMapper accountMapper, JwtUtils jwtUtils,
                          VerificationCodeStore codeStore, Environment environment) {
        this.accountMapper = accountMapper;
        this.jwtUtils = jwtUtils;
        this.codeStore = codeStore;
        this.environment = environment;
    }

    public record SendCodeReq(@NotBlank(message = "请输入手机号")
                              @Pattern(regexp = PHONE_REGEX, message = "手机号格式不正确") String phone) {
    }

    public record LoginReq(@NotBlank(message = "请输入手机号")
                           @Pattern(regexp = PHONE_REGEX, message = "手机号格式不正确") String phone,
                           @NotBlank(message = "请输入验证码") String code) {
    }

    public record UserVo(String accountId, String name, String phone, String roleCode, String roleName,
                         String orgId, String end) {
    }

    public record MenuVo(String title, String path) {
    }

    public record LoginResp(String token, UserVo user, List<String> permissions, List<MenuVo> menus) {
    }

    public record MeResp(UserVo user, List<String> permissions, List<MenuVo> menus) {
    }

    public record TokenResp(String token) {
    }

    @Operation(summary = "获取登录验证码")
    @PostMapping("/code")
    public Result<Map<String, Object>> sendCode(@Valid @RequestBody SendCodeReq req) {
        String code = codeStore.issue(req.phone());
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("expireSeconds", codeStore.getExpireSeconds());
        if (environment.acceptsProfiles(Profiles.of("dev"))) {
            log.info("开发环境登录验证码 {} -> {}", maskPhone(req.phone()), code);
            data.put("mockCode", code);
        } else {
            log.info("登录验证码已生成 {}（课程演示未接入真实短信通道）", maskPhone(req.phone()));
        }
        return Result.ok(data);
    }

    @Operation(summary = "手机号验证码登录")
    @PostMapping("/login")
    public Result<LoginResp> login(@Valid @RequestBody LoginReq req) {
        if (!codeStore.verify(req.phone(), req.code())) {
            throw new BusinessException(ErrorCode.BAD_REQUEST.getCode(), "验证码错误或已过期，请重新获取");
        }
        Account account = accountMapper.selectOne(Wrappers.<Account>lambdaQuery()
                .eq(Account::getPhone, req.phone()));
        if (account == null) {
            throw new BusinessException(ErrorCode.NOT_FOUND.getCode(), "账号不存在，请联系社区帮办员或管理员开户");
        }
        if (account.getStatus() == null || account.getStatus() != 1) {
            throw new BusinessException(ErrorCode.FORBIDDEN.getCode(), "账号已停用或锁定，请联系管理员");
        }
        accountMapper.update(null, Wrappers.<Account>lambdaUpdate()
                .eq(Account::getId, account.getId())
                .set(Account::getLastLoginAt, LocalDateTime.now()));
        LoginUser user = buildUser(account);
        String token = jwtUtils.generate(user);
        return Result.ok(new LoginResp(token, toVo(user), user.getPermissions(), toMenus(user)));
    }

    @Operation(summary = "当前登录人信息（含权限点与菜单）")
    @GetMapping("/me")
    public Result<MeResp> me() {
        LoginUser user = AuthContext.require();
        return Result.ok(new MeResp(toVo(user), user.getPermissions(), toMenus(user)));
    }

    @Operation(summary = "刷新令牌（需携带未过期的原令牌）")
    @PostMapping("/refresh")
    public Result<TokenResp> refresh() {
        return Result.ok(new TokenResp(jwtUtils.generate(AuthContext.require())));
    }

    @Operation(summary = "退出登录（无状态令牌由前端清除本地凭证）")
    @PostMapping("/logout")
    public Result<Void> logout() {
        return Result.ok();
    }

    private LoginUser buildUser(Account account) {
        LoginUser user = new LoginUser();
        user.setAccountId(account.getId());
        user.setName(account.getName());
        user.setPhone(account.getPhone());
        user.setRoleCode(account.getRoleCode());
        user.setOrgId(account.getOrgId());
        RoleConfig.apply(user);
        return user;
    }

    private UserVo toVo(LoginUser user) {
        return new UserVo(
                String.valueOf(user.getAccountId()),
                user.getName(),
                maskPhone(user.getPhone()),
                user.getRoleCode(),
                user.getRoleName(),
                user.getOrgId() == null ? null : String.valueOf(user.getOrgId()),
                user.getEnd());
    }

    private List<MenuVo> toMenus(LoginUser user) {
        if (user.getMenus() == null) {
            return List.of();
        }
        return user.getMenus().stream().map(m -> new MenuVo(m.title(), m.path())).toList();
    }

    private static String maskPhone(String phone) {
        if (phone == null || phone.length() < 7) {
            return phone;
        }
        return phone.substring(0, 3) + "****" + phone.substring(phone.length() - 4);
    }
}
