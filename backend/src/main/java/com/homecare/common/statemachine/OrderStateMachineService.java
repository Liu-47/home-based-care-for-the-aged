package com.homecare.common.statemachine;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.homecare.common.entity.OrderStatusLog;
import com.homecare.common.entity.WorkOrder;
import com.homecare.common.exception.BusinessException;
import com.homecare.common.mapper.OrderStatusLogMapper;
import com.homecare.common.mapper.WorkOrderMapper;
import com.homecare.common.result.ErrorCode;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;

/**
 * 订单状态机唯一写入口：校验合法流转与操作角色 → 乐观更新 t_work_order.status_code → 追加 t_order_status_log。
 * 三端不得直接 UPDATE 状态字段，统一注入本服务调用 transit(...)；查询时间线用 timeline(...)。
 */
@Service
public class OrderStateMachineService {

    private final WorkOrderMapper workOrderMapper;
    private final OrderStatusLogMapper statusLogMapper;

    public OrderStateMachineService(WorkOrderMapper workOrderMapper, OrderStatusLogMapper statusLogMapper) {
        this.workOrderMapper = workOrderMapper;
        this.statusLogMapper = statusLogMapper;
    }

    @Transactional(rollbackFor = Exception.class)
    public OrderStatusLog transit(String orderNo, OrderAction action, Long actorId, String actorRole, String basis) {
        return transit(orderNo, action, actorId, actorRole, null, 0, basis);
    }

    @Transactional(rollbackFor = Exception.class)
    public OrderStatusLog transit(String orderNo, OrderAction action, Long actorId, String actorRole,
                                  LocalDateTime opTime, Integer offlineFlag, String basis) {
        WorkOrder order = workOrderMapper.selectOne(Wrappers.<WorkOrder>lambdaQuery()
                .eq(WorkOrder::getOrderNo, orderNo));
        if (order == null) {
            throw new BusinessException(ErrorCode.NOT_FOUND.getCode(), "订单不存在：" + orderNo);
        }
        String from = order.getStatusCode();
        String to = OrderStateMachine.next(from, action, actorRole);

        int updated = workOrderMapper.update(null, Wrappers.<WorkOrder>lambdaUpdate()
                .eq(WorkOrder::getOrderNo, orderNo)
                .eq(WorkOrder::getStatusCode, from)
                .set(WorkOrder::getStatusCode, to));
        if (updated == 0) {
            throw new BusinessException(ErrorCode.CONFLICT.getCode(),
                    "订单 " + orderNo + " 状态已被其他操作变更，请刷新后重试");
        }

        LocalDateTime now = LocalDateTime.now();
        OrderStatusLog log = new OrderStatusLog();
        log.setOrderNo(orderNo);
        log.setFromStatus(OrderStatus.PENDING_SUBMIT.getCode().equals(from) ? null : from);
        log.setToStatus(to);
        log.setAction(action.name());
        log.setActorId(actorId);
        log.setActorRole(actorRole);
        log.setOpTime(opTime != null ? opTime : now);
        log.setServerTime(now);
        log.setOfflineFlag(offlineFlag != null ? offlineFlag : 0);
        log.setBasis(basis);
        statusLogMapper.insert(log);
        return log;
    }

    public List<OrderStatusLog> timeline(String orderNo) {
        WorkOrder order = workOrderMapper.selectOne(Wrappers.<WorkOrder>lambdaQuery()
                .eq(WorkOrder::getOrderNo, orderNo));
        if (order == null) {
            throw new BusinessException(ErrorCode.NOT_FOUND.getCode(), "订单不存在：" + orderNo);
        }
        return statusLogMapper.selectList(Wrappers.<OrderStatusLog>lambdaQuery()
                .eq(OrderStatusLog::getOrderNo, orderNo)
                .orderByAsc(OrderStatusLog::getServerTime)
                .orderByAsc(OrderStatusLog::getId));
    }
}
