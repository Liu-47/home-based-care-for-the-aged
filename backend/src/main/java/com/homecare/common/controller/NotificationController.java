package com.homecare.common.controller;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.homecare.common.entity.Notification;
import com.homecare.common.exception.BusinessException;
import com.homecare.common.mapper.NotificationMapper;
import com.homecare.common.result.ErrorCode;
import com.homecare.common.result.PageResult;
import com.homecare.common.result.Result;
import com.homecare.common.security.AuthContext;
import com.homecare.common.security.LoginUser;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * 公共消息与待办查询：仅返回当前登录人可见的消息（发给本人的，或按本人角色群发的）。
 */
@Tag(name = "公共-消息", description = "我的消息与待办")
@RestController
@RequestMapping("/api/common/notifications")
public class NotificationController {

    private final NotificationMapper notificationMapper;

    public NotificationController(NotificationMapper notificationMapper) {
        this.notificationMapper = notificationMapper;
    }

    @Operation(summary = "我的消息分页（可按状态筛选：0 未读 / 1 已读 / 2 已处理）")
    @GetMapping
    public Result<PageResult<Notification>> list(@RequestParam(defaultValue = "1") long pageNum,
                                                 @RequestParam(defaultValue = "10") long pageSize,
                                                 @RequestParam(required = false) Integer status) {
        LoginUser user = AuthContext.require();
        long pn = Math.max(pageNum, 1);
        long ps = Math.min(Math.max(pageSize, 1), 100);
        LambdaQueryWrapper<Notification> wrapper = visibleTo(user)
                .eq(status != null, Notification::getStatus, status)
                .orderByDesc(Notification::getCreatedAt)
                .orderByDesc(Notification::getId);
        Page<Notification> page = notificationMapper.selectPage(new Page<>(pn, ps), wrapper);
        return Result.ok(PageResult.of(pn, ps, page.getTotal(), page.getRecords()));
    }

    @Operation(summary = "未读消息数")
    @GetMapping("/unread-count")
    public Result<Long> unreadCount() {
        LoginUser user = AuthContext.require();
        Long count = notificationMapper.selectCount(visibleTo(user).eq(Notification::getStatus, 0));
        return Result.ok(count);
    }

    @Operation(summary = "标记已读")
    @PutMapping("/{id}/read")
    public Result<Void> markRead(@PathVariable Long id) {
        changeStatus(id, 1);
        return Result.ok();
    }

    @Operation(summary = "标记已处理")
    @PutMapping("/{id}/done")
    public Result<Void> markDone(@PathVariable Long id) {
        changeStatus(id, 2);
        return Result.ok();
    }

    private LambdaQueryWrapper<Notification> visibleTo(LoginUser user) {
        return Wrappers.<Notification>lambdaQuery()
                .and(w -> w.eq(Notification::getReceiverId, user.getAccountId())
                        .or(x -> x.isNull(Notification::getReceiverId)
                                .eq(Notification::getReceiverRole, user.getRoleCode())));
    }

    private void changeStatus(Long id, int target) {
        LoginUser user = AuthContext.require();
        Notification notification = notificationMapper.selectById(id);
        if (notification == null) {
            throw new BusinessException(ErrorCode.NOT_FOUND.getCode(), "消息不存在");
        }
        boolean mine = (notification.getReceiverId() != null && notification.getReceiverId().equals(user.getAccountId()))
                || (notification.getReceiverId() == null && user.getRoleCode().equals(notification.getReceiverRole()));
        if (!mine) {
            throw new BusinessException(ErrorCode.FORBIDDEN.getCode(), "无权操作他人的消息");
        }
        int current = notification.getStatus() == null ? 0 : notification.getStatus();
        if (current >= target) {
            return;
        }
        notificationMapper.update(null, Wrappers.<Notification>lambdaUpdate()
                .eq(Notification::getId, id)
                .set(Notification::getStatus, target));
    }
}
