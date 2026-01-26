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
    private final List<String> activeInstances = new ArrayList<>();

    public ZkDiscovery(CuratorFramework client) {
        this.client = client;
    }

    @PostConstruct
    public void watchServices() {
        String parentPath = "/services";
        CuratorCache cache = CuratorCache.build(client, parentPath);

        CuratorCacheListener listener = CuratorCacheListener.builder()
                // Khi vừa khởi tạo: Quét toàn bộ để lấy danh sách ban đầu
                .forInitialized(() -> {
                    System.out.println("[DISCOVERY] >>> Khởi tạo danh sách ban đầu...");
                    fullSync(cache);
                })
                // Khi có node mới: Chỉ add thêm đúng node đó vào List
                .forCreates(node -> {
                    if (!node.getPath().equals(parentPath)) {
                        String data = new String(node.getData());
                        addInstance(data);
                        System.out.println("[DISCOVERY] >>> ONLINE: " + data);
                    }
                })
                // Khi node bị xóa: Chỉ xóa đúng node đó khỏi List
                .forDeletes(node -> {
                    String data = new String(node.getData());
                    removeInstance(data);
                    System.err.println("[DISCOVERY] <<< OFFLINE: " + data);
                })
                // Khi dữ liệu bên trong node thay đổi (ít xảy ra với Discovery nhưng vẫn nên bắt)
                .forChanges((oldNode, newNode) -> {
                    String oldData = new String(oldNode.getData());
                    String newData = new String(newNode.getData());
                    replaceInstance(oldData, newData);
                    System.out.println("[DISCOVERY] 🔄 UPDATED: " + oldData + " -> " + newData);
                })
                .build();

        cache.listenable().addListener(listener);
        cache.start();
    }

    private void fullSync(CuratorCache cache) {
        List<String> current = cache.stream()
                .filter(data -> data.getData().length > 0 && !data.getPath().equals("/services"))
                .map(data -> new String(data.getData()))
                .toList();
        activeInstances.clear();
        activeInstances.addAll(current);
    }

    private void addInstance(String data) {
        if (!activeInstances.contains(data)) {
            activeInstances.add(data);
        }
    }

    private void removeInstance(String data) {
        activeInstances.remove(data);
    }

    private void replaceInstance(String oldData, String newData) {
        activeInstances.remove(oldData);
        activeInstances.add(newData);
    }
}