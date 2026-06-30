package com.distributedplayer.config;

import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Contact;
import io.swagger.v3.oas.models.info.Info;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Knife4j (Swagger) API 文档配置
 */
@Configuration
public class SwaggerConfig {

    @Bean
    public OpenAPI customOpenAPI() {
        return new OpenAPI()
                .info(new Info()
                        .title("鸿蒙悦音 - 后端 API 文档")
                        .version("1.0.0")
                        .description("分布式音乐播放器后端 REST API 接口文档")
                        .contact(new Contact().name("鸿蒙悦音团队"))
                );
    }
}
