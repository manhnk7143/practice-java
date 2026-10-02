package com.dev.practicejava.lab.zookeeper.distributedlock;

import com.dev.practicejava.lab.zookeeper.ZookeeperSessionManager;
import lombok.extern.log4j.Log4j2;
import org.springframework.stereotype.Service;

import java.util.concurrent.TimeUnit;

@Service
@Log4j2
public class PaymentService {
    private final DistributedLockTemplate lockTemplate;
    private final ZookeeperSessionManager sessionManager;

    public PaymentService(DistributedLockTemplate lockTemplate, ZookeeperSessionManager sessionManager) {
        this.lockTemplate = lockTemplate;
        this.sessionManager = sessionManager;
    }

    public void processPayment(Long userId, Double amount) {
        String lockPath = "/locks/wallets/" + userId;

        lockTemplate.executeWithLock(lockPath, 5, TimeUnit.SECONDS, () -> {
            // Giả lập xử lý nặng (vừa ngủ vừa làm)
            try {
                Thread.sleep(12000);
            } catch (InterruptedException e) {
                throw new RuntimeException(e);
            }

            // Kiểm tra session lần cuối trước khi commit DB
            // Đây chính là điểm giải quyết kịch bản "tỉnh dậy sau 12s" trong ảnh của bro
                sessionManager.validateSession();

            log.info("💰 Thực hiện trừ tiền cho user: {}", userId);
            // repo.save(...);
            return 1;
        });
    }
}
