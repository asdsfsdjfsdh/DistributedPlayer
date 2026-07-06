package com.distributedplayer.repository;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.distributedplayer.model.entity.PlaylistSong;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface PlaylistSongMapper extends BaseMapper<PlaylistSong> {
}
