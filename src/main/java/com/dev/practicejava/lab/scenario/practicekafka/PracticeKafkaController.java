package com.dev.practicejava.lab.scenario.practicekafka;

import com.dev.practicejava.lab.scenario.practicekafka.model.ConsumeResult;
import com.dev.practicejava.lab.scenario.practicekafka.model.ProduceRequest;
import com.dev.practicejava.lab.scenario.practicekafka.model.ProduceResult;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/test/kafka")
@RequiredArgsConstructor
public class PracticeKafkaController {

    private final PracticeKafkaService practiceKafkaService;

    @PostMapping("/produce")
    public List<ProduceResult> produce(@Valid @RequestBody ProduceRequest request) {
        return practiceKafkaService.produce(request);
    }

    @GetMapping("/consume")
    public ConsumeResult consume(@RequestParam(defaultValue = "10") int maxRecords,
                                 @RequestParam(defaultValue = "10000") long timeoutMs) {
        return practiceKafkaService.consume(maxRecords, timeoutMs);
    }
}
