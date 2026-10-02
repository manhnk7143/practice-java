package com.dev.practicejava;

import com.dev.practicejava.lab.kafka.KafkaLab;
import com.dev.practicejava.lab.multithread.MultithreadLab;
import com.dev.practicejava.lab.mysql.MysqlLab;
import com.dev.practicejava.lab.postgres.PostgresLab;
import com.dev.practicejava.lab.redis.RedisLab;
import com.dev.practicejava.lab.resilience.ResilienceLab;
import com.dev.practicejava.lab.scenario.idempotency.IdempotencyLab;
import com.dev.practicejava.lab.scenario.practicekafka.PracticeKafkaLab;
import com.dev.practicejava.lab.scenario.voucherrace.VoucherRaceLab;
import com.dev.practicejava.lab.zookeeper.ZookeeperLab;
import org.jspecify.annotations.NonNull;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.CommandLineRunner;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Import;
import org.springframework.core.env.ConfigurableEnvironment;

import java.util.Arrays;

@SpringBootApplication(scanBasePackages = "com.dev.practicejava.core")
@Import({
        MysqlLab.class,
        PostgresLab.class,
        RedisLab.class,
        ZookeeperLab.class,
        KafkaLab.class,
        ResilienceLab.class,
        MultithreadLab.class,
        IdempotencyLab.class,
        VoucherRaceLab.class,
        PracticeKafkaLab.class
})
public class PracticeJavaApplication implements CommandLineRunner {

    @Autowired
    private ConfigurableEnvironment environment;

    public static void main(String[] args) {
        SpringApplication.run(PracticeJavaApplication.class, args);
    }

    @Override
    public void run(String @NonNull ... args) {
        System.out.println("CommandLineRunner :: Application Started Successfully!");
        System.out.println("Active profiles: " + Arrays.toString(environment.getActiveProfiles()));
    }
}
