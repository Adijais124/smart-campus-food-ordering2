package com.smartcampus.backend.config;

import org.springframework.boot.web.client.RestTemplateBuilder;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.client.RestTemplate;

/**
 * Central Spring configuration.
 *
 * Registers a {@link RestTemplate} bean used by {@code MLClient}.
 * MLClient also accepts a {@link RestTemplateBuilder} in its constructor
 * so it can set per-client timeouts — this bean is for any other components
 * that need a default RestTemplate.
 */
@Configuration
public class AppConfig {

    @Bean
    public RestTemplate restTemplate(RestTemplateBuilder builder) {
        return builder.build();
    }
}