package com.homecare.common.controller;

import com.homecare.common.entity.OrderStatusLog;
import com.homecare.common.result.Result;
import com.homecare.common.statemachine.OrderStateMachineService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/**
 * 订单状态流水查询（G1 时间线）：三端共用，只读。
 */
@Tag(name = "公共-订单状态", description = "订单状态流水（G1 时间线）")
@RestController
@RequestMapping("/api/common/orders")
public class OrderStatusController {

    private final OrderStateMachineService stateMachineService;

    public OrderStatusController(OrderStateMachineService stateMachineService) {
        this.stateMachineService = stateMachineService;
    }

    @Operation(summary = "查询订单状态流水（按服务器时间正序）")
    @GetMapping("/{orderNo}/status-logs")
    public Result<List<OrderStatusLog>> timeline(@PathVariable String orderNo) {
        return Result.ok(stateMachineService.timeline(orderNo));
    }
}
