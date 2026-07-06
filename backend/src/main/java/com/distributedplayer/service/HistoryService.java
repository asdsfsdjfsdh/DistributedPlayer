package com.distributedplayer.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.distributedplayer.model.entity.PlayHistory;
import com.distributedplayer.model.entity.Song;
import com.distributedplayer.repository.PlayHistoryMapper;
import com.distributedplayer.repository.SongMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

import java.util.*;
import java.util.stream.Collectors;

@Service
public class HistoryService {

    private static final Logger log = LoggerFactory.getLogger(HistoryService.class);

    private final PlayHistoryMapper historyMapper;
    private final SongMapper songMapper;

    public HistoryService(PlayHistoryMapper historyMapper, SongMapper songMapper) {
        this.historyMapper = historyMapper;
        this.songMapper = songMapper;
    }

    /**
     * 分页查询用户播放历史（按播放时间倒序）
     */
    public Page<Map<String, Object>> listByUser(Long userId, int page, int size) {
        Page<PlayHistory> pageParam = new Page<>(page, size);
        Page<PlayHistory> result = historyMapper.selectPage(pageParam,
                new LambdaQueryWrapper<PlayHistory>()
                        .eq(PlayHistory::getUserId, userId)
                        .orderByDesc(PlayHistory::getPlayedAt));

        List<Long> songIds = result.getRecords().stream()
                .map(PlayHistory::getSongId).distinct().collect(Collectors.toList());

        Map<Long, Song> songMap = new HashMap<>();
        if (!songIds.isEmpty()) {
            songMapper.selectBatchIds(songIds).forEach(s -> songMap.put(s.getId(), s));
        }

        List<Map<String, Object>> records = new ArrayList<>();
        for (PlayHistory h : result.getRecords()) {
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("id", h.getId());
            item.put("progress", h.getProgress());
            item.put("playedAt", h.getPlayedAt());
            item.put("song", songMap.get(h.getSongId()));
            records.add(item);
        }

        Page<Map<String, Object>> response = new Page<>(page, size);
        response.setTotal(result.getTotal());
        response.setRecords(records);
        return response;
    }

    /**
     * 记录播放
     */
    public void record(Long userId, Long songId, int progress) {
        PlayHistory history = new PlayHistory();
        history.setUserId(userId);
        history.setSongId(songId);
        history.setProgress(progress);
        historyMapper.insert(history);
    }
}
