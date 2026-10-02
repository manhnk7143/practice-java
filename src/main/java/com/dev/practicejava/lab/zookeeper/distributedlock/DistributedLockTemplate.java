package com.dev.practicejava.lab.zookeeper.distributedlock;

import com.dev.practicejava.lab.zookeeper.ZookeeperSessionManager;
import lombok.RequiredArgsConstructor;
import lombok.extern.log4j.Log4j2;
import org.apache.curator.framework.CuratorFramework;
import org.apache.curator.framework.recipes.locks.InterProcessMutex;
import org.springframework.stereotype.Component;

import java.util.concurrent.TimeUnit;
import java.util.function.Supplier;

@Component
@Log4j2
@RequiredArgsConstructor
public class DistributedLockTemplate {
    private final CuratorFramework client;
    private final ZookeeperSessionManager sessionManager;

    public <T> T executeWithLock(String lockPath, long timeout, TimeUnit unit, Supplier<T> task) {
        InterProcessMutex lock = new InterProcessMutex(client, lockPath);
        try {
            if (lock.acquire(timeout, unit)) {
                try {
                    sessionManager.validateSession();
                    return task.get();
                } finally {
                    if (lock.isAcquiredInThisProcess()) {
                        lock.release();
                    }
                }
            }
        } catch (Exception e) {
            log.error("Lock execution failed: {}", e.getMessage());
            throw new RuntimeException("Distributed Lock Error", e);
        }
        return null;
    }
}