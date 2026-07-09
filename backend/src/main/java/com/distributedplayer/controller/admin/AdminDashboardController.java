package com.distributedplayer.controller.admin;

import com.distributedplayer.service.AdminService;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;

import java.util.Map;

@Controller
@RequestMapping("/admin")
public class AdminDashboardController {

    private final AdminService adminService;

    public AdminDashboardController(AdminService adminService) {
        this.adminService = adminService;
    }

    @GetMapping("")
    public String root() {
        return "redirect:/admin/index";
    }

    @GetMapping("/index")
    public String index(Model model) {
        Map<String, Object> stats = adminService.getDashboardStats();
        model.addAttribute("stats", stats);
        model.addAttribute("pageTitle", "仪表盘");
        return "admin/index";
    }
}
