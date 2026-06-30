package com.distributedplayer;

import org.mybatis.spring.annotation.MapperScan;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

/**
 * 鸿蒙悦音 - 后端服务启动入口
 */
@SpringBootApplication
@MapperScan("com.distributedplayer.repository")
public class DistributedPlayerApplication {

    public static void main(String[] args) {
        SpringApplication.run(DistributedPlayerApplication.class, args);
    }
}
