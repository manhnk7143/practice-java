package com.dev.practicejava.microsevices_pattern.idempotent.store;

import java.util.Optional;

/**
 * Abstraction layer cho việc lưu trữ idempotency entry.
 * Thực tế có thể implement bằng Redis, DB, v.v.
 * Hiện tại mock bằng in-memory (ConcurrentHashMap).
 */
public interface IdempotentStore {

    /**
     * Lưu entry mới vào store (tương đương INSERT).
     * Trả về false nếu key đã tồn tại (UNIQUE violation).
     *
     * @return true nếu insert thành công, false nếu key đã tồn tại
     */
    boolean insertIfAbsent(String key, IdempotentStoreEntry entry);

    /**
     * Tìm entry theo key (tương đương SELECT WHERE key=?).
     */
    Optional<IdempotentStoreEntry> findByKey(String key);

    /**
     * Cập nhật entry đã tồn tại (tương đương UPDATE).
     */
    void update(String key, IdempotentStoreEntry entry);

    /**
     * Xóa entry theo key.
     */
    void delete(String key);
}

