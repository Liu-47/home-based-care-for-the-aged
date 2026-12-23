package com.homecare.common.controller;

import com.homecare.common.result.Result;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDateTime;
import java.util.Map;

/**
 * 健康检查接口：GET /api/common/health，用于确认后端服务可用。
 */
@RestController
@RequestMapping("/api/common")
public class HealthController {

    @GetMapping("/health")
    public Result<Map<String, Object>> health() {
        return Result.ok(Map.of(
                "status", "UP",
                "service", "homecare-backend",
                "time", LocalDateTime.now().toString()
        ));
    }
}
