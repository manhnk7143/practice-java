package com.dev.practicejava.config;

import org.redisson.Redisson;
import org.redisson.api.RedissonClient;
import org.redisson.config.Config;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class RedisConfig {

    @Bean(destroyMethod = "shutdown")
    public RedissonClient redissonClient() {
        Config config = new Config();
        config.setPassword("admin");
        config.setLockWatchdogTimeout(30_000);
        config.useSingleServer()
                .setAddress("redis://localhost:16379")
                .setDatabase(0)
                .setConnectTimeout(1000)
                .setTimeout(1000)
                .setConnectionPoolSize(5)
                .setConnectionMinimumIdleSize(1);
        return Redisson.create(config);
    }
}
