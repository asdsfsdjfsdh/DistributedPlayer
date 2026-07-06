package com.distributedplayer.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.distributedplayer.model.entity.Song;
import com.distributedplayer.repository.SongMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.io.File;
import java.util.*;

@Service
public class SongService {

    private static final Logger log = LoggerFactory.getLogger(SongService.class);

    private final SongMapper songMapper;

    @Value("${audio.base-dir:./audio}")
    private String audioBaseDir;

    public SongService(SongMapper songMapper) {
        this.songMapper = songMapper;
    }

    /**
     * 分页查询在线歌曲（只返回 status=0 的正常歌曲）
     */
    public Page<Song> list(String keyword, int page, int size) {
        Page<Song> pageParam = new Page<>(page, size);
        LambdaQueryWrapper<Song> wrapper = new LambdaQueryWrapper<>();
        wrapper.eq(Song::getStatus, 0);
        if (keyword != null && !keyword.isBlank()) {
            wrapper.and(w -> w.like(Song::getTitle, keyword).or().like(Song::getArtist, keyword));
        }
        wrapper.orderByDesc(Song::getCreatedAt);
        return songMapper.selectPage(pageParam, wrapper);
    }

    /**
     * 根据主键 ID 查询歌曲
     */
    public Song getById(Long id) {
        Song song = songMapper.selectById(id);
        if (song == null || song.getStatus() == 1) {
            return null;
        }
        return song;
    }

    /**
     * 获取歌词（MVP 阶段返回 lyricsUrl 字段）
     */
    public String getLyrics(Long id) {
        Song song = getById(id);
        if (song == null) {
            return null;
        }
        return song.getLyricsUrl();
    }

    /**
     * 获取音频文件的完整路径
     */
    public File getAudioFile(Long id) {
        Song song = getById(id);
        if (song == null || song.getFilePath() == null || song.getFilePath().isBlank()) {
            return null;
        }
        File file = new File(audioBaseDir, song.getFilePath());
        if (!file.exists() || !file.isFile()) {
            log.warn("音频文件不存在: {}", file.getAbsolutePath());
            return null;
        }
        return file;
    }

    /**
     * 每日随机推荐 10 首（同日同结果）
     */
    public Map<String, Object> getDaily() {
        QueryWrapper<Song> wrapper = new QueryWrapper<>();
        wrapper.eq("status", 0)
               .isNotNull("file_path")
               .ne("file_path", "")
               .last("ORDER BY RAND(UNIX_TIMESTAMP(CURDATE())) LIMIT 10");
        List<Song> songs = songMapper.selectList(wrapper);

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("id", 0);
        result.put("name", "每日推荐");
        result.put("coverUrl", "https://picsum.photos/seed/daily/300");
        result.put("description", "每天为你随机推荐10首好歌");
        result.put("type", 1);
        result.put("songs", songs);
        return result;
    }
}
