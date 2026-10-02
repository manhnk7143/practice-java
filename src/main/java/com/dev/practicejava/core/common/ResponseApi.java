package com.dev.practicejava.core.common;

import com.dev.practicejava.core.common.enums.MessageEnum;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
public class ResponseApi<T> {

    private String status = Constant.SUCCESS;
    private String message;
    private String code;
    private T data;
    private long currentTimestamp = System.currentTimeMillis();

    public ResponseApi(T data, MessageEnum msg) {
        this.status = Constant.SUCCESS;
        this.message = msg.getMessage();
        this.code = msg.getCode();
        this.data = data;
    }

    public ResponseApi(T data) {
        MessageEnum msg = MessageEnum.SUCCESS;
        this.status = Constant.SUCCESS;
        this.message = msg.getMessage();
        this.code = msg.getCode();
        this.data = data;
    }

    public ResponseApi(MessageEnum msg) {
        this.status = Constant.SUCCESS;
        this.message = msg.getMessage();
        this.code = msg.getCode();
    }

//    public static <T> ResponseApi<ResponseList<T>> successWithPaging(Page<T> page) {
//        return new ResponseApi<>(new ResponseList<>(page));
//    }

}
