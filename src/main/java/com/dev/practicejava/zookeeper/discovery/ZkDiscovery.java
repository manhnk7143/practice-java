package com.dev.practicejava.zookeeper.discovery;

import jakarta.annotation.PostConstruct;
import org.apache.curator.framework.CuratorFramework;
import org.apache.curator.framework.recipes.cache.CuratorCache;
import org.apache.curator.framework.recipes.cache.CuratorCacheListener;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;
import java.util.stream.Collectors;

@Component
public class ZkDiscovery {
    private final CuratorFramework client;
    private List<String> activeInstances = new ArrayList<>();

    public ZkDiscovery(CuratorFramework client) {
        this.client = client;
    }

    @PostConstruct
    public void watchServices() {
        String parentPath = "/services/order-service";
        CuratorCache cache = CuratorCache.build(client, parentPath);

        cache.listenable().addListener(CuratorCacheListener.builder()
                .forInitialized(() -> updateInstances(cache))
                .forChanges((oldNode, newNode) -> updateInstances(cache))
                .build());

        cache.start();
    }

    private void updateInstances(CuratorCache cache) {
        this.activeInstances = cache.stream()
                .filter(data -> data.getPath().split("/").length > 3)
                .map(data -> new String(data.getData()))
                .collect(Collectors.toList());

        System.out.println(">>> Danh sách instance online: " + activeInstances);
    }

    public String getServiceUrl() {
        if (activeInstances.isEmpty()) return null;
        return activeInstances.get(new Random().nextInt(activeInstances.size()));
    }
}