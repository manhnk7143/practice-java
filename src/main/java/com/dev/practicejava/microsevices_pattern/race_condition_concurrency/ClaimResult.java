package com.dev.practicejava.microsevices_pattern.race_condition_concurrency;

public record ClaimResult(boolean success, String voucherCode, String message) {

    public static ClaimResult ok(String voucherCode) {
        return new ClaimResult(true, voucherCode, "Claimed successfully");
    }
}