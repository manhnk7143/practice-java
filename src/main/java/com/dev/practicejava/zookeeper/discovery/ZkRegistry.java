package com.dev.practicejava.zookeeper.discovery;

import jakarta.annotation.PostConstruct;
import org.apache.curator.framework.CuratorFramework;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

@Component
public class ZkRegistry {

    private final CuratorFramework client;

    public ZkRegistry(CuratorFramework client) {
        this.client = client;
    }

    @Value("${server.port}")
    private int port;

    @PostConstruct
    public void register() throws Exception {
        String ip = "192.168.1.10"; // Nên dùng InetAddress.getLocalHost().getHostAddress()
        String serviceInfo = ip + ":" + port;

        // Tạo path duy nhất bằng cách đính kèm Port
        String servicePath = "/services/instance-" + port;
        client.create()
                .creatingParentsIfNeeded()
                .withMode(org.apache.zookeeper.CreateMode.EPHEMERAL)
                .forPath(servicePath, serviceInfo.getBytes());

        System.out.println(">>> Đã đăng ký Service tại: " + servicePath);
    }

}
