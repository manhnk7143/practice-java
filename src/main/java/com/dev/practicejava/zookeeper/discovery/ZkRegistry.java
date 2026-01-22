package com.dev.practicejava.zookeeper.discovery;

import jakarta.annotation.PostConstruct;
import org.apache.curator.framework.CuratorFramework;
import org.springframework.stereotype.Component;

@Component
public class ZkRegistry {

    private final CuratorFramework client;

    public ZkRegistry(CuratorFramework client) {
        this.client = client;
    }

    @PostConstruct
    public void register() throws Exception {
        String serviceInfo = "192.168.1.10:8081"; // Thông tin IP:Port

        // Tạo node EPHEMERAL. Nếu app tắt, node này sẽ biến mất khỏi ZK.
        String servicePath = "/services/order-service/instance-1";
        client.create()
                .creatingParentsIfNeeded()
                .withMode(org.apache.zookeeper.CreateMode.EPHEMERAL)
                .forPath(servicePath, serviceInfo.getBytes());

        System.out.println(">>> Đã đăng ký Service tại: " + servicePath);
    }

}
