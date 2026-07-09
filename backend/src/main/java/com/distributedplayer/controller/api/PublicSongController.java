package com.distributedplayer.controller.api;

import com.distributedplayer.common.Result;
import com.distributedplayer.model.vo.SongListItemVO;
import com.distributedplayer.service.SongService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@Tag(name = "公共歌曲", description = "无需认证的公开歌曲查询")
@RestController
@RequestMapping("/api/public/songs")
public class PublicSongController {

    private final SongService songService;

    public PublicSongController(SongService songService) {
        this.songService = songService;
    }

    @Operation(summary = "随机推荐 N 首歌曲")
    @GetMapping("/recommend")
    public Result<List<SongListItemVO>> recommend(
            @RequestParam(defaultValue = "9") int size) {
        return Result.success(songService.getRandomSongs(Math.min(size, 30)));
    }
}
