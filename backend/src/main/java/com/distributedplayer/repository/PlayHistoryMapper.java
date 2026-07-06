package com.distributedplayer.repository;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.distributedplayer.model.entity.PlayHistory;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface PlayHistoryMapper extends BaseMapper<PlayHistory> {
}
