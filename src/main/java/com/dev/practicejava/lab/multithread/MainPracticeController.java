package com.dev.practicejava.lab.multithread;

import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import com.dev.practicejava.lab.multithread.Practice1;

@RequestMapping("/test/practice-thread")
@RestController
@RequiredArgsConstructor
public class MainPracticeController {

    private final Practice1 practice1;

    @PostMapping("/async")
    public ResponseEntity<?> async() {
        practice1.placeOrder(new Practice1.OrderRequest("manhnk"));
        return ResponseEntity.ok("Async task started");
    }

}
