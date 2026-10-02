package com.dev.practicejava.lab.zookeeper.leaderelection;

import jakarta.annotation.PostConstruct;
import jakarta.annotation.PreDestroy;
import lombok.extern.log4j.Log4j2;
import org.apache.curator.framework.CuratorFramework;
import org.apache.curator.framework.recipes.leader.LeaderLatch;
import org.apache.curator.framework.recipes.leader.LeaderSelector;
import org.apache.curator.framework.recipes.leader.LeaderSelectorListenerAdapter;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.util.concurrent.atomic.AtomicBoolean;

@Service
@Log4j2
public class MyLeaderService {

    private final LeaderSelector leaderSelector;
    private final AtomicBoolean isLeader = new AtomicBoolean(false);

    public MyLeaderService(CuratorFramework client, @Value("${spring.application.name}") String appName) {
        this.leaderSelector = new LeaderSelector(client, "/services/leader", new LeaderSelectorListenerAdapter() {
            @Override
            public void takeLeadership(CuratorFramework client) {
                isLeader.set(true);
                log.info("{} ĐÃ TRỞ THÀNH LEADER!", appName);

                try {
                    Thread.currentThread().join();
                } catch (InterruptedException e) {
                    log.info("{} bị ngắt quyền Leader.", appName);
                    Thread.currentThread().interrupt();
                } finally {
                    isLeader.set(false);
                    log.info("{} ĐÃ TỪ BỎ VỊ TRÍ LEADER.", appName);
                }
            }
        });

        this.leaderSelector.setId(appName);
        this.leaderSelector.autoRequeue();
    }

    @PostConstruct
    public void start() {
        leaderSelector.start();
    }

    @PreDestroy
    public void destroy() {
        if (leaderSelector != null) {
            leaderSelector.close();
        }
    }

    public boolean isLeader() {
        return isLeader.get() && leaderSelector.hasLeadership();
    }
}