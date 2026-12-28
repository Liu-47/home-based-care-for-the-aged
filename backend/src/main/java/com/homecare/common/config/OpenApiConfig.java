package com.homecare.common.config;

import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Info;
import org.springdoc.core.models.GroupedOpenApi;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * 接口文档：Swagger UI 位于 /swagger-ui/index.html，按公共能力与三端分为 common / s1 / s2 / s3 四组。
 */
@Configuration
public class OpenApiConfig {

    @Bean
    public OpenAPI homecareOpenApi() {
        return new OpenAPI().info(new Info()
                .title("居家养老管理系统接口文档")
                .version("v0.1")
                .description("公共能力 /api/common 与三端接口 /api/s1、/api/s2、/api/s3。除健康检查、获取验证码、登录外，"
                        + "均需请求头 Authorization: Bearer <token>（登录接口 /api/common/auth/login 返回）。"));
    }

    @Bean
    public GroupedOpenApi commonGroup() {
        return GroupedOpenApi.builder().group("common").pathsToMatch("/api/common/**").build();
    }

    @Bean
    public GroupedOpenApi s1Group() {
        return GroupedOpenApi.builder().group("s1").pathsToMatch("/api/s1/**").build();
    }

    @Bean
    public GroupedOpenApi s2Group() {
        return GroupedOpenApi.builder().group("s2").pathsToMatch("/api/s2/**").build();
    }

    @Bean
    public GroupedOpenApi s3Group() {
        return GroupedOpenApi.builder().group("s3").pathsToMatch("/api/s3/**").build();
    }
}
