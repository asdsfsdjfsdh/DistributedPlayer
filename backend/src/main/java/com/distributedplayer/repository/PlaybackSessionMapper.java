package com.distributedplayer.repository;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.distributedplayer.model.entity.PlaybackSession;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface PlaybackSessionMapper extends BaseMapper<PlaybackSession> {
}
