package com.dev.practicejava.microsevices_pattern.race_condition_concurrency;

public class VoucherException extends RuntimeException {

    public VoucherException(String message) {
        super(message);
    }

    public static class NotFoundException extends VoucherException {
        public NotFoundException(String code) { super("Voucher not found: " + code); }
    }

    public static class DepletedException extends VoucherException {
        public DepletedException(String code) { super("Voucher depleted: " + code); }
    }

    public static class ExpiredException extends VoucherException {
        public ExpiredException(String code) { super("Voucher expired: " + code); }
    }

    public static class InactiveException extends VoucherException {
        public InactiveException(String code) { super("Voucher inactive: " + code); }
    }

    public static class NotYetValidException extends VoucherException {
        public NotYetValidException(String code) { super("Voucher not yet valid: " + code); }
    }

    public static class AlreadyClaimedException extends VoucherException {
        public AlreadyClaimedException(String code, Long userId) {
            super("User " + userId + " already claimed voucher: " + code);
        }
    }
}