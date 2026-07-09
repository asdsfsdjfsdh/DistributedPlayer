package com.distributedplayer.controller.admin;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.distributedplayer.model.entity.User;
import com.distributedplayer.service.AdminService;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;

@Controller
@RequestMapping("/admin/users")
public class AdminUserController {

    private final AdminService adminService;

    public AdminUserController(AdminService adminService) {
        this.adminService = adminService;
    }

    @GetMapping
    public String list(@RequestParam(defaultValue = "1") int page,
                       @RequestParam(defaultValue = "15") int size,
                       @RequestParam(required = false) String keyword,
                       Model model) {
        Page<User> userPage = adminService.listUsers(page, size, keyword);
        model.addAttribute("users", userPage.getRecords());
        model.addAttribute("total", userPage.getTotal());
        model.addAttribute("current", userPage.getCurrent());
        model.addAttribute("pages", userPage.getPages());
        model.addAttribute("keyword", keyword);
        model.addAttribute("pageTitle", "用户管理");
        return "admin/users";
    }

    @PostMapping("/{userId}/status")
    public String updateStatus(@PathVariable Long userId,
                               @RequestParam Integer status,
                               @RequestParam(defaultValue = "1") int page,
                               @RequestParam(required = false) String keyword,
                               RedirectAttributes redirectAttributes) {
        try {
            adminService.updateUserStatus(userId, status);
            redirectAttributes.addFlashAttribute("success", "操作成功");
        } catch (RuntimeException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/admin/users?page=" + page
                + (keyword != null ? "&keyword=" + URLEncoder.encode(keyword, StandardCharsets.UTF_8) : "");
    }
}
