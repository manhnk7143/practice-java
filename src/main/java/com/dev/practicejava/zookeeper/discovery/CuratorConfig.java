package com.dev.practicejava.zookeeper.discovery;

import org.apache.curator.RetryPolicy;
import org.apache.curator.framework.CuratorFramework;
import org.apache.curator.framework.CuratorFrameworkFactory;
import org.apache.curator.retry.ExponentialBackoffRetry;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class CuratorConfig {

    @Bean(initMethod = "start", destroyMethod = "close")
    public CuratorFramework curatorFramework() {
        // Thử lại 3 lần, lần đầu cách 1s, thời gian chờ tăng dần theo hàm mũ
        RetryPolicy retryPolicy = new ExponentialBackoffRetry(1000, 3);

        return CuratorFrameworkFactory.builder()
                .connectString("127.0.0.1:2181") // Địa chỉ ZK server
                .sessionTimeoutMs(5000)         // Thời gian chờ session (rất quan trọng cho Ephemeral Node)
                .connectionTimeoutMs(5000)      // Thời gian chờ kết nối
                .retryPolicy(retryPolicy)
                .namespace("practice-java")         // Gom nhóm mọi node vào một folder gốc để dễ quản lý
                .build();
    }
}