package com.homecare.common.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.homecare.common.entity.WorkOrder;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface WorkOrderMapper extends BaseMapper<WorkOrder> {
}
