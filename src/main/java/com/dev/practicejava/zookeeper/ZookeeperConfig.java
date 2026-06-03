package com.dev.practicejava.zookeeper;

import lombok.extern.log4j.Log4j2;
import org.apache.curator.framework.CuratorFramework;
import org.apache.curator.framework.CuratorFrameworkFactory;
import org.apache.curator.retry.ExponentialBackoffRetry;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.util.concurrent.atomic.AtomicBoolean;

@Configuration
@Log4j2
public class ZookeeperConfig {

    private final AtomicBoolean sessionValid = new AtomicBoolean(true);

    @Bean(initMethod = "start", destroyMethod = "close")
    public CuratorFramework curatorFramework() {

        return CuratorFrameworkFactory.builder()
                .connectString("127.0.0.1:12181")
                .sessionTimeoutMs(10000)
                .connectionTimeoutMs(5000)
                .retryPolicy(new ExponentialBackoffRetry(1000, 3))
                .namespace("practice-java")
                .build();
    }
}