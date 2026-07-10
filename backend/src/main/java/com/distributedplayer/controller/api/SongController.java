package com.distributedplayer.controller.api;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.distributedplayer.common.Result;
import com.distributedplayer.common.ResultCode;
import com.distributedplayer.model.entity.Song;
import com.distributedplayer.model.vo.SongMetaVO;
import com.distributedplayer.service.SongService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.web.bind.annotation.*;

import java.io.File;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.file.Files;

@Tag(name = "歌曲模块", description = "在线歌曲查询、歌词、流式播放")
@RestController
@RequestMapping("/api/songs")
public class SongController {

    private static final int BUFFER_SIZE = 8192;

    private final SongService songService;

    public SongController(SongService songService) {
        this.songService = songService;
    }

    @Operation(summary = "歌曲列表（分页 + 搜索）")
    @GetMapping
    public Result<Page<Song>> list(
            @RequestParam(required = false) String keyword,
            @RequestParam(defaultValue = "1") int page,
            @RequestParam(defaultValue = "20") int size) {
        return Result.success(songService.list(keyword, page, size));
    }

    @Operation(summary = "歌曲详情")
    @GetMapping("/{id}")
    public Result<Song> getById(@PathVariable Long id) {
        Song song = songService.getById(id);
        if (song == null) {
            return Result.error(ResultCode.SONG_NOT_FOUND);
        }
        return Result.success(song);
    }

    @Operation(summary = "歌词内容")
    @GetMapping("/{id}/lyrics")
    public Result<String> getLyrics(@PathVariable Long id) {
        String lyrics = songService.getLyrics(id);
        if (lyrics == null) {
            return Result.error(ResultCode.SONG_NOT_FOUND);
        }
        return Result.success(lyrics);
    }

    @Operation(summary = "歌曲元数据 — 供客户端缓存预查询")
    @GetMapping("/{id}/meta")
    public Result<SongMetaVO> getMeta(@PathVariable Long id) {
        SongMetaVO meta = songService.getMeta(id);
        if (meta == null) {
            return Result.error(ResultCode.SONG_NOT_FOUND);
        }
        return Result.success(meta);
    }

    @Operation(summary = "封面图片 — 优先本地缓存, 未命中则下载并落盘")
    @GetMapping("/{id}/cover")
    public void cover(@PathVariable Long id, HttpServletResponse response) throws IOException {
        File coverFile = songService.getCoverFile(id);
        if (coverFile == null) {
            response.setStatus(HttpServletResponse.SC_NOT_FOUND);
            return;
        }
        response.setContentType("image/jpeg");
        response.setContentLengthLong(coverFile.length());
        Files.copy(coverFile.toPath(), response.getOutputStream());
        response.getOutputStream().flush();
    }

    @Operation(summary = "流式播放音频（支持 Range 请求）")
    @GetMapping({"/{id}/stream", "/{id}/stream.mp3"})
    public void stream(@PathVariable Long id, HttpServletRequest request,
                       HttpServletResponse response) throws IOException {
        File audioFile = songService.getAudioFile(id);
        if (audioFile == null) {
            response.setStatus(HttpServletResponse.SC_NOT_FOUND);
            return;
        }

        String contentType = "audio/ogg";
        if (audioFile.getName().endsWith(".mp3")) {
            contentType = "audio/mpeg";
        } else if (audioFile.getName().endsWith(".wav")) {
            contentType = "audio/wav";
        }

        long fileLength = audioFile.length();
        String rangeHeader = request.getHeader("Range");

        response.setContentType(contentType);
        response.setHeader("Accept-Ranges", "bytes");

        if (rangeHeader != null && rangeHeader.startsWith("bytes=")) {
            long start = 0;
            long end = fileLength - 1;

            String rangeValue = rangeHeader.substring(6);
            int dashIdx = rangeValue.indexOf('-');
            if (dashIdx > 0) {
                start = Long.parseLong(rangeValue.substring(0, dashIdx));
            }
            if (dashIdx < rangeValue.length() - 1) {
                end = Long.parseLong(rangeValue.substring(dashIdx + 1));
            }

            if (start >= fileLength) {
                response.setStatus(HttpServletResponse.SC_REQUESTED_RANGE_NOT_SATISFIABLE);
                response.setHeader("Content-Range", "bytes */" + fileLength);
                return;
            }

            long contentLength = end - start + 1;
            response.setStatus(HttpServletResponse.SC_PARTIAL_CONTENT);
            response.setHeader("Content-Range", "bytes " + start + "-" + end + "/" + fileLength);
            response.setContentLengthLong(contentLength);

            try (InputStream in = Files.newInputStream(audioFile.toPath());
                 OutputStream out = response.getOutputStream()) {
                long skipped = in.skip(start);
                byte[] buffer = new byte[BUFFER_SIZE];
                long remaining = contentLength;
                int bytesRead;
                while (remaining > 0 && (bytesRead = in.read(buffer, 0, (int) Math.min(BUFFER_SIZE, remaining))) > 0) {
                    out.write(buffer, 0, bytesRead);
                    remaining -= bytesRead;
                }
                out.flush();
            }
        } else {
            response.setContentLengthLong(fileLength);
            Files.copy(audioFile.toPath(), response.getOutputStream());
            response.getOutputStream().flush();
        }
    }

    @Operation(summary = "下载音频文件（完整下载，带文件名响应头）")
    @GetMapping("/{id}/download")
    public void download(@PathVariable Long id, HttpServletResponse response) throws IOException {
        File audioFile = songService.getAudioFile(id);
        if (audioFile == null) {
            response.setStatus(HttpServletResponse.SC_NOT_FOUND);
            return;
        }

        Song song = songService.getById(id);
        String filename = (song != null && song.getTitle() != null)
                ? song.getTitle() + audioFile.getName().substring(audioFile.getName().lastIndexOf('.'))
                : audioFile.getName();

        String encodedFilename = java.net.URLEncoder.encode(filename, "UTF-8")
                .replaceAll("\\+", "%20");

        String contentType = "audio/ogg";
        if (audioFile.getName().endsWith(".mp3")) {
            contentType = "audio/mpeg";
        } else if (audioFile.getName().endsWith(".wav")) {
            contentType = "audio/wav";
        }

        response.setContentType(contentType);
        response.setContentLengthLong(audioFile.length());
        response.setHeader("Content-Disposition",
                "attachment; filename=\"" + encodedFilename + "\"; filename*=UTF-8''" + encodedFilename);
        response.setHeader("Accept-Ranges", "bytes");

        Files.copy(audioFile.toPath(), response.getOutputStream());
        response.getOutputStream().flush();
    }
}
