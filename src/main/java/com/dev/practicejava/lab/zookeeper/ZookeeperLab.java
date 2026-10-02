package com.dev.practicejava.lab.zookeeper;

import lombok.extern.log4j.Log4j2;
import org.apache.curator.framework.CuratorFramework;
import org.apache.curator.framework.CuratorFrameworkFactory;
import org.apache.curator.retry.ExponentialBackoffRetry;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.ComponentScan;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;

@Configuration
@Profile("zookeeper")
@ComponentScan
@Log4j2
public class ZookeeperLab {

    @Bean(initMethod = "start", destroyMethod = "close")
    public CuratorFramework curatorFramework(@Value("${lab.zookeeper.connect-string}") String connectString) {

        return CuratorFrameworkFactory.builder()
                .connectString(connectString)
                .sessionTimeoutMs(10000)
                .connectionTimeoutMs(5000)
                .retryPolicy(new ExponentialBackoffRetry(1000, 3))
                .namespace("practice-java")
                .build();
    }
}
