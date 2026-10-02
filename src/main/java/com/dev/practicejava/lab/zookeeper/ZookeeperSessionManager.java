package com.dev.practicejava.lab.zookeeper;

import lombok.extern.log4j.Log4j2;
import org.apache.curator.framework.CuratorFramework;
import org.springframework.stereotype.Component;

import java.util.concurrent.atomic.AtomicBoolean;

@Component
@Log4j2
public class ZookeeperSessionManager {
    private final AtomicBoolean sessionValid = new AtomicBoolean(true);

    public ZookeeperSessionManager(CuratorFramework client) {
        client.getConnectionStateListenable().addListener((c, newState) -> {
            log.warn("ZK Connection State Changed: {}", newState);
            switch (newState) {
                case LOST, SUSPENDED -> sessionValid.set(false);
                case RECONNECTED -> sessionValid.set(true);
            }
        });
    }

    public void validateSession() {
        if (!sessionValid.get()) {
            throw new IllegalStateException("ZK Session invalid");
        }
    }
}
