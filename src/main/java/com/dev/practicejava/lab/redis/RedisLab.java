package com.dev.practicejava.lab.redis;

import org.redisson.Redisson;
import org.redisson.api.RedissonClient;
import org.redisson.config.Config;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.ComponentScan;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;

@Configuration
@Profile("redis")
@ComponentScan
public class RedisLab {

    @Bean(destroyMethod = "shutdown")
    public RedissonClient redissonClient(@Value("${lab.redis.address}") String address,
                                         @Value("${lab.redis.password}") String password) {
        Config config = new Config();
        config.setPassword(password);
        config.setLockWatchdogTimeout(30_000);
        config.useSingleServer()
                .setAddress(address)
                .setDatabase(0)
                .setConnectTimeout(1000)
                .setTimeout(1000)
                .setConnectionPoolSize(5)
                .setConnectionMinimumIdleSize(1);
        return Redisson.create(config);
    }
}
