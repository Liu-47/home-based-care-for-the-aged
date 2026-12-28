package com.homecare.common.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.fasterxml.jackson.databind.annotation.JsonSerialize;
import com.fasterxml.jackson.databind.ser.std.ToStringSerializer;
import lombok.Data;

import java.time.LocalDateTime;

/** ENT-25 消息与待办：派单、改派、到期、告警与回访提醒及处理状态。 */
@Data
@TableName("t_notification")
public class Notification {

    @TableId(type = IdType.ASSIGN_ID)
    @JsonSerialize(using = ToStringSerializer.class)
    private Long id;

    @JsonSerialize(using = ToStringSerializer.class)
    private Long receiverId;

    private String receiverRole;

    private Integer msgType;

    private String refType;

    private String refNo;

    private Integer channel;

    private Integer status;

    private LocalDateTime dueAt;

    private Integer escalated;

    private LocalDateTime createdAt;
}
