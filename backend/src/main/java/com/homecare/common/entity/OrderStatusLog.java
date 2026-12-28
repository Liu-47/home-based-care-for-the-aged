package com.homecare.common.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.fasterxml.jackson.databind.annotation.JsonSerialize;
import com.fasterxml.jackson.databind.ser.std.ToStringSerializer;
import lombok.Data;

import java.time.LocalDateTime;

/** ENT-11 订单状态流水：只增不改，还原订单状态时间线（G1）。 */
@Data
@TableName("t_order_status_log")
public class OrderStatusLog {

    @TableId(type = IdType.ASSIGN_ID)
    @JsonSerialize(using = ToStringSerializer.class)
    private Long id;

    private String orderNo;

    private String fromStatus;

    private String toStatus;

    private String action;

    @JsonSerialize(using = ToStringSerializer.class)
    private Long actorId;

    private String actorRole;

    private LocalDateTime opTime;

    private LocalDateTime serverTime;

    private Integer offlineFlag;

    private String basis;

    private LocalDateTime createdAt;
}
