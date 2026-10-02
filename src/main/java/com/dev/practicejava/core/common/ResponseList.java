package com.dev.practicejava.core.common;

import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.util.List;

@Getter
@Setter
@AllArgsConstructor
@NoArgsConstructor
public class ResponseList<T> {
    private List<T> data;
    private int page;
    private int size;
    private int totalPage;
    private long totalElement;

//    public ResponseList(Page<T> page) {
//        this.data = page.getContent();
//        this.page = page.getNumber() + 1;
//        this.size = page.getSize();
//        this.totalPage = page.getTotalPages();
//        this.totalElement = page.getTotalElements();
//    }
}
