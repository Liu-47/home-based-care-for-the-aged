package com.homecare.common.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.fasterxml.jackson.databind.annotation.JsonSerialize;
import com.fasterxml.jackson.databind.ser.std.ToStringSerializer;
import lombok.Data;

import java.time.LocalDateTime;

/** ENT-10 订单：status_code 只允许经 OrderStateMachineService 变更并写 t_order_status_log。 */
@Data
@TableName("t_work_order")
public class WorkOrder {

    @TableId(type = IdType.ASSIGN_ID)
    @JsonSerialize(using = ToStringSerializer.class)
    private Long id;

    private String orderNo;

    @JsonSerialize(using = ToStringSerializer.class)
    private Long elderId;

    @JsonSerialize(using = ToStringSerializer.class)
    private Long itemId;

    @JsonSerialize(using = ToStringSerializer.class)
    private Long orgId;

    @JsonSerialize(using = ToStringSerializer.class)
    private Long staffId;

    private String addrDetail;

    private String expectSlot;

    private Integer durationMin;

    private String cycleRule;

    private String specialNeed;

    private String entrustSource;

    @JsonSerialize(using = ToStringSerializer.class)
    private Long operatorId;

    private String statusCode;

    private LocalDateTime createdAt;
}
