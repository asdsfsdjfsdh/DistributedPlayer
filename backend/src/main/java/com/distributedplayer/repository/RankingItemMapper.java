package com.distributedplayer.repository;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.distributedplayer.model.entity.RankingItem;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface RankingItemMapper extends BaseMapper<RankingItem> {
}
