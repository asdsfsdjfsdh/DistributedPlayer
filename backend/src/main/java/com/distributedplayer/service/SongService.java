package com.distributedplayer.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.distributedplayer.model.entity.Song;
import com.distributedplayer.model.vo.SongListItemVO;
import com.distributedplayer.model.vo.SongMetaVO;
import com.distributedplayer.model.vo.SongSearchVO;
import com.distributedplayer.repository.SongMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.io.*;
import java.net.URI;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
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
            wrapper.and(w -> w.like(Song::getTitle, keyword)
                    .or().like(Song::getArtist, keyword)
                    .or().like(Song::getAlbum, keyword));
        }
        wrapper.orderByDesc(Song::getCreatedAt);
        return songMapper.selectPage(pageParam, wrapper);
    }

    /**
     * 搜索歌曲（title + artist + album），返回 SongSearchVO 分页
     */
    public Map<String, Object> search(String keyword, int page, int size) {
        Page<Song> songPage = list(keyword, page, size);
        List<SongSearchVO> vos = songPage.getRecords().stream()
                .map(s -> new SongSearchVO(s.getId(), s.getTitle(), s.getArtist(),
                        s.getAlbum(), s.getDuration(), s.getCoverUrl()))
                .collect(java.util.stream.Collectors.toList());

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("records", vos);
        result.put("total", songPage.getTotal());
        result.put("current", songPage.getCurrent());
        result.put("pages", songPage.getPages());
        return result;
    }

    /**
     * 搜索歌手（按 artist 字段聚合去重）
     */
    public Map<String, Object> searchArtists(String keyword, int page, int size) {
        int offset = (page - 1) * size;
        var rows = songMapper.searchArtists(keyword, offset, size);
        int total = songMapper.countArtists(keyword);
        int pages = total == 0 ? 0 : (int) Math.ceil((double) total / size);

        List<Map<String, Object>> vos = new ArrayList<>();
        for (var row : rows) {
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("name", row.get("artist").toString());
            item.put("songCount", Integer.parseInt(row.get("songCount").toString()));
            item.put("coverUrl", row.get("coverUrl") != null ? row.get("coverUrl").toString() : "");
            vos.add(item);
        }

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("records", vos);
        result.put("total", total);
        result.put("current", page);
        result.put("pages", pages);
        return result;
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
     * 获取歌词文本 — 兼容三种情况:
     *  1) lyricsUrl 指向服务端本地 .lrc/.txt 文件: 读文件返回文本
     *  2) lyricsUrl 指向远端 URL (http://): 当前不抓取, 返回 null (客户端本期占位)
     *  3) lyricsUrl 为空或纯文本占位: 返回空字符串
     */
    public String getLyrics(Long id) {
        Song song = getById(id);
        if (song == null) {
            return null;
        }
        String lyricsUrl = song.getLyricsUrl();
        if (lyricsUrl == null || lyricsUrl.isBlank()) {
            return "";
        }
        // 远端 URL: 本期不联调, 客户端走兜底
        if (lyricsUrl.startsWith("http://") || lyricsUrl.startsWith("https://")) {
            return null;
        }
        // 视为本地相对路径, 尝试读取 .lrc/.txt 内容
        try {
            Path candidate = Paths.get(lyricsUrl);
            Path resolved = candidate.isAbsolute()
                    ? candidate
                    : Paths.get(audioBaseDir, lyricsUrl);
            if (Files.isRegularFile(resolved)) {
                return Files.readString(resolved, StandardCharsets.UTF_8);
            }
            // 兜底: 尝试 lyrics 目录
            Path lyricsDir = Paths.get(audioBaseDir, "lyrics", id + ".lrc");
            if (Files.isRegularFile(lyricsDir)) {
                return Files.readString(lyricsDir, StandardCharsets.UTF_8);
            }
            return "";
        } catch (Exception e) {
            log.warn("读取歌词失败, songId={}, lyricsUrl={}: {}", id, lyricsUrl, e.getMessage());
            return "";
        }
    }

    /**
     * 获取歌曲元数据 — 供客户端缓存预查询
     *  - 同时返回 file 大小、cover/lyrics 可用性, 避免多次往返
     */
    public SongMetaVO getMeta(Long id) {
        Song song = getById(id);
        if (song == null) {
            return null;
        }
        SongMetaVO vo = new SongMetaVO();
        vo.setId(song.getId());
        vo.setCoverUrl(song.getCoverUrl());
        vo.setLyricsUrl(song.getLyricsUrl());
        vo.setDurationMs(song.getDuration() == null ? null : song.getDuration() * 1000L);

        // 歌词可用性: 本地文件可读 OR 远端 URL (本期不抓取, 标记为 false)
        boolean lyricsAvailable = false;
        if (song.getLyricsUrl() != null && !song.getLyricsUrl().isBlank()) {
            String lu = song.getLyricsUrl();
            if (lu.startsWith("http://") || lu.startsWith("https://")) {
                lyricsAvailable = false;
            } else {
                try {
                    Path candidate = Paths.get(lu);
                    Path resolved = candidate.isAbsolute() ? candidate : Paths.get(audioBaseDir, lu);
                    if (Files.isRegularFile(resolved)) {
                        lyricsAvailable = true;
                    } else {
                        Path lyricsDir = Paths.get(audioBaseDir, "lyrics", id + ".lrc");
                        lyricsAvailable = Files.isRegularFile(lyricsDir);
                    }
                } catch (Exception e) {
                    lyricsAvailable = false;
                }
            }
        }
        vo.setLyricsAvailable(lyricsAvailable);

        // 音频字节数
        File audioFile = getAudioFile(id);
        vo.setFileSize(audioFile == null ? null : audioFile.length());

        return vo;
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
     * 获取封面图片文件 — 优先本地缓存, 未命中则从外链下载并落盘
     *  1) 本地缓存 ./audio/covers/{id}.jpg 存在 → 直接返回
     *  2) 不存在, 且 song.coverUrl 有值 → HTTP GET 下载 byte[], 写入缓存, 返回
     *  3) coverUrl 为空 → 返回 null (404)
     */
    public File getCoverFile(Long id) {
        Song song = getById(id);
        if (song == null) {
            return null;
        }

        // 1. 本地缓存命中
        File coversDir = new File(audioBaseDir, "covers");
        File cached = new File(coversDir, id + ".jpg");
        if (cached.exists() && cached.isFile() && cached.length() > 0) {
            return cached;
        }

        // 2. 无外链 → 无封面
        String coverUrl = song.getCoverUrl();
        if (coverUrl == null || coverUrl.isBlank()) {
            return null;
        }

        // 3. 下载外链 → 落盘 → 返回
        try {
            if (!coversDir.exists()) {
                Files.createDirectories(coversDir.toPath());
            }
            URL url = URI.create(coverUrl).toURL();
            try (InputStream in = url.openStream();
                 ByteArrayOutputStream buffer = new ByteArrayOutputStream()) {
                byte[] data = new byte[8192];
                int bytesRead;
                while ((bytesRead = in.read(data)) != -1) {
                    buffer.write(data, 0, bytesRead);
                }
                byte[] imageBytes = buffer.toByteArray();
                try (FileOutputStream fos = new FileOutputStream(cached)) {
                    fos.write(imageBytes);
                }
                log.info("封面已缓存: {} ({} bytes)", cached.getAbsolutePath(), imageBytes.length);
                return cached;
            }
        } catch (Exception e) {
            log.warn("封面下载失败, songId={}, coverUrl={}: {}", id, coverUrl, e.getMessage());
            return null;
        }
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

    /**
     * 随机推荐 N 首可用歌曲
     */
    public java.util.List<SongListItemVO> getRandomSongs(int count) {
        QueryWrapper<Song> wrapper = new QueryWrapper<>();
        wrapper.eq("status", 0)
               .isNotNull("file_path")
               .ne("file_path", "")
               .last("ORDER BY RAND() LIMIT " + count);
        return songMapper.selectList(wrapper).stream()
                .map(SongListItemVO::from)
                .collect(java.util.stream.Collectors.toList());
    }
}
