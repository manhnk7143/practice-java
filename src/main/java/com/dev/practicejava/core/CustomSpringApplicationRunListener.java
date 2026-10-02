package com.dev.practicejava.core;

import org.jspecify.annotations.NonNull;
import org.springframework.boot.SpringApplicationRunListener;
import org.springframework.boot.bootstrap.ConfigurableBootstrapContext;
import org.springframework.context.ConfigurableApplicationContext;
import org.springframework.core.env.ConfigurableEnvironment;

import java.time.Duration;

public class CustomSpringApplicationRunListener implements SpringApplicationRunListener {

    @Override
    public void starting(@NonNull ConfigurableBootstrapContext bootstrapContext) {
        System.out.println("SpringApplicationRunListener - starting");
        SpringApplicationRunListener.super.starting(bootstrapContext);
    }

    @Override
    public void environmentPrepared(@NonNull ConfigurableBootstrapContext bootstrapContext, @NonNull ConfigurableEnvironment environment) {
        System.out.println("SpringApplicationRunListener - Môi trường đã được chuẩn bị");
    }

    @Override
    public void contextPrepared(@NonNull ConfigurableApplicationContext context) {
        System.out.println("SpringApplicationRunListener - ApplicationContext đã được chuẩn bị");
    }

    @Override
    public void contextLoaded(@NonNull ConfigurableApplicationContext context) {
        System.out.println("SpringApplicationRunListener - ApplicationContext đã được load");
    }

    @Override
    public void started(@NonNull ConfigurableApplicationContext context, Duration timeTaken) {
        System.out.println("SpringApplicationRunListener - Ứng dụng đã khởi động xong");
    }

    @Override
    public void ready(@NonNull ConfigurableApplicationContext context, Duration timeTaken) {
        System.out.println("SpringApplicationRunListener - Ứng dụng đang chạy");
    }

    @Override
    public void failed(ConfigurableApplicationContext context, Throwable exception) {
        System.err.println("SpringApplicationRunListener - Ứng dụng bị lỗi: " + exception.getMessage());
    }
}
