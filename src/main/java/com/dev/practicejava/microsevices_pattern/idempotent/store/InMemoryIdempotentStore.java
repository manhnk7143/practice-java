package com.dev.practicejava.microsevices_pattern.idempotent.store;

import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import java.util.Optional;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.TimeUnit;

/**
 * In-memory implementation của IdempotentStore dùng ConcurrentHashMap.
 * Dùng để mock/dev. Thực tế nên thay bằng RedisIdempotentStore.
 */
@Slf4j
@Component
public class InMemoryIdempotentStore implements IdempotentStore {

    private final ConcurrentHashMap<String, IdempotentStoreEntry> store = new ConcurrentHashMap<>();

    private static final long TTL_MILLIS = TimeUnit.HOURS.toMillis(24);

    @Override
    public boolean insertIfAbsent(String key, IdempotentStoreEntry entry) {
        IdempotentStoreEntry previous = store.putIfAbsent(key, entry);
        return previous == null; // true = insert thành công, false = key đã tồn tại (UNIQUE violation)
    }

    @Override
    public Optional<IdempotentStoreEntry> findByKey(String key) {
        IdempotentStoreEntry entry = store.get(key);
        if (entry == null) return Optional.empty();

        // Tự động xóa nếu đã hết TTL
        if (isExpired(entry)) {
            log.info("Idempotency key [{}] đã hết hạn TTL, tự động xóa", key);
            store.remove(key);
            return Optional.empty();
        }
        return Optional.of(entry);
    }

    @Override
    public void update(String key, IdempotentStoreEntry entry) {
        store.put(key, entry);
    }

    @Override
    public void delete(String key) {
        store.remove(key);
    }

    private boolean isExpired(IdempotentStoreEntry entry) {
        return System.currentTimeMillis() - entry.createdAt() > TTL_MILLIS;
    }
}

