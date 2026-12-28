package com.homecare.common.service;

import com.homecare.common.config.HomecareProperties;
import com.homecare.common.exception.BusinessException;
import com.homecare.common.result.ErrorCode;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.Locale;
import java.util.Set;
import java.util.UUID;

/**
 * 公共文件上传：仅接收图片、PDF 与语音（服务前后照片、健康/事件凭证、评价语音），UUID 重命名后存入本地上传目录，
 * 通过 /api/common/files/** 静态访问（见 WebMvcConfig）。单文件上限 10MB 与 spring.servlet.multipart 一致。
 */
@Service
public class FileStorageService {

    private static final Set<String> ALLOWED_EXT = Set.of("jpg", "jpeg", "png", "gif", "webp", "bmp",
            "pdf", "mp3", "wav", "m4a", "webm", "ogg");
    private static final long MAX_SIZE = 10L * 1024 * 1024;

    private final Path uploadDir;

    public FileStorageService(HomecareProperties properties) {
        this.uploadDir = Paths.get(properties.getUpload().getDir()).toAbsolutePath().normalize();
    }

    public record FileInfo(String fileName, String storedName, String url, long size) {
    }

    public FileInfo store(MultipartFile file) {
        if (file == null || file.isEmpty()) {
            throw new BusinessException(ErrorCode.BAD_REQUEST.getCode(), "请选择要上传的文件");
        }
        if (file.getSize() > MAX_SIZE) {
            throw new BusinessException(ErrorCode.BAD_REQUEST.getCode(), "文件大小超过限制（单文件不超过 10MB）");
        }
        String original = file.getOriginalFilename() == null ? "" : file.getOriginalFilename().replace("\\", "/");
        original = original.substring(original.lastIndexOf('/') + 1);
        String ext = "";
        int dot = original.lastIndexOf('.');
        if (dot >= 0) {
            ext = original.substring(dot + 1).toLowerCase(Locale.ROOT);
        }
        if (!ALLOWED_EXT.contains(ext)) {
            throw new BusinessException(ErrorCode.BAD_REQUEST.getCode(),
                    "不支持的文件类型：" + (ext.isEmpty() ? "未知" : ext) + "（仅支持图片、PDF 与语音）");
        }
        String storedName = UUID.randomUUID().toString().replace("-", "") + "." + ext;
        try {
            Files.createDirectories(uploadDir);
            file.transferTo(uploadDir.resolve(storedName));
        } catch (IOException e) {
            throw new BusinessException(ErrorCode.INTERNAL_ERROR.getCode(), "文件保存失败，请稍后重试");
        }
        return new FileInfo(original, storedName, "/api/common/files/" + storedName, file.getSize());
    }
}
