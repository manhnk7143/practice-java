package com.dev.practicejava.controller;

import com.dev.practicejava.common.annotation.IsLeader;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Collections;

@RestController
@RequestMapping("/test")
public class TestController {

    @Value("${spring.application.name}")
    private String appName;

    @IsLeader
    @GetMapping
    public ResponseEntity<?> test() {
        return ResponseEntity.ok(Collections.singletonMap(appName, "ok"));
    }

}
