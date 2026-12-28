package com.homecare.common.service;

import com.homecare.common.entity.Notification;
import com.homecare.common.mapper.NotificationMapper;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;

/**
 * 公共消息与待办写入：派单（1）、改派（2）、签到提醒（3）、状态变化（4）、到期提醒（5）、
 * 超时升级（6）、告警推送（7）、回访待办（8）统一通过本服务落 t_notification。
 * receiverId 为空、receiverRole 非空表示按角色群发。
 */
@Service
public class NotificationService {

    private final NotificationMapper notificationMapper;

    public NotificationService(NotificationMapper notificationMapper) {
        this.notificationMapper = notificationMapper;
    }

    public Notification push(Long receiverId, String receiverRole, int msgType, String refType, String refNo, int channel, LocalDateTime dueAt) {
        Notification notification = new Notification();
        notification.setReceiverId(receiverId);
        notification.setReceiverRole(receiverRole);
        notification.setMsgType(msgType);
        notification.setRefType(refType);
        notification.setRefNo(refNo);
        notification.setChannel(channel);
        notification.setStatus(0);
        notification.setDueAt(dueAt);
        notification.setEscalated(0);
        notificationMapper.insert(notification);
        return notification;
    }
}
