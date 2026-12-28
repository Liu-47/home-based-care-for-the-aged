package com.homecare.common.controller;

import com.homecare.common.result.Result;
import com.homecare.common.service.FileStorageService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

/**
 * 公共文件上传：服务前后照片、健康/事件凭证、评价语音等统一入口。
 */
@Tag(name = "公共-文件", description = "文件上传与访问")
@RestController
@RequestMapping("/api/common/files")
public class FileController {

    private final FileStorageService storageService;

    public FileController(FileStorageService storageService) {
        this.storageService = storageService;
    }

    @Operation(summary = "上传文件（图片 / PDF / 语音，单文件 ≤ 10MB）")
    @PostMapping("/upload")
    public Result<FileStorageService.FileInfo> upload(@RequestParam("file") MultipartFile file) {
        return Result.ok(storageService.store(file));
    }
}
