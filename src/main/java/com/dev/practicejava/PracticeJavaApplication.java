package com.dev.practicejava;

import org.jspecify.annotations.NonNull;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.CommandLineRunner;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.core.env.ConfigurableEnvironment;

@SpringBootApplication
public class PracticeJavaApplication implements CommandLineRunner {

    @Autowired
    private ConfigurableEnvironment environment;

    public static void main(String[] args) {
        SpringApplication.run(PracticeJavaApplication.class, args);
    }

    @Override
    public void run(String @NonNull ... args) {
        System.out.println("CommandLineRunner :: Application Started Successfully!");
        System.out.println(environment);
    }
}
