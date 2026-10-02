package com.dev.practicejava.lab.zookeeper.leaderelection;

import jakarta.annotation.PreDestroy;
import lombok.extern.log4j.Log4j2;
import org.apache.curator.framework.CuratorFramework;
import org.apache.curator.framework.recipes.leader.LeaderLatch;
import org.apache.curator.framework.recipes.leader.LeaderLatchListener;
import org.springframework.stereotype.Component;

import java.util.UUID;

@Log4j2
@Component
public class LeaderElectionService {

    private final LeaderLatch leaderLatch;

    public LeaderElectionService(CuratorFramework client) throws Exception {
        this.leaderLatch = new LeaderLatch(client, "/election/leader",
                "node-" + UUID.randomUUID());
        leaderLatch.addListener(new LeaderLatchListener() {
            @Override
            public void isLeader() {
                log.info(">>> I am the LEADER now");
//                startLeaderTasks();
            }

            @Override
            public void notLeader() {
                log.info(">>> I lost leadership, standby mode");
//                stopLeaderTasks();
            }
        });
        leaderLatch.start();
    }

    public boolean isLeader() {
        return leaderLatch.hasLeadership();
    }

    @PreDestroy
    public void close() throws Exception {
        leaderLatch.close();
    }
}