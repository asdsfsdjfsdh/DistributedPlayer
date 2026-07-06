package com.distributedplayer.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.distributedplayer.model.entity.Song;
import com.distributedplayer.repository.SongMapper;
import com.distributedplayer.util.AudioDurationUtil;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

import java.io.File;

/**
 * 歌曲数据初始化器 — 应用启动后自动计算音频文件时长
 * <p>
 * 查询 duration=0 且 file_path 不为空的歌曲，读取实际 OGG 文件头计算时长并回写数据库。
 * 幂等操作：只更新未计算时长的歌曲。
 */
@Component
public class SongDataInitializer {

    private static final Logger log = LoggerFactory.getLogger(SongDataInitializer.class);

    private final SongMapper songMapper;
    private final String audioBaseDir;

    public SongDataInitializer(SongMapper songMapper,
                               @Value("${audio.base-dir:./audio}") String audioBaseDir) {
        this.songMapper = songMapper;
        this.audioBaseDir = audioBaseDir;
    }

    @EventListener(ApplicationReadyEvent.class)
    public void computeDurations() {
        log.info("开始计算音频时长...");

        LambdaQueryWrapper<Song> wrapper = new LambdaQueryWrapper<>();
        wrapper.eq(Song::getDuration, 0)
                .isNotNull(Song::getFilePath)
                .ne(Song::getFilePath, "");

        var songs = songMapper.selectList(wrapper);

        if (songs.isEmpty()) {
            log.info("无需计算时长（所有歌曲已有时长数据）");
            return;
        }

        int updated = 0;
        int failed = 0;
        for (Song song : songs) {
            try {
                File audioFile = new File(audioBaseDir, song.getFilePath());
                if (!audioFile.exists()) {
                    log.warn("音频文件不存在: {}", audioFile.getAbsolutePath());
                    failed++;
                    continue;
                }

                int duration = AudioDurationUtil.getDurationSeconds(audioFile);
                if (duration > 0) {
                    song.setDuration(duration);
                    songMapper.updateById(song);
                    updated++;
                    log.debug("已计算时长: {} → {}s", song.getTitle(), duration);
                } else {
                    log.warn("未能读取时长: {}", audioFile.getName());
                    failed++;
                }
            } catch (Exception e) {
                log.warn("计算时长失败: {} — {}", song.getFilePath(), e.getMessage());
                failed++;
            }
        }

        log.info("时长计算完成 — 成功: {}, 失败: {}", updated, failed);
    }
}
