package com.distributedplayer.controller.admin;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.distributedplayer.model.entity.Playlist;
import com.distributedplayer.service.AdminService;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Controller
@RequestMapping("/admin/playlists")
public class AdminPlaylistController {

    private final AdminService adminService;

    public AdminPlaylistController(AdminService adminService) {
        this.adminService = adminService;
    }

    @GetMapping
    public String list(@RequestParam(defaultValue = "1") int page,
                       @RequestParam(defaultValue = "15") int size,
                       @RequestParam(required = false) String keyword,
                       Model model) {
        Page<Playlist> playlistPage = adminService.listPlaylists(page, size, keyword);

        List<Map<String, Object>> records = new ArrayList<>();
        for (Playlist pl : playlistPage.getRecords()) {
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("id", pl.getId());
            item.put("name", pl.getName());
            item.put("coverUrl", pl.getCoverUrl());
            item.put("description", pl.getDescription());
            item.put("userId", pl.getUserId());
            item.put("type", pl.getType());
            item.put("status", pl.getStatus());
            item.put("songCount", adminService.getPlaylistSongCount(pl.getId()));
            item.put("updatedAt", pl.getUpdatedAt());
            records.add(item);
        }

        model.addAttribute("playlists", records);
        model.addAttribute("total", playlistPage.getTotal());
        model.addAttribute("current", playlistPage.getCurrent());
        model.addAttribute("pages", playlistPage.getPages());
        model.addAttribute("keyword", keyword);
        model.addAttribute("pageTitle", "歌单管理");
        return "admin/playlists";
    }

    @PostMapping("/{id}/status")
    public String updateStatus(@PathVariable Long id,
                               @RequestParam Integer status,
                               @RequestParam(defaultValue = "1") int page,
                               @RequestParam(required = false) String keyword,
                               RedirectAttributes redirectAttributes) {
        try {
            adminService.updatePlaylistStatus(id, status);
            redirectAttributes.addFlashAttribute("success", "操作成功");
        } catch (RuntimeException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/admin/playlists?page=" + page
                + (keyword != null ? "&keyword=" + URLEncoder.encode(keyword, StandardCharsets.UTF_8) : "");
    }
}
