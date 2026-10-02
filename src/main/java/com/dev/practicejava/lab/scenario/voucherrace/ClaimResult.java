package com.dev.practicejava.lab.scenario.voucherrace;

public record ClaimResult(boolean success, String voucherCode, String message) {

    public static ClaimResult ok(String voucherCode) {
        return new ClaimResult(true, voucherCode, "Claimed successfully");
    }
}