package com.dev.practicejava.practice.multithreads;

import lombok.Data;
import lombok.RequiredArgsConstructor;
import lombok.extern.log4j.Log4j2;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Lazy;
import org.springframework.scheduling.annotation.Async;
import org.springframework.scheduling.concurrent.ThreadPoolTaskExecutor;
import org.springframework.stereotype.Service;

import java.util.concurrent.TimeUnit;

@Log4j2
@Service
public class Practice1 {

//    private final ThreadPoolTaskExecutor emailExecutor;

    @Lazy
    @Autowired
    private Practice1 self;

    public void placeOrder(OrderRequest req) {
        // save to DB
        try {
            TimeUnit.SECONDS.sleep(1L);
            log.info("Order {} saved to DB", req.orderId());
        } catch (InterruptedException e) {
            throw new RuntimeException(e);
        }

        self.sendConfirmationEmail();

    }

    @Async("emailExecutor")
    public void sendConfirmationEmail() {
        try {
            log.info("Sending confirmation email");
            TimeUnit.SECONDS.sleep(10L);
            log.info("Email sent");
        } catch (InterruptedException e) {
            throw new RuntimeException(e);
        }
    }

    public record OrderRequest(
            String orderId
    ) {

    }

}
