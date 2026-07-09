package com.distributedplayer.controller.admin;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.distributedplayer.model.entity.Song;
import com.distributedplayer.service.AdminService;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

@Controller
@RequestMapping("/admin/songs")
public class AdminSongController {

    private final AdminService adminService;

    public AdminSongController(AdminService adminService) {
        this.adminService = adminService;
    }

    @GetMapping
    public String list(@RequestParam(defaultValue = "1") int page,
                       @RequestParam(defaultValue = "15") int size,
                       @RequestParam(required = false) String keyword,
                       Model model) {
        Page<Song> songPage = adminService.listSongs(page, size, keyword);
        model.addAttribute("songs", songPage.getRecords());
        model.addAttribute("total", songPage.getTotal());
        model.addAttribute("current", songPage.getCurrent());
        model.addAttribute("pages", songPage.getPages());
        model.addAttribute("keyword", keyword);
        model.addAttribute("pageTitle", "歌曲管理");
        return "admin/songs";
    }

    @GetMapping("/add")
    public String addForm(Model model) {
        model.addAttribute("pageTitle", "添加歌曲");
        return "admin/songs";
    }

    @PostMapping("/add")
    public String add(@RequestParam String songId,
                      @RequestParam String title,
                      @RequestParam String artist,
                      @RequestParam(required = false) String album,
                      @RequestParam(required = false) Integer duration,
                      @RequestParam(required = false) String coverUrl,
                      @RequestParam(required = false) String playUrl,
                      RedirectAttributes redirectAttributes) {
        Song song = new Song();
        song.setSongId(songId);
        song.setTitle(title);
        song.setArtist(artist);
        song.setAlbum(album);
        song.setDuration(duration);
        song.setCoverUrl(coverUrl);
        song.setPlayUrl(playUrl);
        adminService.createSong(song);
        redirectAttributes.addFlashAttribute("success", "歌曲添加成功");
        return "redirect:/admin/songs";
    }

    @PostMapping("/{id}/edit")
    public String edit(@PathVariable Long id,
                       @RequestParam String title,
                       @RequestParam String artist,
                       @RequestParam(required = false) String album,
                       @RequestParam(required = false) Integer duration,
                       @RequestParam(required = false) String coverUrl,
                       @RequestParam(required = false) String playUrl,
                       RedirectAttributes redirectAttributes) {
        Song song = new Song();
        song.setId(id);
        song.setTitle(title);
        song.setArtist(artist);
        song.setAlbum(album);
        song.setDuration(duration);
        song.setCoverUrl(coverUrl);
        song.setPlayUrl(playUrl);
        adminService.updateSong(song);
        redirectAttributes.addFlashAttribute("success", "歌曲编辑成功");
        return "redirect:/admin/songs";
    }

    @PostMapping("/{id}/delete")
    public String delete(@PathVariable Long id, RedirectAttributes redirectAttributes) {
        try {
            adminService.deleteSong(id);
            redirectAttributes.addFlashAttribute("success", "歌曲已删除");
        } catch (RuntimeException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/admin/songs";
    }
}
