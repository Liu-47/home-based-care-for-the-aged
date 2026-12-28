package com.homecare.common.mapper;

import com.homecare.common.model.DictItem;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import java.util.List;

/** 公共字典查询：数据源为 sql/02_seed.sql 创建的视图 v_demo_dict。 */
@Mapper
public interface DictMapper {

    @Select("SELECT dict_type AS dictType, code, label FROM v_demo_dict ORDER BY dict_type, code")
    List<DictItem> selectAll();

    @Select("SELECT dict_type AS dictType, code, label FROM v_demo_dict WHERE dict_type = #{type} ORDER BY code")
    List<DictItem> selectByType(@Param("type") String type);
}
